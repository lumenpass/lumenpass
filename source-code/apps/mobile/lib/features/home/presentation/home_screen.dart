import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:lumenpass_core/lumenpass_core.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes.dart';
import '../../../core/repository/providers.dart';
import '../../../core/repository/vault_write_scheduler_provider.dart';
import '../../../core/services/app_runtime_info.dart';
import '../../../core/services/cloud_sync_service.dart';
import '../../../core/services/cloud_vault_cache.dart';
import '../../../core/services/release_api_client.dart';

import '../../../core/ui/app_snack_bar.dart';
import '../../../core/ui/app_svg_icons.dart';
import '../../../core/ui/lumen_brand_chrome.dart';
import '../../../core/ui/lumenpass_wordmark.dart';

import '../../unlock/application/database_registry.dart';
import '../../autofill/application/autofill_bridge.dart';
import '../../autofill/application/autofill_providers.dart';
import '../../autofill/presentation/autofill_reminder_sheet.dart';
import '../../settings/application/vault_security_provider.dart';
import '../../startup/presentation/startup_router.dart';
import '../../unlock/application/vault_deletion.dart';
import '../../unlock/presentation/delete_vault_dialog.dart';
import '../../unlock/presentation/unlock_vault_screen.dart';
import '../../vault/application/vault_entries_providers.dart';
import '../../vault/application/vault_items_list_providers.dart';
import '../../vault/presentation/vault_create_item.dart';
import '../../vault/presentation/vault_create_item_models.dart';
import '../../vault/presentation/vault_create_item_shared.dart';
import '../../vault/presentation/vault_entry_avatar.dart';
import '../../vault/presentation/vault_entry_context_menu.dart';
import '../../vault/presentation/vault_entry_list_tile.dart';
import '../../vault/presentation/vault_all_items_screen.dart';
import '../../vault/presentation/vault_item_details_modal.dart';
import '../../vault/presentation/vault_items_tab.dart';
import '../../vault/presentation/vault_search_screen.dart';
import '../../vault/presentation/vault_toast.dart';
import '../application/home_vault_providers.dart';
import '../application/mobile_home_tab_provider.dart';
import 'password_generator_modal.dart';
import 'profile_tab.dart';
import 'vault_settings_modal.dart';
import 'version_changelog_modal.dart';

const _homeBackground = Color(0xFFF4F9FA);
const _homeSurface = Colors.white;
const _homeInk = Color(0xFF0A3B48);
const _homeText = Color(0xFF163640);
const _homeMuted = Color(0xFF6B858D);
const _homeBorder = Color(0xFFE3EAF0);
const _homeCardRadius = 12.0;
const _homeCardHeaderBg = _homeInk;
const _homeCardShadows = <BoxShadow>[
  BoxShadow(color: Color(0x100A3B48), blurRadius: 14, offset: Offset(0, 4)),
  BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
];
const _floatingHeaderContentTopPadding = 16.0;
// Keep the touch targets at least kMinInteractiveDimension while fitting icon + label.
const _bottomControlSize = 52.0;
const _bottomControlTapSize = _bottomControlSize;
const _homeContentBottomPadding = _bottomControlTapSize + 38.0;
const _bottomControlScale = 0.75;
const _bottomControlIconSize = 24.0 * _bottomControlScale;
const _bottomControlShadow = <BoxShadow>[
  BoxShadow(color: Color(0x38000000), blurRadius: 14, offset: Offset(0, 4)),
];
const _floatingActionGap = 10.0;

bool _entryIsLoginOrSecureNote(KdbxEntry entry) {
  final t = classifyVaultItemType(entry);
  return t == VaultItemType.login || t == VaultItemType.secureNote;
}

void _openUnlockForVault(
  BuildContext context,
  DatabaseRecord record, {
  bool autoTriggerQuickUnlock = true,
}) {
  final navigator = Navigator.of(context);
  navigator.pushNamedAndRemoveUntil(Routes.vaults, (route) => false);
  navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => UnlockVaultScreen(
        record: record,
        allowPersistentAutoUnlock: false,
        autoTriggerQuickUnlock: autoTriggerQuickUnlock,
      ),
    ),
  );
}

Future<void> _clearPersistentUnlockForRecord(
  WidgetRef ref,
  DatabaseRecord? record,
) async {
  if (record == null) return;
  final svc = ref.read(vaultUnlockServiceProvider);
  final vaultId = await resolvedVaultUnlockId(record, svc);
  await svc.clearPersistentUnlock(vaultId);
}

void _clearActiveVaultSession(WidgetRef ref) {
  // Drop any pending-write state: the in-memory database is about to be
  // disposed, so a stale scheduled save would target the wrong (or closed)
  // vault. Lock paths flush first; this reset is the safety net.
  ref.read(vaultWriteSchedulerProvider).reset();
  ref.read(kdbxRepositoryProvider).closeDatabase();
  ref.read(activeDatabaseProvider.notifier).state = null;
  ref.read(cachedMasterPasswordProvider.notifier).state = null;
  ref.read(vaultSearchUiStateProvider.notifier).clear();
  ref.read(vaultSelectedGroupProvider.notifier).state = kCategoryFilterAll;
  ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = null;
}

bool _isCloudBackedRecord(DatabaseRecord record) {
  if (record.cloudFileId == null || record.cloudFileId!.isEmpty) return false;
  return record.storageType == 'googleDrive' ||
      record.storageType == 'dropbox' ||
      record.storageType == 'oneDrive' ||
      record.storageType == 'webdav' ||
      record.storageType == 'sftp' ||
      record.storageType == 's3';
}

Future<void> _flushCloudSyncBeforeLock(
  BuildContext context,
  DatabaseRecord? record,
) async {
  if (record == null || !_isCloudBackedRecord(record)) return;

  final status = CloudSyncService.instance.statusFor(record.databasePath);
  final dirty = await CloudSyncService.instance.isDirty(record.databasePath);
  if (!status.isBusy && !dirty) return;
  if (!context.mounted) return;

  final rootNavigator = Navigator.of(context, rootNavigator: true);
  final dialog = showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => const _CloudSyncLockDialog(),
  );

  try {
    await CloudSyncService.instance.flush(record);
    await CloudSyncService.instance.awaitPending(record.databasePath);
  } finally {
    if (rootNavigator.canPop()) {
      rootNavigator.pop();
    }
    await dialog;
  }

  if (!context.mounted) return;
  final settled = CloudSyncService.instance.statusFor(record.databasePath);
  final stillDirty = await CloudSyncService.instance.isDirty(
    record.databasePath,
  );
  if (!context.mounted) return;
  if (settled.phase == CloudSyncPhase.error || stillDirty) {
    AppSnackBar.error(
      context,
      'Cloud sync is still pending. Your latest changes stay on this device and will retry on the next sync.',
    );
  }
}

void _showQuickSwitchVaultSheet(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => _QuickSwitchVaultSheet(
      onVaultSelected: (record) {
        Navigator.of(dialogContext).pop();
        _switchVaultFromHome(context, ref, record);
      },
    ),
  );
}

void _switchVaultFromHome(
  BuildContext context,
  WidgetRef ref,
  DatabaseRecord record,
) {
  final activeRecord = ref.read(homeVaultRecordProvider);
  if (activeRecord != null && activeRecord.id == record.id) {
    return;
  }

  final activePath = ref.read(activeDatabaseProvider)?.path;
  if (activePath != null && _vaultPathsMatch(record.databasePath, activePath)) {
    return;
  }

  _clearActiveVaultSession(ref);
  _openUnlockForVault(context, record);
}

String _vaultStorageIconAsset(String storageType) {
  return switch (storageType) {
    'googleDrive' => 'assets/images/google-drive.png',
    'dropbox' => 'assets/images/dropbox.png',
    'oneDrive' => 'assets/images/onedrive.png',
    'webdav' => 'assets/images/webdav.png',
    'sftp' => 'assets/images/sftp.png',
    's3' => 'assets/images/aws-s3-icon.png',
    _ => 'assets/images/dir.png',
  };
}

String _vaultStorageLabel(String storageType) {
  return switch (storageType) {
    'googleDrive' => 'Google Drive',
    'dropbox' => 'Dropbox',
    'oneDrive' => 'OneDrive',
    'webdav' => 'WebDAV',
    'sftp' => 'SFTP',
    's3' => 'Amazon S3',
    _ => 'Local',
  };
}

bool _vaultPathsMatch(String a, String b) {
  return p.normalize(a) == p.normalize(b);
}

String _cleanVaultDisplayName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  return trimmed.replaceFirst(
    RegExp(r'_[a-f0-9]{12}$', caseSensitive: false),
    '',
  );
}

String _quickSwitchVaultName(DatabaseRecord record) {
  final nickname = _cleanVaultDisplayName(record.nickname);
  if (nickname.isNotEmpty) {
    return nickname;
  }

  final cloudFileName = _cleanVaultDisplayName(record.cloudFileName ?? '');
  if (cloudFileName.isNotEmpty) {
    return p.basenameWithoutExtension(cloudFileName);
  }

  final basename = p.basenameWithoutExtension(record.databasePath);
  if (basename.isNotEmpty && basename != '.' && basename != '/') {
    return _cleanVaultDisplayName(basename);
  }

  return 'Vault';
}

String _quickSwitchVaultLocationLabel(DatabaseRecord record) {
  final cloudFileName = (record.cloudFileName ?? '').trim();
  switch (record.storageType) {
    case 'googleDrive':
      return cloudFileName.isEmpty
          ? 'Google Drive'
          : 'Google Drive · $cloudFileName';
    case 'dropbox':
      return cloudFileName.isEmpty ? 'Dropbox' : 'Dropbox · $cloudFileName';
    case 'oneDrive':
      return cloudFileName.isEmpty ? 'OneDrive' : 'OneDrive · $cloudFileName';
    case 'webdav':
      return cloudFileName.isEmpty ? 'WebDAV' : 'WebDAV · $cloudFileName';
    default:
      return p.basename(record.databasePath);
  }
}

