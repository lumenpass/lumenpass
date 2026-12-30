import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_theme.dart';
import 'package:mobile/core/ui/lumen_brand_chrome.dart';
import 'package:mobile/features/unlock/presentation/add_vault_sheet.dart';
import 'package:mobile/features/unlock/presentation/cloud_browser_page.dart';
import 'package:mobile/features/unlock/presentation/webdav_config_page.dart';

Future<void> _openForm(
  WidgetTester tester, {
  CloudCreateTarget? target,
  TargetPlatform? platform,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light().copyWith(platform: platform),
        home: CreateDatabasePage(onAdded: (_) {}, cloudTarget: target),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _drive = CloudCreateTarget(
  kind: CloudKind.googleDrive,
  folderId: 'test-folder',
  folderName: 'Personal vaults',
);

void main() {
  testWidgets('shows a friendly device storage destination', (tester) async {
    await _openForm(tester);
    expect(find.text('On this device'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
  });

  testWidgets('shows a leading icon for each Create Vault input', (
    tester,
  ) async {
    await _openForm(tester, target: _drive);

    const inputIcons = {
      'Vault name': Icons.edit_outlined,
      'Master password': Icons.lock_outline_rounded,
      'Confirm password': Icons.verified_user_outlined,
    };
    for (final entry in inputIcons.entries) {
      final field = find.widgetWithText(TextField, entry.key);
      expect(
        tester.widget<TextField>(field).decoration?.prefixIcon,
        isA<Icon>().having((icon) => icon.icon, 'icon', entry.value),
        reason: entry.key,
      );
    }
  });

  testWidgets('WebDAV and Create Vault render the same form styling', (
    tester,
  ) async {
    await _openForm(tester, target: _drive);
    final create = tester
        .widget<TextField>(find.widgetWithText(TextField, 'Vault name'))
        .decoration!;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const WebDavConfigPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cloud = tester
        .widget<TextField>(find.widgetWithText(TextField, 'Server Host'))
        .decoration!;
    expect(cloud.floatingLabelBehavior, FloatingLabelBehavior.always);
    expect(cloud.fillColor, Colors.white);
    expect(cloud.enabledBorder, create.enabledBorder);
    expect(cloud.focusedBorder, create.focusedBorder);
    final leading = cloud.prefixIcon as Icon;
    expect(leading.icon, Icons.dns_rounded);
    expect(leading.size, 20);
    expect(leading.color, const Color(0xFF6B858D));
  });

  testWidgets('explains a password mismatch and enables creation once fixed', (
    tester,
  ) async {
    await _openForm(tester, target: _drive);
    final submit = find.widgetWithText(LumenGlassButton, 'Create Vault');
    expect(tester.widget<LumenGlassButton>(submit).onPressed, isNull);
    expect(find.text('Enter a master password.'), findsOneWidget);
    expect(find.text('Google Drive'), findsOneWidget);
    expect(find.text('Personal vaults'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'sample-password');
    await tester.enterText(find.byType(TextField).at(2), 'different-password');
    await tester.pumpAndSettle();
    expect(find.text('Passwords don’t match.'), findsOneWidget);
    expect(tester.widget<LumenGlassButton>(submit).onPressed, isNull);
    await tester.enterText(find.byType(TextField).at(2), 'sample-password');
    await tester.pumpAndSettle();
    expect(find.text('Passwords don’t match.'), findsNothing);
    expect(tester.widget<LumenGlassButton>(submit).onPressed, isNotNull);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('both on switches use the same teal on $platform', (
      tester,
    ) async {
      await _openForm(tester, target: _drive, platform: platform);
      final advanced = find.text('Advanced options');
      await tester.ensureVisible(advanced);
      await tester.tap(advanced);
      await tester.pumpAndSettle();
      final passwordless = find.text('Use no password');
      await tester.ensureVisible(passwordless);
      await tester.tap(passwordless);
      await tester.pumpAndSettle();

      for (final title in ['Use no password', 'Use a key file']) {
        final toggle = find.descendant(
          of: find.widgetWithText(SwitchListTile, title),
          matching: find.byType(Switch),
        );
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        expect(toggle, paints..rrect(color: const Color(0xFF0A3B48)));
      }
    });
  }

  testWidgets('passwordless setup still requires a key file', (tester) async {
    await _openForm(tester, target: _drive);
    expect(find.text('Use a key file'), findsNothing);
    final advanced = find.text('Advanced options');
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    final passwordless = find.text('Use no password');
    await tester.ensureVisible(passwordless);
    await tester.tap(passwordless);
    await tester.pumpAndSettle();
    final keyFile = find.widgetWithText(SwitchListTile, 'Use a key file');
    expect(tester.widget<SwitchListTile>(keyFile).value, isTrue);
    expect(tester.widget<SwitchListTile>(keyFile).onChanged, isNull);
    expect(find.text('Required when no password is used.'), findsOneWidget);
    expect(find.text('Select or create a key file.'), findsOneWidget);
    final submit = find.widgetWithText(LumenGlassButton, 'Create Vault');
    expect(tester.widget<LumenGlassButton>(submit).onPressed, isNull);
  });
}
