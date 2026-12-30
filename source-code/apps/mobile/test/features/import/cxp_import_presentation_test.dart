import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumenpass_core/lumenpass_core.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/core/repository/providers.dart';
import 'package:mobile/core/repository/vault_write_scheduler_provider.dart';
import 'package:mobile/features/autofill/application/autofill_bridge.dart';
import 'package:mobile/features/autofill/application/autofill_providers.dart';
import 'package:mobile/features/autofill/presentation/autofill_reminder_sheet.dart';
import 'package:mobile/features/import/application/credential_exchange_controller.dart';
import 'package:mobile/features/import/domain/import_parsed_item.dart';
import 'package:mobile/features/import/presentation/cxp_import_presentation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RefAccessProbe extends Fake implements WidgetRef {
  int accesses = 0;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    accesses++;
    throw StateError('Disposed ref accessed');
  }
}

class TestRepository extends Fake implements KdbxRepository {
  bool open = false;
  int writes = 0;
  final writtenTitles = <String>[];
  Completer<void>? writeGate;
  @override
  bool get hasOpenDatabase => open;
  @override
  String get rootGroupUuid => 'test-root';
  @override
  KdbxDatabase? get currentDatabase => null;
  @override
  Future<KdbxEntry> createEntry({
    required String groupUuid,
    required List<EntryField> fields,
    String? notes,
    List<String> tags = const [],
    List<EntryAttachment> attachments = const [],
  }) async {
    writes++;
    await writeGate?.future;
    writtenTitles.add(
      fields.firstWhere((field) => field.key == AppKdbxFieldKeys.title).value,
    );
    return KdbxEntry(
      uuid: 'test-$writes',
      groupUuid: groupUuid,
      title: 'Synthetic entry',
      fields: fields,
    );
  }
}

class SlowDialogRoute extends DialogRoute<void> {
  SlowDialogRoute({required super.context, required super.builder});

  @override
  Duration get transitionDuration => const Duration(seconds: 2);

  @override
  Duration get reverseTransitionDuration => const Duration(seconds: 2);
}

class TestScheduler extends Fake implements VaultWriteScheduler {
  bool fail = false;
  bool pending = false;
  @override
  bool get hasPendingWrites => pending;
  @override
  void markDirtyImmediate() {}
  @override
  Future<void> flushNow() async {
    if (fail) throw StateError('Synthetic private persistence exception');
  }
}

class TestController extends CxpImportController {
  TestController(super.ref);
  void failParse() {
    state = CxpImportState(
      status: CxpImportStatus.failed,
      payloadVersion: state.payloadVersion + 1,
      errorMessage: 'Could not read the credential transfer. Please try again.',
    );
  }

  void receive({required bool locked}) {
    state = CxpImportState(
      status: locked ? CxpImportStatus.lockedNoVault : CxpImportStatus.received,
      exporterName: '1Password',
      items: [
        ImportParsedItem(title: 'Synthetic Alpha'),
        ImportParsedItem(title: 'Synthetic Beta'),
      ],
      selectedIndexes: const {0, 1},
      total: 2,
      payloadVersion: state.payloadVersion + 1,
    );
  }
}

final syntheticDatabase = KdbxDatabase(
  name: 'Synthetic vault',
  path: '/synthetic/test.kdbx',
  rootGroup: const KdbxGroup(uuid: 'test-root', name: 'Synthetic root'),
  openedAt: DateTime(2026),
);

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  @override
  Widget build(BuildContext context) =>
      const CxpUnlockedShell(child: Scaffold(body: Text('Items tab')));
}