bool _isActiveQuickSwitchVault(
  DatabaseRecord record, {
  required DatabaseRecord? activeRecord,
  required String? activePath,
}) {
  if (activeRecord != null && activeRecord.id == record.id) {
    return true;
  }
  if (activePath == null) {
    return false;
  }
  return _vaultPathsMatch(record.databasePath, activePath);
}

List<DatabaseRecord> _sortedQuickSwitchVaults(
  List<DatabaseRecord> records, {
  required DatabaseRecord? activeRecord,
  required String? activePath,
}) {
  final copy = List<DatabaseRecord>.of(records);
  copy.sort((a, b) {
    final aIsActive = _isActiveQuickSwitchVault(
      a,
      activeRecord: activeRecord,
      activePath: activePath,
    );
    final bIsActive = _isActiveQuickSwitchVault(
      b,
      activeRecord: activeRecord,
      activePath: activePath,
    );
    if (aIsActive != bIsActive) {
      return aIsActive ? -1 : 1;
    }
    final aTime = a.lastOpenedAt;
    final bTime = b.lastOpenedAt;
    if (aTime == null && bTime != null) {
      return 1;
    }
    if (aTime != null && bTime == null) {
      return -1;
    }
    if (aTime != null && bTime != null) {
      final byRecent = bTime.compareTo(aTime);
      if (byRecent != 0) {
        return byRecent;
      }
    }
    final byName = _quickSwitchVaultName(
      a,
    ).toLowerCase().compareTo(_quickSwitchVaultName(b).toLowerCase());
    if (byName != 0) {
      return byName;
    }
    return b.addedAt.compareTo(a.addedAt);
  });
  return copy;
}

Future<void> _confirmLockVault(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LumenCardHeader(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: lumenBrandInk),
                SizedBox(width: 9),
                Text(
                  'Lock vault?',
                  style: TextStyle(
                    color: lumenBrandInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'You will need your master password to open this vault again.',
                  style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF243047),
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    LumenGlassButton.secondary(
                      label: 'Cancel',
                      compact: true,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    const SizedBox(width: 8),
                    LumenGlassButton.primary(
                      label: 'Lock',
                      compact: true,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;

  // Capture the record BEFORE tearing down providers.
  final lockedRecord = ref.read(homeVaultRecordProvider);
  // Persist any pending background writes before flushing cloud sync so the
  // upload picks up the latest local state.
  await ref.read(vaultWriteSchedulerProvider).flushNow();
  if (!context.mounted) return;
  await _flushCloudSyncBeforeLock(context, lockedRecord);
  if (!context.mounted) return;
  await _clearPersistentUnlockForRecord(ref, lockedRecord);
  if (!context.mounted) return;

  _clearActiveVaultSession(ref);

  if (!context.mounted) return;

  if (lockedRecord != null) {
    _openUnlockForVault(context, lockedRecord, autoTriggerQuickUnlock: false);
    return;
  }

  // No matching registry record (shouldn't happen in practice) — fall back
  // to the vault picker so the user has a way forward.
  ref.read(mobileHomeTabProvider.notifier).state = MobileHomeTab.home;
  Navigator.of(
    context,
  ).pushNamedAndRemoveUntil(Routes.vaults, (route) => false);
}

class _CloudSyncLockDialog extends StatelessWidget {
  const _CloudSyncLockDialog();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Syncing your latest vault changes…',
                  style: TextStyle(
                    color: Color(0xFF12232C),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _unlockTime;
  Timer? _autoLockTimer;
  late final AppLifecycleListener _lifecycleListener;
  bool _vaultDeleteDialogOpen = false;
  bool _vaultDeletionInProgress = false;
  bool _autoLockInProgress = false;
  bool _autoFillWarningDismissed = false;
  final ReleaseApiClient _releaseApi = ReleaseApiClient();

  @override
  void initState() {
    super.initState();
    _unlockTime = DateTime.now();

    // Apply pending default-tab from startup router + nudge AutoFill setup.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = ref.read(activeHomeTabAfterUnlockProvider);
      if (pending != null) {
        ref.read(mobileHomeTabProvider.notifier).state = pending;
        ref.read(activeHomeTabAfterUnlockProvider.notifier).state = null;
      }
      _promptAutoFillReminder();
    });

    _lifecycleListener = AppLifecycleListener(
      onResume: _resetAutoLockTimer,
      // Persist pending background writes as soon as the app leaves the
      // foreground so a system kill can't discard unflushed edits. The flush
      // is fire-and-forget: the scheduler serializes saves internally and the
      // lock path flushes again (awaited) if the user locks manually.
      onInactive: () =>
          unawaited(ref.read(vaultWriteSchedulerProvider).flushNow()),
      onPause: () =>
          unawaited(ref.read(vaultWriteSchedulerProvider).flushNow()),
    );

    // Arm the auto-lock timer only after persisted settings have loaded from
    // storage. Reading the provider before _load() completes would return the
    // default (fourHours) even when the user saved "Never", causing a spurious
    // lock. The ref.listen in build() re-arms the timer whenever the setting
    // changes, so this deferred call is only needed for the initial arm.
    unawaited(
      ref.read(vaultSecuritySettingsProvider.notifier).loaded.then((_) {
        if (mounted) _resetAutoLockTimer();
      }),
    );

    unawaited(_checkForNewVersionSilently());
  }

  /// Surfaces the "Turn On AutoFill" sheet right after the vault opens if
  /// the provider isn't enabled yet. Delayed by a frame so the HomeScreen
  /// has time to paint before the modal slides in — avoids flashing the
  /// sheet on top of an empty scaffold.
  void _promptAutoFillReminder() {
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      // ignore: discarded_futures
      maybeShowAutoFillReminder(context, ref);
    });
  }

  @override
  void dispose() {
    _autoLockTimer?.cancel();
    _lifecycleListener.dispose();
    _releaseApi.close();
    super.dispose();
  }

  void _resetAutoLockTimer() {
    _autoLockTimer?.cancel();
    final minutes = ref.read(vaultSecuritySettingsProvider).autoLock.minutes;
    if (minutes == null) return; // "Never"

    final lockAt = (_unlockTime ?? DateTime.now()).add(
      Duration(minutes: minutes),
    );
    final remaining = lockAt.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _doAutoLock();
      return;
    }
    _autoLockTimer = Timer(remaining, _doAutoLock);
  }

  void _doAutoLock() {
    unawaited(_doAutoLockAsync());
  }

  Future<void> _doAutoLockAsync() async {
    if (!mounted || _vaultDeletionInProgress || _autoLockInProgress) return;
    _autoLockInProgress = true;
    try {
      await _lockAfterTimeout();
    } finally {
      _autoLockInProgress = false;
    }
  }

  Future<void> _lockAfterTimeout() async {
    final lockedRecord = ref.read(homeVaultRecordProvider);
    await ref.read(vaultWriteSchedulerProvider).flushNow();
    if (!mounted) return;
    await _flushCloudSyncBeforeLock(context, lockedRecord);
    if (!mounted) return;
    await _clearPersistentUnlockForRecord(ref, lockedRecord);
    if (!mounted) return;
    _clearActiveVaultSession(ref);

    if (lockedRecord != null) {
      _openUnlockForVault(context, lockedRecord, autoTriggerQuickUnlock: false);
      return;
    }

    // Fallback only when the registry lost track of the active vault.
    ref.read(mobileHomeTabProvider.notifier).state = MobileHomeTab.home;
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(Routes.vaults, (route) => false);
  }

  Future<void> _deleteActiveVault() async {
    if (_vaultDeleteDialogOpen || _autoLockInProgress) return;
    final record = ref.read(homeVaultRecordProvider);
    if (record == null) {
      AppSnackBar.error(context, 'Could not identify the active vault.');
      return;
    }

    final deletion = ref.read(createVaultDeletionProvider)(record);
    _vaultDeleteDialogOpen = true;
    try {
      final deleted = await showDeleteVaultDialog(
        context,
        vaultName: record.nickname,
        isLocal: record.storageType == 'local',
        databaseDeletionStarted: () => deletion.databaseDeletionStarted,
        onDelete: () async {
          if (!mounted || _autoLockInProgress) {
            throw StateError('The vault is locking. Unlock it and try again.');
          }
          _vaultDeletionInProgress = true;
          _autoLockTimer?.cancel();
          try {
            await deletion.execute(
              closeActiveVault: () => _clearActiveVaultSession(ref),
            );
          } catch (_) {
            if (mounted && !deletion.databaseDeletionStarted) {
              _vaultDeletionInProgress = false;
              _resetAutoLockTimer();
            }
            rethrow;
          }
        },
      );
      if (!mounted || !deleted) return;

      ref.read(mobileHomeTabProvider.notifier).state = MobileHomeTab.home;
      unawaited(
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.vaults, (_) => false),
      );
    } finally {
      _vaultDeleteDialogOpen = false;
      _vaultDeletionInProgress = false;
      if (mounted && ref.read(activeDatabaseProvider) != null) {
        _resetAutoLockTimer();
      }
    }
  }

  Future<void> _checkForNewVersionSilently() async {
    String? platformKey;
    if (Platform.isIOS) {
      platformKey = 'ios';
    } else if (Platform.isAndroid) {
      platformKey = 'android';
    }
    if (platformKey == null) return;

    try {
      final info = await AppRuntimeInfoService.load();
      developer.log(
        'version-check: runtime info = $info',
        name: 'version_check',
      );
      if (info == null) return;
      final localCombined = info.buildNumber.isNotEmpty
          ? '${info.version}+${info.buildNumber}'
          : info.version;
      final latest = await _releaseApi.fetchLatest(platform: platformKey);
      developer.log(
        'version-check: latest=${latest.version} local=$localCombined '
        'cmp=${compareReleaseVersions(latest.version, localCombined)}',
        name: 'version_check',
      );
      if (!mounted) return;
      if (compareReleaseVersions(latest.version, localCombined) > 0) {
        AppSnackBar.info(
          context,
          'A new version is available: v${formatReleaseVersion(latest.version)}',
          onTap: () => showVersionChangeLogModal(context, latest),
        );
      }
    } catch (err, stackTrace) {
      developer.log(
        'version-check failed: $err',
        name: 'version_check',
        error: err,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-arm timer when auto-lock setting changes.
    ref.listen(
      vaultSecuritySettingsProvider.select((s) => s.autoLock),
      (previous, next) => _resetAutoLockTimer(),
    );

    ref.listen<bool>(vaultItemsIsDeletingProvider, (previous, next) {
      if (previous == true && next == false && mounted) {
        showVaultFloatingToast(context, 'Entry deleted');
      }
    });

    // When the vault is re-unlocked or switched to another vault,
    // reset the auto-lock timer and re-allow the AutoFill warning banner.
    ref.listen<dynamic>(activeDatabaseProvider, (previous, next) {
      if (!identical(previous, next) && _autoFillWarningDismissed) {
        setState(() => _autoFillWarningDismissed = false);
      }
      if (previous == null && next != null) {
        _unlockTime = DateTime.now();
        _resetAutoLockTimer();
        _promptAutoFillReminder();
      }
    });

    final tab = ref.watch(mobileHomeTabProvider);
    final isDeleting = ref.watch(vaultItemsIsDeletingProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lumenBrandSystemOverlayStyle,
      child: Scaffold(
        backgroundColor: _homeBackground,
        body: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: _homeBackground)),
            Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: switch (tab) {
                    MobileHomeTab.home => ListView(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        _floatingHeaderContentTopPadding,
                        20,
                        _homeContentBottomPadding,
                      ),
                      children: [
                        const _QuickAccessSection(),
                        const SizedBox(height: 14),
                        _AutoFillWarningBanner(
                          dismissed: _autoFillWarningDismissed,
                          onDismiss: () =>
                              setState(() => _autoFillWarningDismissed = true),
                        ),
                        const _ProfileSummaryBar(),
                        const SizedBox(height: 14),
                        const _LastUsedSection(),
                        const SizedBox(height: 14),
                        const _RecentCreatedSection(),
                        const SizedBox(height: 14),
                        const _TagsSection(),
                      ],
                    ),
                    MobileHomeTab.items => const VaultItemsTab(),
                    MobileHomeTab.totp => const _TotpTab(),
                    MobileHomeTab.profile => ProfileTab(
                      headerContentTopPadding:
                          _floatingHeaderContentTopPadding,
                      onDeleteVault: _deleteActiveVault,
                    ),
                  },
                ),
              ],
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _BottomNavBar(),
            ),
            if (isDeleting)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x55000000),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _AddTotpStep { input, preview, target }

enum _TotpSaveMode { existingItem, newItem }

void showAddTotpOverlay(
  BuildContext context, {
  bool autoOpenScanner = false,
}) {
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: false,
      pageBuilder: (ctx, animation, secondaryAnimation) => _AddTotpOverlay(
        onClose: () => Navigator.of(ctx).pop(),
        autoOpenScanner: autoOpenScanner,
      ),
    ),
  );
}

class _AddTotpOverlay extends ConsumerStatefulWidget {
  const _AddTotpOverlay({
    required this.onClose,
    this.autoOpenScanner = false,
  });

  final VoidCallback onClose;
  final bool autoOpenScanner;

  @override
  ConsumerState<_AddTotpOverlay> createState() => _AddTotpOverlayState();
}

class _AddTotpOverlayState extends ConsumerState<_AddTotpOverlay> {
  static const TOTPService _totpService = TOTPService();

  _AddTotpStep _step = _AddTotpStep.input;
  final TextEditingController _manualCtrl = TextEditingController();
  final TextEditingController _itemSearchCtrl = TextEditingController();
  // New-item form controllers (used when _saveMode == newItem).
  final TextEditingController _newTitleCtrl = TextEditingController();
  final TextEditingController _newEmailCtrl = TextEditingController();
  final TextEditingController _newWebsiteCtrl = TextEditingController();
  bool _newItemDefaultsApplied = false;
  Timer? _timer;
  DateTime _now = DateTime.now();
  String? _otpauthUrl;
  String? _error;
  String _itemQuery = '';
  String? _selectedEntryUuid;
  _TotpSaveMode _saveMode = _TotpSaveMode.existingItem;
  bool _isLaunchingScanner = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenScanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _scanWithCamera();
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _manualCtrl.dispose();
    _itemSearchCtrl.dispose();
    _newTitleCtrl.dispose();
    _newEmailCtrl.dispose();
    _newWebsiteCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  String? _normalizeOtpAuth(String input) {
    final trimmed = input.trim();
    var uri = Uri.tryParse(trimmed);
    if (uri?.scheme != 'otpauth') {
      final secret = trimmed.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      uri = Uri(
        scheme: 'otpauth',
        host: 'totp',
        path: '/Account',
        queryParameters: {'secret': secret, 'issuer': 'Added manually'},
      );
    }
    if (uri == null || uri.host != 'totp') return null;

    try {
      final params = uri.queryParameters;
      final secret = params['secret'] ?? '';
      final period = int.tryParse(params['period'] ?? '30');
      final digits = int.tryParse(params['digits'] ?? '6');
      final algorithm = (params['algorithm'] ?? 'SHA1').toUpperCase();
      if (uri.pathSegments.isEmpty ||
          !RegExp(r'^[A-Z2-7]{8,}=*$', caseSensitive: false).hasMatch(secret) ||
          period == null ||
          period <= 0 ||
          digits == null ||
          digits < 6 ||
          digits > 8 ||
          !const {'SHA1', 'SHA256', 'SHA512'}.contains(algorithm)) {
        return null;
      }
      final url = uri.toString();
      return _totpService.isValidOtpAuth(url) ? url : null;
    } on FormatException {
      return null;
    }
  }