void main() {
  late TestRepository repository;
  late ProviderContainer container;
  late GlobalKey<NavigatorState> navigatorKey;
  late TestController controller;
  late TestScheduler scheduler;
  late Completer<AutoFillServiceStatus> autoFillStatus;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    autoFillStatus = Completer<AutoFillServiceStatus>();
    repository = TestRepository();
    scheduler = TestScheduler();
    navigatorKey = GlobalKey<NavigatorState>();
    container = ProviderContainer(
      overrides: [
        kdbxRepositoryProvider.overrideWithValue(repository),
        vaultWriteSchedulerProvider.overrideWithValue(scheduler),
        cxpImportControllerProvider.overrideWith((ref) => TestController(ref)),
        autoFillServiceStatusProvider.overrideWith(
          (ref) => autoFillStatus.future,
        ),
      ],
    );
    controller =
        container.read(cxpImportControllerProvider.notifier) as TestController;
  });
  tearDown(() => container.dispose());

  Future<void> mount(WidgetTester tester, {bool unlocked = false}) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: [container.read(cxpPresentationObserverProvider)],
          builder: (_, child) =>
              CxpImportPresentation(navigatorKey: navigatorKey, child: child!),
          home: unlocked
              ? const Shell()
              : const Scaffold(body: Text('Vault picker')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('locked transfer shows centered alert and OK retains payload', (
    tester,
  ) async {
    await mount(tester);
    controller.receive(locked: true);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Vault Locked'), findsOneWidget);
    expect(
      find.text('Please unlock a vault to import your items from 1Password.'),
      findsOneWidget,
    );
    expect(find.text('Synthetic Alpha'), findsNothing);
    final dialog = tester.getRect(find.byType(AlertDialog));
    expect(dialog.center.dx, closeTo(400, 1));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(controller.state.status, CxpImportStatus.lockedNoVault);
    expect(controller.state.items, hasLength(2));
    controller
        .retryAfterUnlock(); // A failed unlock does not open the repository.
    await tester.pumpAndSettle();
    expect(find.text('Import Credentials'), findsNothing);
    expect(controller.state.items, hasLength(2));
    expect(repository.writes, 0);
  });

  testWidgets(
    'locked transfer waits during startup route and shows alert on vault picker',
    (tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            navigatorObservers: [container.read(cxpPresentationObserverProvider)],
            builder: (_, child) => CxpImportPresentation(
              navigatorKey: navigatorKey,
              child: child!,
            ),
            initialRoute: Routes.startup,
            routes: {
              Routes.startup: (_) =>
                  const Scaffold(body: Text('Startup router')),
              Routes.vaults: (_) =>
                  const Scaffold(body: Text('Vault picker')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      controller.receive(locked: true);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Vault Locked'), findsNothing);

      navigatorKey.currentState!.pushReplacementNamed(Routes.vaults);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Vault Locked'), findsOneWidget);
      expect(
        find.text('Please unlock a vault to import your items from 1Password.'),
        findsOneWidget,
      );
      final dialog = tester.getRect(find.byType(AlertDialog));
      expect(dialog.center.dx, closeTo(400, 1));
    },
  );

  testWidgets(
    'database published during progress waits for unnamed shell replacement',
    (tester) async {
      await mount(tester);
      controller.receive(locked: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Unlock progress')),
        ),
      );
      await tester.pumpAndSettle();
      repository.open = true;
      container.read(activeDatabaseProvider.notifier).state = syntheticDatabase;
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsNothing);
      navigatorKey.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Shell()),
        (_) => false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsOneWidget);
      expect(find.text('Items tab'), findsOneWidget);
      expect(repository.writes, 0);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.writes, 0);
      expect(controller.state.status, CxpImportStatus.idle);
    },
  );

  testWidgets(
    'startup payload on unlocked tab previews once and writes selected items only on confirmation',
    (tester) async {
      repository.open = true;
      controller.receive(locked: false);
      await mount(tester, unlocked: true);
      expect(find.text('Import Credentials'), findsOneWidget);
      expect(repository.writes, 0);
      await tester.tap(find.text('Synthetic Beta'));
      await tester.pump();
      expect(find.text('1 of 2 selected'), findsOneWidget);
      await tester.tap(find.textContaining('Start Import'));
      await tester.pumpAndSettle();
      expect(repository.writes, 1);
      expect(repository.writtenTitles, ['Synthetic Alpha']);
      expect(controller.state.succeeded, 1);
      expect(controller.state.failed, 0);
    },
  );

  testWidgets(
    'warm unlocked tab waits for slow modal exit and does not duplicate',
    (tester) async {
      repository.open = true;
      await mount(tester, unlocked: true);
      final modal = SlowDialogRoute(
        context: navigatorKey.currentState!.overlay!.context,
        builder: (context) => AlertDialog(
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close other modal'),
            ),
          ],
        ),
      );
      navigatorKey.currentState!.push(modal);
      await tester.pumpAndSettle();
      controller.receive(locked: false);
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsNothing);
      await tester.tap(find.text('Close other modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Import Credentials'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsNothing);
      expect(repository.writes, 0);
    },
  );

  testWidgets(
    'unlock while locked alert is closing waits for shell and alert removal',
    (tester) async {
      await mount(tester);
      controller.receive(locked: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pump();
      repository.open = true;
      container.read(activeDatabaseProvider.notifier).state = syntheticDatabase;
      navigatorKey.currentState!.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const Shell()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Vault Locked'), findsNothing);
      expect(find.text('Import Credentials'), findsOneWidget);
      expect(repository.writes, 0);
    },
  );

  testWidgets('AutoFill status resolving after transfer cannot cover preview', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    repository.open = true;
    await mount(tester, unlocked: true);
    final shellContext = tester.element(find.text('Items tab'));
    final shellRef = tester.state<_ShellState>(find.byType(Shell)).ref;
    unawaited(maybeShowAutoFillReminder(shellContext, shellRef));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    controller.receive(locked: false);
    await tester.pumpAndSettle();
    autoFillStatus.complete(AutoFillServiceStatus.disabled);
    await tester.pumpAndSettle();
    expect(find.byType(AutoFillReminderSheet), findsNothing);
    expect(find.text('Import Credentials'), findsOneWidget);
  });

  testWidgets(
    'disposed reminder context never accesses WidgetRef after preferences',
    (tester) async {
      await mount(tester, unlocked: true);
      final context = tester.element(find.text('Items tab'));
      await tester.pumpWidget(const SizedBox.shrink());
      final probe = RefAccessProbe();
      await tester.runAsync(() => maybeShowAutoFillReminder(context, probe));
      expect(probe.accesses, 0);
    },
  );

  testWidgets('system back cannot dismiss or reopen the pending preview', (
    tester,
  ) async {
    repository.open = true;
    await mount(tester, unlocked: true);
    controller.receive(locked: false);
    await tester.pumpAndSettle();
    final previewRoute = container.read(cxpPresentationObserverProvider).top;
    await navigatorKey.currentState!.maybePop();
    await tester.pumpAndSettle();
    expect(
      container.read(cxpPresentationObserverProvider).top,
      same(previewRoute),
    );
    expect(find.text('Import Credentials'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Import Credentials'), findsNothing);
    expect(controller.state.status, CxpImportStatus.idle);
    expect(repository.writes, 0);
  });

  test('retry after unlock preserves the transfer identity', () {
    controller.receive(locked: true);
    controller.receive(locked: true);
    controller.receive(locked: true);
    final version = controller.state.payloadVersion;
    repository.open = true;
    controller.retryAfterUnlock();
    expect(controller.state.status, CxpImportStatus.received);
    expect(controller.state.payloadVersion, version);
  });

  testWidgets('Settings PageRoute above unlocked shell receives preview', (
    tester,
  ) async {
    repository.open = true;
    await mount(tester, unlocked: true);
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Settings page')),
      ),
    );
    await tester.pumpAndSettle();
    controller.receive(locked: false);
    await tester.pumpAndSettle();
    expect(find.text('Import Credentials'), findsOneWidget);
    expect(repository.writes, 0);
  });

  for (final unlocked in [false, true]) {
    testWidgets(
      'sanitized parse failure is shown once with unlocked=$unlocked',
      (tester) async {
        repository.open = unlocked;
        await mount(tester, unlocked: unlocked);
        controller.failParse();
        await tester.pumpAndSettle();
        expect(find.text('Import Failed'), findsOneWidget);
        expect(
          find.text(
            'Could not read the credential transfer. Please try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('Synthetic Alpha'), findsNothing);
        expect(repository.writes, 0);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        navigatorKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Another page')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Import Failed'), findsNothing);
      },
    );
  }

  test(
    'incoming payloads queue while confirmed import runs and await dismissal',
    () async {
      repository.open = true;
      repository.writeGate = Completer<void>();
      final imports = StreamController<String>();
      final isolated = ProviderContainer(
        overrides: [
          kdbxRepositoryProvider.overrideWithValue(repository),
          vaultWriteSchedulerProvider.overrideWithValue(TestScheduler()),
          cxpImportControllerProvider.overrideWith(
            (ref) => CxpImportController(ref, imports: imports.stream),
          ),
        ],
      );
      addTearDown(isolated.dispose);
      final importer = isolated.read(cxpImportControllerProvider.notifier);
      String payload(String title) => jsonEncode({
        'accounts': [
          {
            'items': [
              {
                'title': title,
                'credentials': [
                  {
                    'type': 'note',
                    'content': {'value': 'Synthetic note'},
                  },
                ],
              },
            ],
          },
        ],
      });
      imports.add(payload('Synthetic first'));
      await Future<void>.delayed(Duration.zero);
      final version = importer.state.payloadVersion;
      final importing = importer.executeImport();
      imports.add(payload('Synthetic second'));
      imports.add(payload('Synthetic third'));
      await Future<void>.delayed(Duration.zero);
      expect(importer.state.status, CxpImportStatus.executing);
      expect(importer.state.payloadVersion, version);
      repository.writeGate!.complete();
      await importing;
      expect(importer.state.status, CxpImportStatus.completed);
      expect(importer.state.items.single.title, 'Synthetic first');
      expect(repository.writtenTitles, ['Synthetic first']);
      importer.dismiss();
      expect(importer.state.items.single.title, 'Synthetic second');
      importer.dismiss();
      expect(importer.state.items.single.title, 'Synthetic third');
      expect(repository.writes, 1);
      await imports.close();
    },
  );

  for (final throwsError in [true, false]) {
    test(
      'save failure is visible without reimport when throws=$throwsError',
      () async {
        repository.open = true;
        final scheduler = TestScheduler()
          ..fail = throwsError
          ..pending = !throwsError;
        final isolated = ProviderContainer(
          overrides: [
            kdbxRepositoryProvider.overrideWithValue(repository),
            vaultWriteSchedulerProvider.overrideWithValue(scheduler),
            cxpImportControllerProvider.overrideWith(
              (ref) => TestController(ref),
            ),
          ],
        );
        addTearDown(isolated.dispose);
        final importer =
            isolated.read(cxpImportControllerProvider.notifier)
                as TestController;
        importer.receive(locked: false);
        await importer.executeImport();
        expect(importer.state.status, CxpImportStatus.failed);
        expect(
          importer.state.errorMessage,
          'Could not save the imported items. Changes may still be pending. Do not import them again.',
        );
        await importer.executeImport();
        expect(repository.writes, 2);
      },
    );
  }

  testWidgets(
    'locking retains preview but stale shell cannot admit unlock progress',
    (tester) async {
      repository.open = true;
      container.read(activeDatabaseProvider.notifier).state = syntheticDatabase;
      await mount(tester, unlocked: true);
      controller.receive(locked: false);
      await tester.pumpAndSettle();
      repository.open = false;
      container.read(activeDatabaseProvider.notifier).state = null;
      await tester.pumpAndSettle();
      expect(find.text('Synthetic Alpha'), findsNothing);
      expect(controller.state.items, hasLength(2));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Unlock progress')),
        ),
      );
      await tester.pumpAndSettle();
      repository.open = true;
      container.read(activeDatabaseProvider.notifier).state = syntheticDatabase;
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsNothing);
      navigatorKey.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Shell()),
        (_) => false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Import Credentials'), findsOneWidget);
      expect(repository.writes, 0);
    },
  );

  testWidgets('save failure shows sanitized failure instead of completion', (
    tester,
  ) async {
    repository.open = true;
    scheduler.fail = true;
    await mount(tester, unlocked: true);
    controller.receive(locked: false);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Start Import'));
    await tester.pumpAndSettle();
    expect(find.text('Import Complete'), findsNothing);
    expect(find.text('Import Failed'), findsOneWidget);
    expect(
      find.text(
        'Could not save the imported items. Changes may still be pending. Do not import them again.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Synthetic private persistence'), findsNothing);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(repository.writes, 2);
    expect(controller.state.status, CxpImportStatus.idle);
  });

  test('parser errors never expose the input in state', () async {
    final imports = StreamController<String>();
    final isolated = ProviderContainer(
      overrides: [
        kdbxRepositoryProvider.overrideWithValue(repository),
        cxpImportControllerProvider.overrideWith(
          (ref) => CxpImportController(ref, imports: imports.stream),
        ),
      ],
    );
    addTearDown(isolated.dispose);
    final parser = isolated.read(cxpImportControllerProvider.notifier);
    imports.add('Synthetic private transfer title: invalid JSON');
    await Future<void>.delayed(Duration.zero);
    expect(parser.state.status, CxpImportStatus.failed);
    expect(
      parser.state.errorMessage,
      'Could not read the credential transfer. Please try again.',
    );
    expect(parser.state.errorMessage, isNot(contains('Synthetic private')));
    await imports.close();
  });
}