  ({String issuer, String account}) _parseOtpInfo(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      return (issuer: '', account: '');
    }
    final path = uri.pathSegments.join('/').trim();
    String issuer = uri.queryParameters['issuer']?.trim() ?? '';
    String account = path;
    if (path.contains(':')) {
      final parts = path.split(':');
      if (issuer.isEmpty) {
        issuer = parts.first.trim();
      }
      account = parts.sublist(1).join(':').trim();
    }
    if (issuer.isEmpty) {
      issuer = account;
    }
    if (account == issuer) {
      account = '';
    }
    return (issuer: issuer, account: account);
  }

  void _goToPreviewFromInput(String rawInput) {
    final normalized = _normalizeOtpAuth(rawInput);
    if (normalized == null) {
      setState(
        () => _error = 'Enter a valid otpauth:// URL or Base32 TOTP secret.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    if (_otpauthUrl != normalized) {
      _newTitleCtrl.clear();
      _newEmailCtrl.clear();
      _newWebsiteCtrl.clear();
      _newItemDefaultsApplied = false;
    }
    setState(() {
      _otpauthUrl = normalized;
      _error = null;
      _now = DateTime.now();
      _step = _AddTotpStep.preview;
    });
    _startTimer();
  }

  void _goToPreview() => _goToPreviewFromInput(_manualCtrl.text);

  Future<void> _scanWithCamera() async {
    if (_isLaunchingScanner || _isSaving) return;
    setState(() {
      _isLaunchingScanner = true;
      _error = null;
    });
    final scanned = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _TotpCameraScannerSheet(),
    );
    if (!mounted) return;
    setState(() => _isLaunchingScanner = false);
    if (scanned == null || scanned.trim().isEmpty) return;
    _manualCtrl.text = scanned.trim();
    _goToPreviewFromInput(scanned);
  }

  void _goToTarget() {
    final entries = _sortedEntries(
      ref
          .read(vaultVisibleEntriesProvider)
          .where(_entryIsLoginOrSecureNote)
          .toList(),
    );
    _seedNewItemDefaults();
    setState(() {
      _step = _AddTotpStep.target;
      if (entries.isEmpty) {
        _saveMode = _TotpSaveMode.newItem;
        _selectedEntryUuid = null;
      } else {
        _saveMode = _TotpSaveMode.existingItem;
        _selectedEntryUuid = null;
      }
    });
  }

  /// Pre-fills the new-item form from the parsed otpauth info the first time
  /// the target step is shown, so the title is never blank.
  void _seedNewItemDefaults() {
    if (_newItemDefaultsApplied) return;
    final url = _otpauthUrl;
    if (url == null) return;
    final info = _parseOtpInfo(url);
    if (_newTitleCtrl.text.trim().isEmpty) {
      _newTitleCtrl.text = info.issuer.isNotEmpty
          ? info.issuer
          : (info.account.isNotEmpty ? info.account : 'Authenticator');
    }
    if (_newEmailCtrl.text.trim().isEmpty &&
        info.account.isNotEmpty &&
        info.account.toLowerCase() != 'account') {
      _newEmailCtrl.text = info.account;
    }
    _newItemDefaultsApplied = true;
  }

  List<KdbxEntry> _sortedEntries(List<KdbxEntry> entries) {
    final copy = List<KdbxEntry>.of(entries);
    copy.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return copy;
  }

  List<KdbxEntry> _filterEntries(List<KdbxEntry> entries, String query) {
    final terms = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList(growable: false);
    if (terms.isEmpty) return entries;
    return entries
        .where((entry) {
          final haystack = [
            entry.title,
            entry.username ?? '',
            entry.url ?? '',
            entry.notes ?? '',
            ...entry.tags,
          ].join(' ').toLowerCase();
          return terms.every(haystack.contains);
        })
        .toList(growable: false);
  }

  Future<void> _createNewItemWithTotp({required String otpAuthUrl}) async {
    final repository = ref.read(kdbxRepositoryProvider);
    final categories = ref.read(vaultSidebarCategoriesProvider);
    final selectedGroupUuid = ref.read(vaultSelectedGroupProvider);
    final targetGroupUuid = resolveEffectiveCategoryUuid(
      categories: categories,
      rootGroupUuid: repository.rootGroupUuid,
      selectedGroupUuid: selectedGroupUuid,
    );
    if (targetGroupUuid == null || targetGroupUuid.isEmpty) {
      throw const VaultStateException('Select a category before saving');
    }

    final title = _newTitleCtrl.text.trim();
    final email = _newEmailCtrl.text.trim();
    final website = _newWebsiteCtrl.text.trim();
    final fields = <EntryField>[
      EntryField(key: AppKdbxFieldKeys.title, value: title, isStandard: true),
      if (email.isNotEmpty)
        EntryField(
          key: AppKdbxFieldKeys.userName,
          value: email,
          isStandard: true,
        ),
      if (website.isNotEmpty && website != 'https://')
        EntryField(key: AppKdbxFieldKeys.url, value: website, isStandard: true),
      EntryField(
        key: AppKdbxFieldKeys.otpAuth,
        value: otpAuthUrl,
        isProtected: true,
        isStandard: true,
      ),
    ];

    await repository.createEntry(groupUuid: targetGroupUuid, fields: fields);
  }

  Future<void> _confirmAddTotp() async {
    final url = _otpauthUrl;
    if (url == null || url.trim().isEmpty || _isSaving) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final repository = ref.read(kdbxRepositoryProvider);
      if (_saveMode == _TotpSaveMode.existingItem) {
        final selectedUuid = _selectedEntryUuid;
        if (selectedUuid == null ||
            !ref
                .read(vaultVisibleEntriesProvider)
                .any(
                  (entry) =>
                      entry.uuid == selectedUuid &&
                      _entryIsLoginOrSecureNote(entry),
                )) {
          throw const VaultStateException('Select an item to add 2FA');
        }
        await repository.setEntryTotp(entryUuid: selectedUuid, otpAuthUrl: url);
      } else {
        if (_newTitleCtrl.text.trim().isEmpty) {
          throw const VaultStateException('Title is required');
        }
        await _createNewItemWithTotp(otpAuthUrl: url);
      }

      if (!mounted) return;
      publishAndScheduleSave(ref, repository);
      final success = _saveMode == _TotpSaveMode.existingItem
          ? '2FA code added to item'
          : 'New item with 2FA created';
      AppSnackBar.success(context, success);
      widget.onClose();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppSnackBar.error(context, 'Unable to add 2FA code: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final previousStep = switch (_step) {
      _AddTotpStep.input => null,
      _AddTotpStep.preview => _AddTotpStep.input,
      _AddTotpStep.target => _AddTotpStep.preview,
    };
    final isTargetStep = _step == _AddTotpStep.target;

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: widget.onClose,
        child: Container(
          color: const Color(0x52000000),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
          child: GestureDetector(
            onTap: () {},
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Container(
                width: MediaQuery.sizeOf(context).width - 32,
                constraints: BoxConstraints(maxWidth: isTargetStep ? 560 : 520),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDFDFE),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _homeCardShadows,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TotpModalHeader(
                      title: isTargetStep ? 'Save 2FA Code' : 'Add 2FA Code',
                      onClose: widget.onClose,
                      onBack: previousStep == null
                          ? null
                          : () => setState(() => _step = previousStep),
                    ),
                    switch (_step) {
                      _AddTotpStep.input => _buildInputStep(context),
                      _AddTotpStep.preview => _buildPreviewStep(),
                      _AddTotpStep.target => _buildTargetStep(),
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputStep(BuildContext context) {
    final canContinue = _manualCtrl.text.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Scan QR with camera or paste an otpauth URL/setup key manually.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF667085),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          LumenGlassButton.primary(
            label: _isLaunchingScanner
                ? 'Opening camera...'
                : 'Scan QR With Camera',
            icon: Icons.qr_code_scanner_rounded,
            expanded: true,
            height: 44,
            borderRadius: 10,
            isLoading: _isLaunchingScanner,
            onPressed: _isLaunchingScanner ? null : _scanWithCamera,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE4E9F2))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'or enter manually',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF8A97AC),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xFFE4E9F2))),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _manualCtrl,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _goToPreview(),
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: 'otpauth://totp/... or TOTP secret (Base32)',
              hintStyle: const TextStyle(
                color: Color(0xFF98A2B3),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              fillColor: const Color(0xFFF7F9FB),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFD8DEE8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFD8DEE8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF4B6CFF)),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFE53E3E),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LumenGlassButton.secondary(
                  label: 'Cancel',
                  expanded: true,
                  height: 42,
                  borderRadius: 10,
                  onPressed: widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LumenGlassButton.primary(
                  label: 'Continue',
                  expanded: true,
                  height: 42,
                  borderRadius: 10,
                  onPressed: canContinue ? _goToPreview : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewStep() {
    final url = _otpauthUrl!;
    final info = _parseOtpInfo(url);
    final rawCode = _totpService.generateCode(url, timestamp: _now);
    final formattedCode = _formatTotpCode(rawCode);
    final seconds = _totpService.secondsRemaining(url, timestamp: _now);
    final countdownColor = _totpCountdownColor(seconds);
    final period =
        int.tryParse(Uri.parse(url).queryParameters['period'] ?? '') ?? 30;
    final progress = seconds / period;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16,
                  color: Color(0xFF059669),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '2FA code ready to add',
                    style: TextStyle(
                      color: Color(0xFF065F46),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (info.issuer.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              info.issuer,
              style: const TextStyle(
                color: Color(0xFF202939),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (info.account.isNotEmpty)
              Text(
                info.account,
                style: const TextStyle(
                  color: Color(0xFF73839D),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE4E9F2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Current TOTP Code',
                  style: TextStyle(
                    color: Color(0xFF8A97AC),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      formattedCode,
                      style: const TextStyle(
                        color: Color(0xFF1F2937),
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        height: 1,
                      ),
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${seconds.toString().padLeft(2, '0')}s',
                          style: TextStyle(
                            color: countdownColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 78,
                          height: 4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: const Color(0xFFE8EDF5),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                countdownColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onClose,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3E4A5E),
                    side: const BorderSide(color: Color(0xFFD6DCE6)),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Dismiss'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _isSaving ? null : _goToTarget,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0A3B48),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text('Next'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetStep() {
    final entries = _sortedEntries(
      ref
          .watch(vaultVisibleEntriesProvider)
          .where(_entryIsLoginOrSecureNote)
          .toList(),
    );
    final filteredEntries = _filterEntries(entries, _itemQuery);
    final hasEntries = entries.isNotEmpty;
    final url = _otpauthUrl!;
    final info = _parseOtpInfo(url);
    final rawCode = _totpService.generateCode(url, timestamp: _now);
    final formattedCode = _formatTotpCode(rawCode);
    final seconds = _totpService.secondsRemaining(url, timestamp: _now);
    final countdownColor = _totpCountdownColor(seconds);
    final selected = entries
        .where((entry) => entry.uuid == _selectedEntryUuid)
        .firstOrNull;
    final replacesTotp =
        _saveMode == _TotpSaveMode.existingItem &&
        selected != null &&
        entryHasTotp(selected);
    final canSave =
        !_isSaving && (_saveMode == _TotpSaveMode.newItem || selected != null);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE5EAF1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (info.issuer.isNotEmpty)
                        Text(
                          info.issuer,
                          style: const TextStyle(
                            color: Color(0xFF202939),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (info.account.isNotEmpty)
                        Text(
                          info.account,
                          style: const TextStyle(
                            color: Color(0xFF73839D),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        formattedCode,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: countdownColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${seconds.toString().padLeft(2, '0')}s',
                    style: TextStyle(
                      color: countdownColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FA),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD6DCE6)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: hasEntries
                        ? () => setState(
                            () => _saveMode = _TotpSaveMode.existingItem,
                          )
                        : null,
                    child: Container(
                      alignment: Alignment.center,
                      color: _saveMode == _TotpSaveMode.existingItem
                          ? const Color(0xFF0A3B48)
                          : Colors.transparent,
                      child: Text(
                        'Add To Existing Item',
                        style: TextStyle(
                          color: _saveMode == _TotpSaveMode.existingItem
                              ? Colors.white
                              : const Color(0xFF475467),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, color: const Color(0xFFD6DCE6)),
                Expanded(
                  child: InkWell(
                    onTap: () =>
                        setState(() => _saveMode = _TotpSaveMode.newItem),
                    child: Container(
                      alignment: Alignment.center,
                      color: _saveMode == _TotpSaveMode.newItem
                          ? const Color(0xFF0A3B48)
                          : Colors.transparent,
                      child: Text(
                        'Create New Item',
                        style: TextStyle(
                          color: _saveMode == _TotpSaveMode.newItem
                              ? Colors.white
                              : const Color(0xFF475467),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_saveMode == _TotpSaveMode.existingItem) ...[
            TextField(
              controller: _itemSearchCtrl,
              onChanged: (value) => setState(() => _itemQuery = value),
              style: const TextStyle(
                color: Color(0xFF1F2937),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Search item to attach this 2FA',
                hintStyle: const TextStyle(
                  color: Color(0xFF98A2B3),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF6E8A93),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                fillColor: const Color(0xFFF7F9FB),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFD8DEE8)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFD8DEE8)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF4B6CFF)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE4E9F2)),
              ),
              clipBehavior: Clip.antiAlias,
              child: !hasEntries
                  ? const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      child: Text(
                        'No items found in this vault. Choose "Create New Item".',
                        style: TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : filteredEntries.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      child: Text(
                        'No matching items',
                        style: TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      primary: false,
                      padding: EdgeInsets.zero,
                      itemCount: filteredEntries.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1, color: Color(0xFFF0F3F8)),
                      itemBuilder: (context, index) {
                        final entry = filteredEntries[index];
                        final selected = entry.uuid == _selectedEntryUuid;
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedEntryUuid = entry.uuid),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  VaultEntryAvatar(entry: entry, size: 28),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      entry.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF163640),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    selected
                                        ? Icons.radio_button_checked_rounded
                                        : Icons.radio_button_off_rounded,
                                    size: 18,
                                    color: selected
                                        ? const Color(0xFF0A3B48)
                                        : const Color(0xFF9AA7BA),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ] else ...[
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LoginFormField(
                      label: 'title',
                      controller: _newTitleCtrl,
                      icon: Icons.title_rounded,
                      iconColor: const Color(0xFF0A3B48),
                      hintText: 'Item title (required)',
                    ),
                    const SizedBox(height: 12),
                    LoginFormField(
                      label: 'email',
                      controller: _newEmailCtrl,
                      icon: Icons.alternate_email_rounded,
                      iconColor: const Color(0xFF5C7CFA),
                      hintText: 'name@example.com (optional)',
                    ),
                    const SizedBox(height: 12),
                    LoginFormField(
                      label: 'website / url',
                      controller: _newWebsiteCtrl,
                      icon: Icons.public_rounded,
                      iconColor: const Color(0xFF635BDB),
                      hintText: 'https://example.com (optional)',
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (replacesTotp) ...[
            const SizedBox(height: 10),
            const Text(
              'This item already has a 2FA code. Saving will replace it.',
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () => setState(() => _step = _AddTotpStep.preview),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3E4A5E),
                    side: const BorderSide(color: Color(0xFFD6DCE6)),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: canSave ? _confirmAddTotp : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0A3B48),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    _isSaving
                        ? 'Saving...'
                        : switch (_saveMode) {
                            _TotpSaveMode.existingItem =>
                              replacesTotp ? 'Replace 2FA' : 'Add To Item',
                            _TotpSaveMode.newItem => 'Create Item',
                          },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotpCameraScannerSheet extends StatefulWidget {
  const _TotpCameraScannerSheet();

  @override
  State<_TotpCameraScannerSheet> createState() =>
      _TotpCameraScannerSheetState();
}

class _TotpCameraScannerSheetState extends State<_TotpCameraScannerSheet> {
  late final MobileScannerController _controller;
  bool _handled = false;
  bool _torchOn = false;
  bool _frontCamera = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      _handled = true;
      Navigator.of(context).pop(raw);
      return;
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (!mounted) return;
    setState(() => _torchOn = !_torchOn);
  }

  Future<void> _switchCamera() async {
    await _controller.switchCamera();
    if (!mounted) return;
    setState(() => _frontCamera = !_frontCamera);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.86,
        decoration: const BoxDecoration(
          color: Color(0xFF0C1820),
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
              child: Row(
                children: [
                  const Text(
                    'Scan TOTP QR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _toggleTorch,
                    icon: Icon(
                      _torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: _switchCamera,
                    icon: Icon(
                      _frontCamera
                          ? Icons.camera_rear_rounded
                          : Icons.camera_front_rounded,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _controller,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) {
                          return Container(
                            color: const Color(0xFF101A23),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              'Camera unavailable. Please allow camera permission in settings, or use manual input.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          );
                        },
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xAAFFFFFF),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 18),
              child: Text(
                'Point the camera at the QR code',
                style: TextStyle(
                  color: Color(0xFFD6E1EC),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: _homeText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: _homeMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotpModalHeader extends StatelessWidget {
  const _TotpModalHeader({
    required this.title,
    required this.onClose,
    this.onBack,
  });

  final String title;
  final VoidCallback onClose;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _homeInk,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 6, 2),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

final _totpGridModeProvider = StateProvider<bool>((ref) => false);

class _TotpTab extends ConsumerStatefulWidget {
  const _TotpTab();

  @override
  ConsumerState<_TotpTab> createState() => _TotpTabState();
}

class _TotpTabState extends ConsumerState<_TotpTab>
    with WidgetsBindingObserver {
  static const _totp = TOTPService();
  static const _cardRadius = BorderRadius.all(Radius.circular(10));
  final _searchController = TextEditingController();
  Timer? _clock;

  /// Broadcast ticker. Using a [ValueNotifier] instead of `setState` on every
  /// tick means only the rows that actually show the TOTP countdown rebuild
  /// each second — the surrounding tab, search bar, and entry list stay put.
  late final ValueNotifier<DateTime> _nowNotifier;

  // Match both the saved secret and its own rotation window.
  final Map<String, ({String? url, int expiresAt, String? code})> _codeCache =
      {};

  @override
  void initState() {
    super.initState();
    _nowNotifier = ValueNotifier<DateTime>(DateTime.now());
    WidgetsBinding.instance.addObserver(this);
    _startClock();
  }

  @override
  void deactivate() {
    // Fired when the element is removed (tab switch, navigation pop, etc).
    // Stop the ticker immediately so we never tick after the user has left
    // this tab, even in the brief window before `dispose` runs.
    _stopClock();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopClock();
    _nowNotifier.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause the per-second ticker whenever the app is not in the foreground
    // — avoids burning CPU and scheduling frame callbacks while nothing on
    // this screen is visible.
    switch (state) {
      case AppLifecycleState.resumed:
        _startClock();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _stopClock();
        break;
    }
  }

  void _startClock() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _stopClock();
        return;
      }
      _nowNotifier.value = DateTime.now();
    });
  }

  void _stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  String? _cachedCode(KdbxEntry entry, DateTime now, int secondsRemaining) {
    final url = entry.otpAuthUrl;
    final expiresAt = now.millisecondsSinceEpoch ~/ 1000 + secondsRemaining;
    final cached = _codeCache[entry.uuid];
    if (cached != null && cached.url == url && cached.expiresAt == expiresAt) {
      return cached.code;
    }
    final code = _totp.generateCode(url, timestamp: now);
    _codeCache[entry.uuid] = (url: url, expiresAt: expiresAt, code: code);
    return code;
  }

  Future<void> _showTotpActions(KdbxEntry entry) async {
    FocusScope.of(context).unfocus();
    final action = await showModalBottomSheet<_TotpRowAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _homeSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) {
        final navigator = Navigator.of(sheetContext);
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TotpModalHeader(
                title: entry.title,
                onClose: () => navigator.pop(),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TotpActionTile(
                      icon: Icons.edit_rounded,
                      label: 'Edit Item',
                      description: 'Update name, credentials, or details',
                      onTap: () => navigator.pop(_TotpRowAction.edit),
                    ),
                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: _homeBorder,
                    ),
                    _TotpActionTile(
                      icon: Icons.delete_rounded,
                      label: 'Delete Item',
                      description: 'Permanently remove this item',
                      isDestructive: true,
                      onTap: () => navigator.pop(_TotpRowAction.delete),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;
    switch (action) {
      case _TotpRowAction.edit:
        showEditItemModal(context, entry: entry);
        break;
      case _TotpRowAction.delete:
        await _confirmDeleteTotp(entry);
        break;
      case null:
        break;
    }
  }

  Future<void> _confirmDeleteTotp(KdbxEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text(
          'Are you sure you want to permanently delete "${entry.title}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB42318),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    ref.read(vaultItemsIsDeletingProvider.notifier).state = true;
    try {
      final repo = ref.read(kdbxRepositoryProvider);
      await repo.deleteEntry(entry.uuid);
      publishAndScheduleSave(ref, repo);
      if (!mounted) return;
      AppSnackBar.success(context, 'Deleted ${entry.title}');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Failed to delete: $e');
    } finally {
      if (mounted) {
        ref.read(vaultItemsIsDeletingProvider.notifier).state = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gridMode = ref.watch(_totpGridModeProvider);
    final entries = ref.watch(vaultVisibleEntriesProvider);
    final totpEntries =
        entries
            .where((e) => _entryIsLoginOrSecureNote(e) && entryHasTotp(e))
            .toList(growable: false)
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
    final activeUuids = totpEntries.map((entry) => entry.uuid).toSet();
    _codeCache.removeWhere((uuid, _) => !activeUuids.contains(uuid));
    final query = _searchController.text.trim().toLowerCase();
    final terms = query.split(RegExp(r'\s+'));
    final results = query.isEmpty
        ? totpEntries
        : totpEntries
              .where((entry) {
                final searchableText = [
                  entry.title,
                  entry.username,
                  entry.url,
                ].nonNulls.join(' ').toLowerCase();
                return terms.every(searchableText.contains);
              })
              .toList(growable: false);

    const contentPadding = EdgeInsets.fromLTRB(
      20,
      6,
      20,
      _homeContentBottomPadding + _bottomControlTapSize + _floatingActionGap,
    );
    const keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.onDrag;
    Widget buildCard(BuildContext context, int index) =>
        _buildCard(results[index], gridMode: gridMode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(color: _homeText, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search authenticator items',
                    hintStyle: const TextStyle(color: _homeMuted, fontSize: 14),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _homeMuted,
                      size: 20,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear authenticator search',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(_searchController.clear),
                          ),
                    filled: true,
                    fillColor: _homeSurface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: const OutlineInputBorder(borderRadius: _cardRadius),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: _cardRadius,
                      borderSide: BorderSide(color: _homeBorder),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: _cardRadius,
                      borderSide: BorderSide(color: _homeInk),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: gridMode
                    ? 'Switch to list view'
                    : 'Switch to grid view',
                onPressed: () =>
                    ref.read(_totpGridModeProvider.notifier).state = !gridMode,
                style: IconButton.styleFrom(
                  backgroundColor: _homeSurface,
                  foregroundColor: _homeInk,
                  side: const BorderSide(color: _homeBorder),
                  shape: const RoundedRectangleBorder(
                    borderRadius: _cardRadius,
                  ),
                  minimumSize: const Size.square(48),
                ),
                icon: Icon(
                  gridMode ? Icons.view_list_rounded : Icons.grid_view_rounded,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: results.isEmpty
              ? _PlaceholderTab(
                  title: 'TOTP',
                  message: totpEntries.isEmpty
                      ? 'No items with TOTP in this vault yet.'
                      : 'No matching authenticator items.',
                )
              : gridMode
              ? GridView.builder(
                  key: ValueKey(query),
                  keyboardDismissBehavior: keyboardDismissBehavior,
                  padding: contentPadding,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    mainAxisExtent:
                        62 + MediaQuery.textScalerOf(context).scale(26),
                  ),
                  itemBuilder: buildCard,
                  itemCount: results.length,
                )
              : ListView.separated(
                  key: ValueKey(query),
                  keyboardDismissBehavior: keyboardDismissBehavior,
                  padding: contentPadding,
                  itemBuilder: buildCard,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemCount: results.length,
                ),
        ),
      ],
    );
  }

  Widget _buildCard(KdbxEntry entry, {required bool gridMode}) {
    // Only visible cards subscribe to the countdown, not the search controls.
    return ValueListenableBuilder<DateTime>(
      valueListenable: _nowNotifier,
      builder: (context, now, _) {
        final secondsRemaining = _totp.secondsRemaining(
          entry.otpAuthUrl,
          timestamp: now,
        );
        final rawCode = _cachedCode(entry, now, secondsRemaining);
        final accent = _totpCountdownColor(secondsRemaining);
        final countdown = Text(
          '${secondsRemaining.toString().padLeft(2, '0')}s',
          style: TextStyle(
            color: accent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        );
        final title = Row(
          children: [
            VaultEntryAvatar(entry: entry, size: 27),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _homeText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (!gridMode) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 13, color: accent),
                    const SizedBox(width: 4),
                    countdown,
                  ],
                ),
              ),
            ],
          ],
        );
        final code = Text(
          _formatTotpCode(rawCode),
          maxLines: 1,
          style: TextStyle(
            color: accent,
            fontSize: gridMode ? 26 : 28,
            height: 1,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        );

        return DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: _cardRadius,
            boxShadow: _homeCardShadows,
          ),
          child: Material(
            color: _homeSurface,
            shape: const RoundedRectangleBorder(
              borderRadius: _cardRadius,
              side: BorderSide(color: _homeBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: _cardRadius,
              onTap: () async {
                final rawToCopy = (rawCode ?? '').replaceAll(
                  RegExp(r'\s+'),
                  '',
                );
                if (rawToCopy.isEmpty) return;
                await Clipboard.setData(ClipboardData(text: rawToCopy));
                if (!context.mounted) return;
                AppSnackBar.success(context, 'Copied TOTP for ${entry.title}');
              },
              onLongPress: () {
                HapticFeedback.mediumImpact();
                _showTotpActions(entry);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 6),
                    if (gridMode)
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: code,
                            ),
                          ),
                          const SizedBox(width: 6),
                          countdown,
                        ],
                      )
                    else
                      code,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _formatTotpCode(String? raw) {
  final value = (raw ?? '').replaceAll(RegExp(r'\s+'), '');
  if (value.length == 6) {
    return '${value.substring(0, 3)} ${value.substring(3)}';
  }
  return value.isEmpty ? '------' : value;
}

Color _totpCountdownColor(int secondsRemaining) {
  if (secondsRemaining <= 9) {
    return const Color(0xFFDC2626);
  }
  if (secondsRemaining <= 15) {
    return const Color(0xFFF59E0B);
  }
  return const Color(0xFF16A34A);
}

enum _TotpRowAction { edit, delete }

class _TotpActionTile extends StatelessWidget {
  const _TotpActionTile({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? const Color(0xFFB42318) : _homeText;
    return Semantics(
      button: true,
      label: label,
      hint: description,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _homeMuted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _kGitHubIssuesUrl = 'https://github.com/lumenpass/lumenpass/issues';

enum _VaultMenuAction {
  switchVault,
  addItem,
  generatePassword,
  scanQrCode,
  settings,
  lockVault,
  reportIssue,
}

Future<void> _openReportIssueUrl(BuildContext context) async {
  final uri = Uri.parse(_kGitHubIssuesUrl);
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      AppSnackBar.error(context, 'Unable to open $_kGitHubIssuesUrl');
    }
  } catch (_) {
    if (context.mounted) {
      AppSnackBar.error(context, 'Unable to open $_kGitHubIssuesUrl');
    }
  }
}

void _handleVaultMenuAction(
  BuildContext context,
  WidgetRef ref,
  _VaultMenuAction action,
) {
  switch (action) {
    case _VaultMenuAction.switchVault:
      _showQuickSwitchVaultSheet(context, ref);
      break;
    case _VaultMenuAction.addItem:
      showAddNewItemOverlay(context);
      break;
    case _VaultMenuAction.generatePassword:
      showPasswordGeneratorModal(context);
      break;
    case _VaultMenuAction.scanQrCode:
      showAddTotpOverlay(context, autoOpenScanner: true);
      break;
    case _VaultMenuAction.settings:
      showVaultSettingsModal(context);
      break;
    case _VaultMenuAction.lockVault:
      _confirmLockVault(context, ref);
      break;
    case _VaultMenuAction.reportIssue:
      unawaited(_openReportIssueUrl(context));
      break;
  }
}

PopupMenuItem<_VaultMenuAction> _vaultMenuItem(
  _VaultMenuAction value,
  Widget icon,
  String label, {
  bool enabled = true,
}) {
  return PopupMenuItem<_VaultMenuAction>(
    value: value,
    enabled: enabled,
    height: 40,
    child: Row(
      children: [
        Opacity(opacity: enabled ? 1.0 : 0.45, child: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: enabled ? _homeText : _homeMuted,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(homeVaultTitleProvider);
    final storageType = ref.watch(homeVaultStorageTypeProvider);
    final counts = ref.watch(homeQuickAccessCountsProvider);
    final vaultIconAsset = _vaultStorageIconAsset(storageType);
    final storageLabel = _vaultStorageLabel(storageType);
    final itemCountLabel =
        '${counts.all} ${counts.all == 1 ? 'item' : 'items'}';

    final topInset = MediaQuery.paddingOf(context).top;

    return LumenBrandHeaderContainer(
      padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 14),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: lumenBrandInk.withValues(alpha: 0.12)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(
                'assets/images/lumenpass-dark.png',
                width: 42,
                height: 42,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LumenPassWordmark(
                  fontSize: 19,
                  lumenColor: lumenBrandInk,
                  passColor: lumenBrandPassAccent,
                  suffix: ' · $title',
                  suffixColor: lumenBrandInk.withValues(alpha: 0.85),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Image.asset(
                      vaultIconAsset,
                      width: 14,
                      height: 14,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '$storageLabel · $itemCountLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: lumenBrandMuted,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<_VaultMenuAction>(
            tooltip: 'Menu',
            offset: const Offset(0, 46),
            color: Colors.white,
            elevation: 12,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: EdgeInsets.zero,
            onSelected: (action) =>
                _handleVaultMenuAction(context, ref, action),
            itemBuilder: (context) => [
              _vaultMenuItem(
                _VaultMenuAction.switchVault,
                const MenuSwitchVaultSvgIcon(size: 20),
                'Switch Vault',
              ),
              _vaultMenuItem(
                _VaultMenuAction.addItem,
                const MenuAddItemSvgIcon(size: 20),
                'Add Item',
              ),
              _vaultMenuItem(
                _VaultMenuAction.generatePassword,
                const MenuGeneratePasswordSvgIcon(size: 20),
                'Generate Password',
              ),
              _vaultMenuItem(
                _VaultMenuAction.scanQrCode,
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 20,
                  color: lumenBrandInk,
                ),
                'Scan QR Code',
              ),
              const PopupMenuDivider(height: 10),
              _vaultMenuItem(
                _VaultMenuAction.settings,
                const MenuSettingsSvgIcon(size: 20),
                'Settings',
              ),
              _vaultMenuItem(
                _VaultMenuAction.lockVault,
                const MenuLockVaultSvgIcon(size: 20),
                'Lock Vault',
              ),
              const PopupMenuDivider(height: 10),
              _vaultMenuItem(
                _VaultMenuAction.reportIssue,
                SvgPicture.asset(
                  'assets/icons/github.svg',
                  width: 20,
                  height: 20,
                  excludeFromSemantics: true,
                ),
                'Report Issue',
              ),
            ],
            child: Semantics(
              button: true,
              label: 'Menu',
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFF7F7F7),
                      Color(0xFFE8E8E8),
                    ],
                    stops: [0.0, 0.58, 1.0],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD2D2D2),
                    width: 0.9,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0xDDFFFFFF),
                      blurRadius: 2,
                      offset: Offset(0, -1),
                    ),
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Center(
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      lumenBrandInk,
                      BlendMode.srcIn,
                    ),
                    child: MenuGridIcon(size: 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSwitchVaultSheet extends ConsumerWidget {
  const _QuickSwitchVaultSheet({required this.onVaultSelected});

  final ValueChanged<DatabaseRecord> onVaultSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(databaseRegistryProvider);
    final activeRecord = ref.watch(homeVaultRecordProvider);
    final activePath =
        ref.watch(
          activeDatabaseProvider.select((database) => database?.path),
        ) ??
        activeRecord?.databasePath;
    final sortedVaults = _sortedQuickSwitchVaults(
      registry,
      activeRecord: activeRecord,
      activePath: activePath,
    );
    final hasAnotherVault = sortedVaults.any(
      (record) => !_isActiveQuickSwitchVault(
        record,
        activeRecord: activeRecord,
        activePath: activePath,
      ),
    );

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LumenCardHeader(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: const Row(
              children: [
                Icon(Icons.swap_horiz_rounded, size: 18, color: lumenBrandInk),
                SizedBox(width: 9),
                Text(
                  'Switch Vault',
                  style: TextStyle(
                    color: lumenBrandInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  hasAnotherVault
                      ? 'Pick another vault to unlock.'
                      : 'No other vaults are available yet.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF243047),
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                if (sortedVaults.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Add another vault from the vault picker to use quick switch.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _homeMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.42,
                    ),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemBuilder: (context, index) {
                        final record = sortedVaults[index];
                        final isActive = _isActiveQuickSwitchVault(
                          record,
                          activeRecord: activeRecord,
                          activePath: activePath,
                        );
                        return _QuickSwitchVaultTile(
                          record: record,
                          isActive: isActive,
                          onTap: isActive
                              ? null
                              : () => onVaultSelected(record),
                        );
                      },
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemCount: sortedVaults.length,
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    LumenGlassButton.secondary(
                      label: 'Close',
                      compact: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSwitchVaultTile extends StatelessWidget {
  const _QuickSwitchVaultTile({
    required this.record,
    required this.isActive,
    this.onTap,
  });

  final DatabaseRecord record;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final background = isActive ? const Color(0xFFE9F3FF) : Colors.white;
    final borderColor = isActive
        ? const Color(0xFF6EA8FF)
        : const Color(0xFFE2EAF0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F6F8),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  _vaultStorageIconAsset(record.storageType),
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _quickSwitchVaultName(record),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF122630),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _quickSwitchVaultLocationLabel(record),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF627685),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F7FEA),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Current',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1F26),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Switch',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LastUsedSection extends ConsumerWidget {
  const _LastUsedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(homeRecentEntriesProvider);
    final query = ref.watch(vaultSearchQueryProvider).trim();
    final emptyMessage = query.isNotEmpty
        ? 'No matching items'
        : 'No items in this vault';

    return _HomeEntryCard(
      title: 'Recent Used',
      icon: Icons.history_rounded,
      entries: recent,
      emptyMessage: emptyMessage,
      ref: ref,
    );
  }
}

class _AutoFillWarningBanner extends ConsumerStatefulWidget {
  const _AutoFillWarningBanner({
    required this.dismissed,
    required this.onDismiss,
  });

  final bool dismissed;
  final VoidCallback onDismiss;

  @override
  ConsumerState<_AutoFillWarningBanner> createState() =>
      _AutoFillWarningBannerState();
}

class _AutoFillWarningBannerState extends ConsumerState<_AutoFillWarningBanner>
    with WidgetsBindingObserver {
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(autoFillServiceStatusProvider);
    }
  }

  Future<void> _openAutoFillSettings() async {
    if (_isOpening) return;
    setState(() => _isOpening = true);
    try {
      final opened = await ref.read(autoFillBridgeProvider).openSystemSettings();
      if (!opened && mounted) {
        AppSnackBar.error(
          context,
          'Unable to open system AutoFill settings.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dismissed) return const SizedBox.shrink();

    final statusAsync = ref.watch(autoFillServiceStatusProvider);
    final isDisabled = statusAsync.maybeWhen(
      data: (status) => status == AutoFillServiceStatus.disabled,
      orElse: () => false,
    );
    if (!isDisabled) return const SizedBox.shrink();

    final radius = BorderRadius.circular(_homeCardRadius);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF2F0),
          borderRadius: radius,
          border: Border.all(color: const Color(0xFFF3B3AA)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x0D991B1B),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 10, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.error_rounded,
                      size: 18,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "AutoFill isn't active yet",
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: const Color(0xFF451212),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                height: 1.25,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Turn on AutoFill so LumenPass can sign you in across apps and browsers with one tap.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: const Color(0xFF6B3A3A),
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                                height: 1.35,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      splashRadius: 16,
                      tooltip: 'Dismiss',
                      onPressed: widget.onDismiss,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: Color(0xFF7F3A3A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: Material(
                  color: const Color(0xFFFFFAF9),
                  borderRadius: BorderRadius.circular(9),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _isOpening ? null : _openAutoFillSettings,
                    borderRadius: BorderRadius.circular(9),
                    splashColor: const Color(0x1AB91C1C),
                    highlightColor: const Color(0x0DB91C1C),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0xFFE7B8B1)),
                      ),
                      alignment: Alignment.center,
                      child: _isOpening
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFB91C1C),
                              ),
                            )
                          : const Text(
                              'Turn On AutoFill',
                              style: TextStyle(
                                color: Color(0xFF451212),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSummaryBar extends ConsumerWidget {
  const _ProfileSummaryBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final greeting = _profileSummaryGreeting(now);

    final radius = BorderRadius.circular(_homeCardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _homeSurface,
        borderRadius: radius,
        border: Border.all(color: _homeBorder),
        boxShadow: _homeCardShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            ref.read(mobileHomeTabProvider.notifier).state =
                MobileHomeTab.profile;
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                GreetingTimeIcon(now: now, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: _homeText,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "Manage vault security and app settings",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _homeMuted,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _homeMuted,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _profileSummaryGreeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return "Good morning";
  if (hour < 18) return "Good afternoon";
  return "Good evening";
}

class _RecentCreatedSection extends ConsumerWidget {
  const _RecentCreatedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(homeRecentCreatedEntriesProvider);
    final query = ref.watch(vaultSearchQueryProvider).trim();
    final emptyMessage = query.isNotEmpty
        ? 'No matching items'
        : 'No recently created items yet';
    final now = DateTime.now();

    return _HomeEntryCard(
      title: 'Recent Created',
      icon: Icons.add_circle_outline_rounded,
      entries: recent,
      emptyMessage: emptyMessage,
      ref: ref,
      dateLabelForEntry: (entry) => formatVaultEntryListDateLabel(
        now: now,
        updatedAt: null,
        createdAt: entry.createdAt,
      ),
    );
  }
}

class _HomeEntryCard extends StatelessWidget {
  const _HomeEntryCard({
    required this.title,
    required this.icon,
    required this.entries,
    required this.emptyMessage,
    required this.ref,
    this.dateLabelForEntry,
  });

  final String title;
  final IconData icon;
  final List<KdbxEntry> entries;
  final String emptyMessage;
  final WidgetRef ref;
  final String Function(KdbxEntry entry)? dateLabelForEntry;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_homeCardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _homeSurface,
        borderRadius: radius,
        border: Border.all(color: _homeBorder),
        boxShadow: _homeCardShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LumenCardHeader(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              pattern: title == 'Recent Created'
                  ? LumenCardHeaderPattern.mesh
                  : LumenCardHeaderPattern.prism,
              child: Row(
                children: [
                  Icon(icon, size: 15, color: lumenBrandInk),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: lumenBrandInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Center(
                  child: Text(
                    emptyMessage,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _homeMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < entries.length; i++)
                    VaultEntryListTile(
                      entry: entries[i],
                      selected: false,
                      showBottomBorder: i < entries.length - 1,
                      titleFontSize: 14,
                      dateLabelOverride: dateLabelForEntry?.call(entries[i]),
                      onTap: () async {
                        final categories = ref.read(
                          vaultSidebarCategoriesProvider,
                        );
                        String? categoryName;
                        for (final c in categories) {
                          if (c.uuid == entries[i].groupUuid) {
                            categoryName = c.name;
                            break;
                          }
                        }
                        ref
                            .read(vaultItemsSelectedEntryUuidProvider.notifier)
                            .state = entries[i]
                            .uuid;
                        await showItemDetailsModal(
                          context,
                          entry: entries[i],
                          categoryName: categoryName,
                        );
                      },
                      onLongPress: () =>
                          _showHomeContextMenu(context, ref, entries[i]),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

void _showHomeContextMenu(
  BuildContext context,
  WidgetRef ref,
  KdbxEntry entry,
) {
  ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = entry.uuid;
  showVaultEntryContextMenuDialog(
    context,
    entry: entry,
    onItemSaved: (uuid) {
      ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = uuid;
    },
  );
}

class _QuickAccessSection extends ConsumerWidget {
  const _QuickAccessSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(homeQuickAccessCountsProvider);
    Widget circledIcon(Widget icon) => Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: icon,
    );

    final cards = [
      _QuickCardData(
        title: 'All items',
        count: _formatStatisticCount(counts.all),
        iconWidget: circledIcon(const AllItemsSvgIcon(size: 20)),
        startColor: const Color(0xFF53B76C),
        endColor: const Color(0xFF2D8E55),
        accentColor: const Color(0xFFB6F2C6),
        iconBackground: const Color(0xFFDDF7E4),
        onTap: () => openVaultAllItemsScreen(context),
      ),
      _QuickCardData(
        title: 'Credit Cards',
        count: _formatStatisticCount(counts.creditCards),
        iconWidget: const CreditCardSvgIcon(size: 34),
        startColor: const Color(0xFF4C78FF),
        endColor: const Color(0xFF2E57D7),
        accentColor: const Color(0xFFBCD2FF),
        iconBackground: const Color(0xFFDCE8FF),
        onTap: () => openVaultAllItemsScreen(
          context,
          title: 'Credit Cards',
          itemTypeId: 'credit-card',
        ),
      ),
      _QuickCardData(
        title: 'TOTP',
        count: _formatStatisticCount(counts.totp),
        iconWidget: circledIcon(const TotpSvgIcon(size: 21)),
        startColor: const Color(0xFFFF9A3D),
        endColor: const Color(0xFFE06724),
        accentColor: const Color(0xFFFFD3A8),
        iconBackground: const Color(0xFFFFE8CF),
        onTap: () {
          ref.read(mobileHomeTabProvider.notifier).state = MobileHomeTab.totp;
        },
      ),
      _QuickCardData(
        title: 'Secure Notes',
        count: _formatStatisticCount(counts.secureNotes),
        iconWidget: const SecureNoteSvgIcon(size: 34),
        startColor: const Color(0xFF8F62E8),
        endColor: const Color(0xFF6B43C6),
        accentColor: const Color(0xFFD7C2FF),
        iconBackground: const Color(0xFFEEE5FF),
        onTap: () => openVaultAllItemsScreen(
          context,
          title: 'Secure Notes',
          itemTypeId: 'secure-note',
        ),
      ),
    ];

    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _QuickAccessCard(card: cards[index]);
        },
      ),
    );
  }
}

String _formatStatisticCount(int value) {
  final formatted = NumberFormat.decimalPattern('en').format(value);
  return formatted.replaceAll(',', '.');
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({required this.card});

  final _QuickCardData card;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_homeCardRadius);

    return SizedBox(
      width: 214,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: card.endColor.withValues(alpha: 0.20),
              blurRadius: 14,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [card.startColor, card.endColor],
              ),
            ),
            child: InkWell(
              onTap: card.onTap,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _QuickAccessBackdropPainter(
                        accentColor: card.accentColor,
                        iconBackground: card.iconBackground,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            card.iconWidget,
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                card.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          card.count,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 30,
                                height: 1,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'items',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAccessBackdropPainter extends CustomPainter {
  const _QuickAccessBackdropPainter({
    required this.accentColor,
    required this.iconBackground,
  });

  final Color accentColor;
  final Color iconBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final softPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final glowPaint = Paint()
      ..color = iconBackground.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(size.width - 26, 30), 42, softPaint);
    canvas.drawCircle(Offset(size.width - 58, size.height - 18), 52, glowPaint);
    canvas.drawCircle(Offset(size.width - 36, size.height - 28), 28, ringPaint);

    final chipRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 90, 20, 36, 14),
      const Radius.circular(10),
    );
    canvas.drawRRect(chipRect, softPaint);

    final orbRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 108, size.height - 52, 58, 22),
      const Radius.circular(18),
    );
    canvas.drawRRect(orbRect, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _QuickAccessBackdropPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.iconBackground != iconBackground;
  }
}

class _TagsSection extends ConsumerWidget {
  const _TagsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(homePopularTagsProvider);
    final radius = BorderRadius.circular(_homeCardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _homeSurface,
        borderRadius: radius,
        border: Border.all(color: _homeBorder),
        boxShadow: _homeCardShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LumenCardHeader(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              pattern: LumenCardHeaderPattern.rings,
              child: Row(
                children: [
                  Icon(Icons.sell_outlined, size: 15, color: lumenBrandInk),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tags',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: lumenBrandInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: tags.isEmpty
                  ? Center(
                      child: Text(
                        'No tags yet',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _homeMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: tags
                          .map(
                            (tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _homeBackground,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: _homeBorder),
                              ),
                              child: Text(
                                tag,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: _homeInk,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavBar extends ConsumerWidget {
  const _BottomNavBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(mobileHomeTabProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    void select(MobileHomeTab next) {
      ref.read(mobileHomeTabProvider.notifier).state = next;
      if (next == MobileHomeTab.items) {
        final list = ref.read(vaultItemsSortedEntriesProvider);
        final sel = ref.read(vaultItemsSelectedEntryUuidProvider);
        if (sel == null && list.isNotEmpty) {
          ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state =
              list.first.uuid;
        }
      }
    }

    const items = <(MobileHomeTab, String, String, String)>[
      (
        MobileHomeTab.home,
        'assets/icons/nav_home.svg',
        'assets/icons/nav_home_active.svg',
        'Home',
      ),
      (
        MobileHomeTab.items,
        'assets/icons/nav_items.svg',
        'assets/icons/nav_items_active.svg',
        'Items',
      ),
      (
        MobileHomeTab.totp,
        'assets/icons/nav_totp.svg',
        'assets/icons/nav_totp_active.svg',
        'TOTP',
      ),
      (
        MobileHomeTab.profile,
        'assets/icons/nav_profile.svg',
        'assets/icons/nav_profile_active.svg',
        'Profile',
      ),
    ];

    const tabInset = 4.0;
    const tabHeight = _bottomControlSize - 2 * tabInset;
    const tabRadius = BorderRadius.all(Radius.circular(tabHeight / 2));

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset > 0 ? 16 : 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (tab == MobileHomeTab.totp) ...[
            Tooltip(
              message: 'Add TOTP',
              excludeFromSemantics: true,
              child: _BlackFloatingCircleButton(
                icon: Icons.add_rounded,
                semanticLabel: 'Add TOTP',
                onTap: () => showAddTotpOverlay(context),
              ),
            ),
            const SizedBox(height: _floatingActionGap),
          ],
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: _bottomControlTapSize,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: Container(
                          width: double.infinity,
                          height: _bottomControlSize,
                          decoration: BoxDecoration(
                            gradient: lumenBrandSurfaceGradient,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(_bottomControlSize / 2),
                            ),
                            border: Border.all(
                              color: const Color(0xFFD6D6D6),
                              width: 0.9,
                            ),
                            boxShadow: lumenBrandFooterShadows,
                          ),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(_bottomControlSize / 2),
                            ),
                            child: const CustomPaint(
                              painter: LumenBrandPillVectorPainter(),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: tabInset,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in items)
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: tab == item.$1,
                                  label: item.$4,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => select(item.$1),
                                      borderRadius: tabRadius,
                                      splashColor: lumenBrandInk.withValues(
                                        alpha: 0.10,
                                      ),
                                      highlightColor: lumenBrandInk.withValues(
                                        alpha: 0.05,
                                      ),
                                      child: Center(
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          width: double.infinity,
                                          height: tabHeight,
                                          decoration: BoxDecoration(
                                            color: tab == item.$1
                                                ? lumenBrandInk.withValues(
                                                    alpha: 0.09,
                                                  )
                                                : Colors.transparent,
                                            borderRadius: tabRadius,
                                          ),
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Opacity(
                                                opacity:
                                                    tab == item.$1 ? 1.0 : 0.72,
                                                child: SvgPicture.asset(
                                                  tab == item.$1
                                                      ? item.$3
                                                      : item.$2,
                                                  width: tab == item.$1
                                                      ? _bottomControlIconSize +
                                                            2
                                                      : _bottomControlIconSize,
                                                  height: tab == item.$1
                                                      ? _bottomControlIconSize +
                                                            2
                                                      : _bottomControlIconSize,
                                                ),
                                              ),
                                              const SizedBox(height: 2.5),
                                              Text(
                                                item.$4,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  height: 1.05,
                                                  letterSpacing: 0.1,
                                                  fontWeight: tab == item.$1
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: tab == item.$1
                                                      ? lumenBrandInk
                                                      : lumenBrandMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: _floatingActionGap),
              _BlackFloatingCircleButton(
                icon: Icons.search_rounded,
                semanticLabel: 'Search',
                onTap: () => openVaultSearchScreen(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlackFloatingCircleButton extends StatelessWidget {
  const _BlackFloatingCircleButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.iconSize = _bottomControlIconSize,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: _bottomControlTapSize,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Container(
                width: _bottomControlSize,
                height: _bottomControlSize,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFFCFCFC),
                      Color(0xFFF1F1F1),
                    ],
                    stops: [0.0, 0.52, 1.0],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.13),
                    width: 0.8,
                  ),
                  boxShadow: _bottomControlShadow,
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.80),
                              Colors.white.withValues(alpha: 0.25),
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.48, 0.50, 1.0],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: const Alignment(-0.85, -1.0),
                            end: const Alignment(0.85, 1.0),
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.55),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                            stops: const [0.22, 0.44, 0.66],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                splashColor: Colors.black.withValues(alpha: 0.08),
                highlightColor: Colors.black.withValues(alpha: 0.04),
                onTap: onTap,
                child: Center(
                  child: Icon(icon, color: lumenBrandInk, size: iconSize),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCardData {
  const _QuickCardData({
    required this.title,
    required this.count,
    required this.iconWidget,
    required this.startColor,
    required this.endColor,
    required this.accentColor,
    required this.iconBackground,
    this.onTap,
  });

  final String title;
  final String count;
  final Widget iconWidget;
  final Color startColor;
  final Color endColor;
  final Color accentColor;
  final Color iconBackground;
  final VoidCallback? onTap;
}
