import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:lumenpass_core/lumenpass_core.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/app_runtime_info.dart';
import '../../../core/services/cloud_database_service.dart';

import '../../../core/ui/app_snack_bar.dart';
import '../../../core/ui/app_svg_icons.dart';
import '../../../core/ui/floating_glass_search_bar.dart';
import '../../../core/ui/lumen_brand_chrome.dart';
import '../../../core/ui/lumenpass_wordmark.dart';
import '../../../core/ui/platform_svg_icons.dart';
import '../../../core/ui/lumenpass_wordmark.dart';
import '../../../l10n/app_localizations.dart';

// TODO: Re-enable when cloud services modal is stable.
// import '../../cloud/presentation/cloud_services_screen.dart' show showCloudServicesModal;
import '../../onboarding/application/spotlight_walkthrough_provider.dart';
import '../../onboarding/presentation/spotlight_walkthrough.dart';
import '../application/database_connection_health.dart';
import '../application/database_registry.dart';
import '../application/vault_deletion.dart';
import 'add_vault_sheet.dart';
import 'delete_vault_dialog.dart';
import 'duplicate_database_modal.dart';
import 'unlock_vault_screen.dart';

const _pickerBackground = Color(0xFFF4F9FA);
const _pickerInk = Color(0xFF0A3B48);

const _pickerMuted = Color(0xFF6B858D);
const _pickerCardBorder = Color(0xFFE3EAF0);
const _defaultBadgeBg = Color(0xFFEEF3FF);
const _defaultBadgeFg = Color(0xFF4B6CFF);
const _pickerCardRadius = 12.0;
const _pickerCardHeaderBg = _pickerInk;
const _pickerCardShadows = <BoxShadow>[
  BoxShadow(color: Color(0x100A3B48), blurRadius: 14, offset: Offset(0, 4)),
  BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
];
const _githubRepoUrl = 'https://github.com/lumenpass/lumenpass';
const _termsUrl = 'https://lumenpass.app/terms';
const _privacyUrl = 'https://lumenpass.app/policy';
const _websiteUrl = 'https://www.lumenpass.app';

enum _VaultStorageFilter { all, local, cloud }

// ── Screen ────────────────────────────────────────────────────────────────────

class VaultPickerScreen extends ConsumerStatefulWidget {
  const VaultPickerScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  ConsumerState<VaultPickerScreen> createState() => _VaultPickerScreenState();
}

class _VaultPickerScreenState extends ConsumerState<VaultPickerScreen> {
  static const _manualWalkthroughStartIndex = 0;
  static const _manualWalkthroughTapTarget = 5;
  static const _manualWalkthroughHintThreshold = 3;
  static const _manualWalkthroughTapWindow = Duration(milliseconds: 2500);

  final _searchController = TextEditingController();
  final _headerKey = GlobalKey();
  final _searchKey = GlobalKey();
  final _vaultListKey = GlobalKey();
  final _fabKey = GlobalKey();
  String _query = '';
  _VaultStorageFilter _storageFilter = _VaultStorageFilter.all;
  AppRuntimeInfo? _runtimeInfo;
  bool _manualWalkthroughActive = false;
  int? _manualWalkthroughIndex;
  int _logoTapCount = 0;
  DateTime? _lastLogoTapAt;
  final Map<String, DatabaseConnectionHealth> _databaseHealth =
      <String, DatabaseConnectionHealth>{};
  String? _databaseHealthSignature;
  int _databaseHealthGeneration = 0;
  bool _isRefreshingDatabaseHealth = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_syncSearchQuery);
    unawaited(_loadRuntimeInfo());
  }

  Future<void> _loadRuntimeInfo() async {
    final info = await AppRuntimeInfoService.load();
    if (!mounted || info == null) return;
    setState(() => _runtimeInfo = info);
  }

  @override
  void dispose() {
    _searchController.removeListener(_syncSearchQuery);
    _searchController.dispose();
    super.dispose();
  }

  void _syncSearchQuery() {
    _setSearchQuery(_searchController.text);
  }

  void _setSearchQuery(String value) {
    if (_query == value) return;
    setState(() => _query = value);
  }

  List<SpotlightWalkthroughStep> _walkthroughSteps(bool hasVaults) {
    return [
      SpotlightWalkthroughStep(
        key: _headerKey,
        title: 'Your vaults',
        message: 'Manage encrypted vaults stored locally or in the cloud.',
        borderRadius: 24,
      ),
      SpotlightWalkthroughStep(
        key: _searchKey,
        title: 'Search vaults',
        message:
            'Type a vault name, provider, or file name to find it quickly.',
        borderRadius: 999,
      ),
      if (hasVaults)
        SpotlightWalkthroughStep(
          key: _vaultListKey,
          title: 'Manage vaults',
          message:
              'Open a vault or use the menu to duplicate, export, or remove it.',
          borderRadius: 16,
        ),
      SpotlightWalkthroughStep(
        key: _fabKey,
        title: 'Quick add',
        message: 'Tap plus anytime to add another vault from this screen.',
        borderRadius: 999,
      ),
    ];
  }

  void _handleLogoTap() {
    if (_manualWalkthroughActive) return;

    final now = DateTime.now();
    if (_lastLogoTapAt == null ||
        now.difference(_lastLogoTapAt!) > _manualWalkthroughTapWindow) {
      _logoTapCount = 0;
    }
    _lastLogoTapAt = now;
    _logoTapCount += 1;

    final remaining = _manualWalkthroughTapTarget - _logoTapCount;
    if (remaining <= 0) {
      _logoTapCount = 0;
      _lastLogoTapAt = null;
      AppSnackBar.dismissCurrent();
      setState(() {
        _manualWalkthroughActive = true;
        _manualWalkthroughIndex = _manualWalkthroughStartIndex;
      });
      return;
    }

    if (_logoTapCount >= _manualWalkthroughHintThreshold) {
      AppSnackBar.show(
        context,
        'Tap $remaining ${remaining == 1 ? 'time' : 'times'} left to manually launch the walkthrough',
        duration: const Duration(milliseconds: 1800),
        delay: Duration.zero,
      );
    }
  }

  Future<void> _finishWalkthrough({required bool persistCompletion}) async {
    if (persistCompletion) {
      await ref.read(spotlightWalkthroughProvider.notifier).complete();
    }
    if (!mounted || !_manualWalkthroughActive) return;
    setState(() {
      _manualWalkthroughActive = false;
      _manualWalkthroughIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final topInset = MediaQuery.of(context).padding.top;

    final allRecords = ref.watch(databaseRegistryProvider);
    final sorted = _sortedVaults(allRecords);
    _scheduleDatabaseHealthChecks(sorted);
    final localCount = sorted.where((r) => r.storageType == 'local').length;
    final cloudCount = sorted.length - localCount;
    final issueCount = sorted.where((r) {
      final health = _databaseHealth[r.id];
      return health != null && health.hasError;
    }).length;
    final effectiveFilter = (localCount > 0 && cloudCount > 0)
        ? _storageFilter
        : _VaultStorageFilter.all;
    final q = _query.trim().toLowerCase();
    final filtered = sorted.where((r) {
      if (effectiveFilter == _VaultStorageFilter.local &&
          r.storageType != 'local') {
        return false;
      }
      if (effectiveFilter == _VaultStorageFilter.cloud &&
          r.storageType == 'local') {
        return false;
      }
      if (q.isEmpty) return true;
      return _recordMatchesSearch(r, q);
    }).toList();
    final walkthrough = ref.watch(spotlightWalkthroughProvider);
    final steps = _walkthroughSteps(filtered.isNotEmpty);
    final showAutomaticWalkthrough =
        walkthrough.loaded && !walkthrough.completed && steps.isNotEmpty;
    final showWalkthrough =
        steps.isNotEmpty &&
        (_manualWalkthroughActive || showAutomaticWalkthrough);
    final activeWalkthroughIndex = showWalkthrough
        ? (_manualWalkthroughActive
              ? (_manualWalkthroughIndex ?? _manualWalkthroughStartIndex)
              : walkthrough.lastStep.clamp(0, steps.length - 1))
        : null;
    final initialWalkthroughIndex =
        activeWalkthroughIndex ?? _manualWalkthroughStartIndex;
    final revealFloatingToolbarActions =
        activeWalkthroughIndex == 1 ||
        activeWalkthroughIndex == steps.length - 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lumenBrandSystemOverlayStyle,
      child: Scaffold(
        backgroundColor: _pickerBackground,
        body: Stack(
          children: [
            Column(
              children: [
                _buildHeader(
                  context,
                  topInset,
                  totalCount: sorted.length,
                  localCount: localCount,
                  cloudCount: cloudCount,
                  issueCount: issueCount,
                ),
                Expanded(
                  child: Stack(
                    children: [
                      ListView(
                        padding: const EdgeInsets.only(top: 12, bottom: 88),
                        children: [
                          if (localCount > 0 && cloudCount > 0)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                              child: _VaultFilterRow(
                                selected: effectiveFilter,
                                totalCount: sorted.length,
                                localCount: localCount,
                                cloudCount: cloudCount,
                                onSelected: (filter) =>
                                    setState(() => _storageFilter = filter),
                              ),
                            ),
                          if (filtered.isEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                              child: _PickerSectionCard(
                                icon: Icons.lock_outline_rounded,
                                title: 'Your Vaults',
                                isSecondary: true,
                                child: _buildEmptyStateContent(
                                  context,
                                  allRecords.isEmpty,
                                  l,
                                ),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                              child: KeyedSubtree(
                                key: _vaultListKey,
                                child: _PickerSectionCard(
                                  icon: Icons.lock_outline_rounded,
                                  title: 'Your Vaults',
                                  isSecondary: true,
                                  trailing: _DatabaseHealthRefreshButton(
                                    isRefreshing: _isRefreshingDatabaseHealth,
                                    onRefresh: _refreshAllDatabaseHealth,
                                    iconColor: _pickerInk,
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: Column(
                                      children: [
                                        ...filtered.asMap().entries.map((
                                          entry,
                                        ) {
                                          final index = entry.key;
                                          final record = entry.value;
                                          final isLast =
                                              index == filtered.length - 1;

                                          final health =
                                              _databaseHealth[record.id];
                                          final interactionBlocked =
                                              _isDatabaseInteractionBlocked(
                                                record,
                                                health: health,
                                              );
                                          return _VaultTile(
                                            record: record,
                                            health: health,
                                            interactionBlocked:
                                                interactionBlocked,
                                            grouped: true,
                                            showDivider: !isLast,
                                            onTap: interactionBlocked
                                                ? null
                                                : () => _openVault(record),
                                            onRemove: () =>
                                                _removeVault(record),
                                            onDelete: () =>
                                                _permanentlyDeleteVault(record),
                                            onSetDefault: () => ref
                                                .read(
                                                  databaseRegistryProvider
                                                      .notifier,
                                                )
                                                .setDefaultStartup(record.id),
                                            onDuplicate: () =>
                                                _duplicateVault(record),
                                            onSaveAs: () =>
                                                _saveDatabaseAs(record),
                                            onShowHealthDetails:
                                                health != null &&
                                                    health.hasError
                                                ? () =>
                                                      _showDatabaseHealthDetails(
                                                        record,
                                                      )
                                                : null,
                                          );
                                        }),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(10, 14, 10, 0),
                            child: _VaultAboutCard(),
                          ),
                        ],
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: FloatingGlassSearchToolbar(
                          searchKey: _searchKey,
                          addKey: _fabKey,
                          hintText: l.vaultPickerSearchHint,
                          controller: _searchController,
                          onChanged: _setSearchQuery,
                          onAdd: _showAddVaultSheet,
                          addSemanticLabel: 'Add vault',
                          forceActionButtonsVisible:
                              revealFloatingToolbarActions,
                          showTrayToggle: false,
                        ),
                      ),
                    ],
                  ),
                ),
                _VaultBottomFooterBar(
                  runtimeInfo: _runtimeInfo,
                  onOpenUrl: _openExternalUrl,
                ),
              ],
            ),
            if (showWalkthrough)
              Positioned.fill(
                child: SpotlightWalkthroughOverlay(
                  steps: steps,
                  initialIndex: initialWalkthroughIndex,
                  onStepChanged: (index) {
                    if (_manualWalkthroughActive) {
                      setState(() => _manualWalkthroughIndex = index);
                      return;
                    }
                    ref
                        .read(spotlightWalkthroughProvider.notifier)
                        .setStep(index);
                  },
                  onFinish: () => _finishWalkthrough(
                    persistCompletion: showAutomaticWalkthrough,
                  ),
                  onSkip: () => _finishWalkthrough(
                    persistCompletion: showAutomaticWalkthrough,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    double topInset, {
    required int totalCount,
    required int localCount,
    required int cloudCount,
    required int issueCount,
  }) {
    return LumenBrandHeaderContainer(
      key: _headerKey,
      padding: EdgeInsets.fromLTRB(20, topInset + 14, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleLogoTap,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: lumenBrandInk.withValues(alpha: 0.12),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset(
                      'assets/images/lumenpass-dark.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LumenPassWordmark(
                      fontSize: 21,
                      lumenColor: lumenBrandInk,
                      passColor: lumenBrandPassAccent,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Your Private, Opensource KeePass Password Manager',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: lumenBrandMuted,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              LumenBrandHeaderCircleButton(
                tooltip: 'Create Vault',
                icon: Icons.add_rounded,
                iconSize: 21,
                onTap: _showAddVaultSheet,
              ),
              const SizedBox(width: 8),
              LumenBrandHeaderCircleButton(
                tooltip: 'Open Vault',
                icon: Icons.folder_open_rounded,
                iconSize: 18,
                onTap: _showOpenVaultSheet,
              ),
            ],
          // Brand lockup matching the desktop vault-panel header: the real
          // app icon plus the two-tone wordmark.
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/lumenpass-dark.png',
              width: 30,
              height: 30,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LumenPassWordmark(
              fontSize: 20,
              lumenColor: lumenPassInk,
              passColor: lumenPassBlue,
              suffix: ' vaults',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: lumenBrandBorder),
            ),
            child: _VaultStatsStrip(
              totalCount: totalCount,
              localCount: localCount,
              cloudCount: cloudCount,
              issueCount: issueCount,
              isRefreshing: _isRefreshingDatabaseHealth,
              onRefreshHealth: totalCount == 0
                  ? null
                  : _refreshAllDatabaseHealth,
              onDarkSurface: false,
            ),
          ),
        ],
      ),
    );
  }

  void _showOpenVaultSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddVaultSheet(onAdded: _openVault, openOnly: true),
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      AppSnackBar.error(context, 'Could not open $url');
    }
  }

  Widget _buildEmptyStateContent(
    BuildContext context,
    bool noVaults,
    AppL10n l,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 16, 14),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _pickerBackground,
              shape: BoxShape.circle,
              border: Border.all(color: _pickerCardBorder),
            ),
            child: Icon(
              noVaults ? Icons.lock_open_outlined : Icons.search_off_rounded,
              size: 24,
              color: _pickerMuted,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            noVaults ? l.vaultPickerEmptyTitle : l.vaultPickerNoResults(_query),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: _pickerInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          if (noVaults) ...[
            Text(
              l.vaultPickerEmptyHint,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: _pickerMuted),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _PickerGradientButton(
                  onPressed: _showOpenVaultSheet,
                  icon: Icons.folder_open_rounded,
                  label: 'Open .kdbx',
                  isPrimary: false,
                ),
                const SizedBox(width: 8),
                _PickerGradientButton(
                  onPressed: _showAddVaultSheet,
                  icon: Icons.add_rounded,
                  label: 'Create Vault',
                  isPrimary: true,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openVault(DatabaseRecord record) {
    unawaited(_openVaultAfterHealthCheck(record));
  }

  Future<void> _openVaultAfterHealthCheck(DatabaseRecord record) async {
    if (!await _ensureDatabaseHealthAllowsUnlock(record)) return;
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UnlockVaultScreen(record: record),
      ),
    );
  }

  Future<void> _permanentlyDeleteVault(DatabaseRecord record) async {
    final deletion = ref.read(createVaultDeletionProvider)(record);
    final deleted = await showDeleteVaultDialog(
      context,
      vaultName: record.nickname,
      isLocal: record.storageType == 'local',
      onDelete: deletion.execute,
      databaseDeletionStarted: () => deletion.databaseDeletionStarted,
    );
    if (deleted && mounted) {
      AppSnackBar.success(context, 'Vault deleted.');
    }
  }

  Future<void> _removeVault(DatabaseRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove vault?'),
        content: Text(
          'Remove "${record.nickname}" from your list?\n\nThe database file will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(databaseRegistryProvider.notifier)
          .removeDatabase(record.id);
    }
  }

  void _showAddVaultSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddVaultSheet(onAdded: _openVault),
    );
  }

  Future<void> _duplicateVault(DatabaseRecord record) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DuplicateDatabaseModal(
          source: record,
          defaultNickname: _nextDuplicateNickname(
            record.nickname,
            ref.read(databaseRegistryProvider),
          ),
          onDuplicated: (dup) async {
            if (!mounted) return;
            AppSnackBar.success(context, 'Duplicated as "${dup.nickname}"');
          },
        ),
      ),
    );
  }

  Future<void> _saveDatabaseAs(DatabaseRecord record) async {
    try {
      final source = File(record.databasePath);
      if (!await source.exists()) {
        if (!mounted) return;
        AppSnackBar.error(context, 'Could not find the source database file.');
        return;
      }

      final bytes = await source.readAsBytes();
      final defaultName = _suggestSaveAsFileName(record);

      // On mobile `saveFile` opens the native save/share sheet and lets the
      // user pick an arbitrary location. Bytes are passed directly so the
      // picker can write them without us needing write permission to the
      // chosen folder.
      final destination = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Database As',
        fileName: defaultName,
        type: FileType.custom,
        allowedExtensions: const ['kdbx', 'kdb'],
        bytes: bytes,
      );

      if (!mounted) return;
      if (destination == null || destination.isEmpty) return;

      // On Android/desktop the picker returns the full path and we still
      // need to write the bytes ourselves; on iOS the picker already wrote
      // the file (or opened Files.app) so this write is a no-op when the
      // path isn't directly writable.
      if (Platform.isAndroid || Platform.isMacOS || Platform.isWindows) {
        try {
          final out = File(destination);
          if (!await out.exists() || await out.length() != bytes.length) {
            await out.writeAsBytes(bytes, flush: true);
          }
        } catch (_) {
          // Ignore — the picker already persisted the bytes for us.
        }
      }

      if (!mounted) return;
      AppSnackBar.success(
        context,
        'Saved a copy to ${p.basename(destination)}',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Could not save database: $e');
    }
  }

  String _suggestSaveAsFileName(DatabaseRecord record) {
    final source =
        (record.cloudFileName != null && record.cloudFileName!.isNotEmpty)
        ? record.cloudFileName!
        : p.basename(record.databasePath);
    final extension = p.extension(source).toLowerCase();
    final base = p.basenameWithoutExtension(source).trim();
    final safeBase = (base.isEmpty ? record.nickname : base).replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );
    final ext = (extension == '.kdbx' || extension == '.kdb')
        ? extension
        : '.kdbx';
    return '$safeBase$ext';
  }

  String _nextDuplicateNickname(
    String nickname,
    List<DatabaseRecord> existingRecords,
  ) {
    final existingNames = existingRecords
        .map((record) => record.nickname)
        .toSet();
    var candidate = '$nickname Copy';
    var index = 2;
    while (existingNames.contains(candidate)) {
      candidate = '$nickname Copy $index';
      index += 1;
    }
    return candidate;
  }

  // ── Database connection health ────────────────────────────────────────────

  void _scheduleDatabaseHealthChecks(List<DatabaseRecord> databases) {
    final signature = databases
        .where(isCloudBackedDatabaseRecord)
        .map(
          (record) => <String>[
            record.id,
            record.storageType,
            record.cloudFileId ?? '',
            record.databasePath,
          ].join('::'),
        )
        .join('|');
    if (_databaseHealthSignature == signature) {
      return;
    }
    _databaseHealthSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_refreshDatabaseHealth(databases));
    });
  }

  bool _isDatabaseInteractionBlocked(
    DatabaseRecord record, {

    DatabaseConnectionHealth? health,
  }) {
    if (!isCloudBackedDatabaseRecord(record)) return false;
    if (health == null) return true;
    return health.blocksUnlock;
  }

  /// Manually re-checks the connection status of every registered database.
  /// Bound to the refresh button in the list header.
  Future<void> _refreshAllDatabaseHealth() async {
    if (_isRefreshingDatabaseHealth) return;
    await _refreshDatabaseHealth(ref.read(databaseRegistryProvider));
  }

  Future<void> _refreshDatabaseHealth(List<DatabaseRecord> databases) async {
    final generation = ++_databaseHealthGeneration;
    final cloudRecords = databases
        .where(isCloudBackedDatabaseRecord)
        .toList(growable: false);
    final nextHealth = <String, DatabaseConnectionHealth>{
      for (final entry in _databaseHealth.entries)
        if (cloudRecords.any((record) => record.id == entry.key))
          entry.key: entry.value,
    };
    for (final record in cloudRecords) {
      nextHealth[record.id] = DatabaseConnectionHealth.checking(
        providerLabel: providerLabelForStorageType(record.storageType),
        checkedAt: DateTime.now(),
      );
    }
    if (mounted) {
      setState(() {
        _isRefreshingDatabaseHealth = true;
        _databaseHealth
          ..clear()
          ..addAll(nextHealth);
      });
    }

    final probe = ref.read(databaseConnectionHealthProbeProvider);
    try {
      await Future.wait(
        cloudRecords.map((record) async {
          DatabaseConnectionHealth health;
          try {
            health = await probe.check(record);
          } catch (error) {
            health = DatabaseConnectionHealth.error(
              code: 'health_probe_failed',
              providerLabel: providerLabelForStorageType(record.storageType),
              title: 'Could not verify this vault',
              details: normalizeDatabaseHealthError(error),
              recommendedActions: <String>[
                'Run Check again.',
                'Reconnect the storage provider if the problem persists.',
              ],
              checkedAt: DateTime.now(),
            );
          }
          if (!mounted || generation != _databaseHealthGeneration) {
            return;
          }
          setState(() {
            _databaseHealth[record.id] = health;
          });
        }),
      );
    } finally {
      if (mounted && generation == _databaseHealthGeneration) {
        setState(() => _isRefreshingDatabaseHealth = false);
      }
    }
  }

  Future<DatabaseConnectionHealth> _refreshSingleDatabaseHealth(
    DatabaseRecord record,
  ) async {
    if (!isCloudBackedDatabaseRecord(record)) {
      return DatabaseConnectionHealth.healthy(
        providerLabel: providerLabelForStorageType(record.storageType),
        checkedAt: DateTime.now(),
      );
    }

    if (mounted) {
      setState(() {
        _databaseHealth[record.id] = DatabaseConnectionHealth.checking(
          providerLabel: providerLabelForStorageType(record.storageType),
          checkedAt: DateTime.now(),
        );
      });
    }

    DatabaseConnectionHealth health;
    try {
      health = await ref
          .read(databaseConnectionHealthProbeProvider)
          .check(record);
    } catch (error) {
      health = DatabaseConnectionHealth.error(
        code: 'health_probe_failed',
        providerLabel: providerLabelForStorageType(record.storageType),
        title: 'Could not verify this vault',
        details: normalizeDatabaseHealthError(error),
        recommendedActions: <String>[
          'Run Check again.',
          'Reconnect the storage provider if the problem persists.',
        ],
        checkedAt: DateTime.now(),
      );
    }
    if (mounted) {
      setState(() {
        _databaseHealth[record.id] = health;
      });
    }
    return health;
  }

  Future<bool> _ensureDatabaseHealthAllowsUnlock(DatabaseRecord record) async {
    if (!isCloudBackedDatabaseRecord(record)) {
      return true;
    }

    final current = _databaseHealth[record.id];
    final health = current == null || current.isChecking || current.hasError
        ? await _refreshSingleDatabaseHealth(record)
        : current;
    if (!mounted) return false;
    if (health.isHealthy) return true;

    await _showDatabaseHealthDetails(record);
    final settled = _databaseHealth[record.id];
    return settled != null && settled.isHealthy;
  }

  Future<void> _showDatabaseHealthDetails(DatabaseRecord record) async {
    final health = _databaseHealth[record.id];
    if (health == null || !health.hasError || !mounted) {
      return;
    }

    final action = await showDialog<_DatabaseHealthDialogAction>(
      context: context,
      builder: (_) =>
          _DatabaseHealthIssueDialog(record: record, health: health),
    );

    if (!mounted || action == null) return;

    switch (action) {
      case _DatabaseHealthDialogAction.close:
        return;
      case _DatabaseHealthDialogAction.retry:
        final refreshed = await _refreshSingleDatabaseHealth(record);
        if (!mounted) return;
        if (refreshed.isHealthy) {
          AppSnackBar.success(
            context,
            '${record.nickname} is ready to sync again.',
          );
        } else {
          AppSnackBar.error(
            context,
            refreshed.title ?? 'This vault still needs attention.',
          );
        }
        return;
      case _DatabaseHealthDialogAction.reconnect:
        final reconnected = await _reconnectCloudProvider(record.storageType);
        if (!mounted || !reconnected) return;
        final refreshed = await _refreshSingleDatabaseHealth(record);
        if (!mounted) return;
        if (refreshed.isHealthy) {
          AppSnackBar.success(
            context,
            '${record.nickname} is ready to sync again.',
          );
        } else {
          AppSnackBar.error(
            context,
            refreshed.title ?? 'This vault still needs attention.',
          );
        }
        return;
      case _DatabaseHealthDialogAction.unlinkDatabases:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Unlink databases?'),
            content: Text(
              'This will remove all '
              '${providerLabelForStorageType(record.storageType)} '
              'databases from your vault list.\n\nThe database files will '
              'not be deleted.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Unlink all'),
              ),
            ],
          ),
        );
        if (confirmed == true && mounted) {
          await ref
              .read(databaseRegistryProvider.notifier)
              .removeByStorageType(record.storageType);
          if (mounted) {
            AppSnackBar.info(
              context,
              'All ${providerLabelForStorageType(record.storageType)} '
              'databases have been removed from the list.',
            );
          }
        }
        return;
    }
  }

  Future<bool> _reconnectCloudProvider(String storageType) async {
    try {
      switch (storageType) {
        case 'googleDrive':
          await CloudDatabaseService.instance.connectGoogle();
          return true;
        case 'dropbox':
          await CloudDatabaseService.instance.connectDropbox();
          return true;
        case 'oneDrive':
          await CloudDatabaseService.instance.connectOneDrive();
          return true;
        default:
          if (mounted) {
            AppSnackBar.info(
              context,
              'Open Settings to reconnect '
              '${providerLabelForStorageType(storageType)}.',
            );
          }
          return false;
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, 'Could not reconnect: $e');
      }
      return false;
    }
  }
}

// ── Database health refresh button ────────────────────────────────────────────

/// Manual refresh control shown above the database list. Re-checks the
/// connection status of every registered database when tapped. While a refresh
/// is in flight the icon spins, turns blue, and the button is disabled.
class _DatabaseHealthRefreshButton extends StatelessWidget {
  const _DatabaseHealthRefreshButton({
    required this.isRefreshing,
    required this.onRefresh,
    this.iconColor,
  });

  final bool isRefreshing;
  final Future<void> Function() onRefresh;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final baseColor = iconColor ?? Colors.white;
    final tooltip = isRefreshing
        ? 'Checking database connections'
        : 'Refresh database connection status';
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: !isRefreshing,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isRefreshing ? null : () => unawaited(onRefresh()),
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 26,
              height: 26,
              child: Center(
                child: AnimatedRotation(
                  turns: isRefreshing ? 1 : 0,
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeInOut,
                  child: Icon(
                    TablerIcons.refresh,
                    size: 16,
                    color: isRefreshing
                        ? baseColor
                        : baseColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Vault tile ────────────────────────────────────────────────────────────────

class _VaultTile extends StatelessWidget {
  const _VaultTile({
    required this.record,

    this.health,
    this.interactionBlocked = false,
    this.grouped = false,
    this.showDivider = false,
    required this.onTap,
    required this.onRemove,
    required this.onDelete,
    required this.onSetDefault,
    required this.onDuplicate,
    required this.onSaveAs,
    this.onShowHealthDetails,
  });

  final DatabaseRecord record;

  final DatabaseConnectionHealth? health;
  final bool interactionBlocked;
  final bool grouped;
  final bool showDivider;
  final VoidCallback? onTap;
  final VoidCallback onRemove;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;
  final VoidCallback onDuplicate;
  final VoidCallback onSaveAs;
  final VoidCallback? onShowHealthDetails;

  @override
  Widget build(BuildContext context) {
    final radius = grouped ? BorderRadius.zero : BorderRadius.circular(18);
    final isHealthChecking = health != null && health!.isChecking;
    final hasHealthError = health != null && health!.hasError;
    final row = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _DatabaseTypeBadge(
                        storageType: record.storageType,
                        healthBadge: (isHealthChecking || hasHealthError)
                            ? _buildHealthBadge()
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    record.nickname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          color: const Color(0xFF0B1F26),
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                        ),
                                  ),
                                ),
                                if (record.isDefaultStartup) ...[
                                  const SizedBox(width: 6),
                                  const _DefaultStartupChip(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _vaultSubtitle(record),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: _pickerMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    height: 1.25,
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
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _VaultItemMenu(
                isDefault: record.isDefaultStartup,
                onSetDefault: onSetDefault,
                onDuplicate: onDuplicate,
                onSaveAs: onSaveAs,
                onRemove: onRemove,
                onDelete: onDelete,
              ),
            ),
          ],
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFE8EEF2)),
          ),
      ],
    );

    return Opacity(
      opacity: interactionBlocked ? 0.6 : 1.0,
      child: Dismissible(
        key: ValueKey(record.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444),
            borderRadius: radius,
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        confirmDismiss: (_) async {
          onRemove();
          return false;
        },
        child: grouped
            ? Material(color: Colors.transparent, child: row)
            : Material(
                color: Colors.white,
                borderRadius: radius,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: _pickerCardBorder),
                  ),
                  child: row,
                ),
              ),
      ),
    );
  }

  Widget _buildHealthBadge() {
    final h = health!;
    if (h.isChecking) {
      return Tooltip(
        message: 'Checking vault sync status',
        child: SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: _pickerMuted,
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onShowHealthDetails,
      child: Tooltip(
        message: 'Sync issue — tap for details',
        child: Container(
          width: 16,
          height: 16,
          decoration: const BoxDecoration(
            color: Color(0xFFDC2626),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.priority_high_rounded,
            size: 10,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _DatabaseTypeBadge extends StatelessWidget {
  const _DatabaseTypeBadge({required this.storageType, this.healthBadge});

  final String storageType;
  final Widget? healthBadge;

  @override
  Widget build(BuildContext context) {
    final (asset, bg) = switch (storageType) {
      'googleDrive' => (
        'assets/images/google-drive.png',
        const Color(0xFFF0F4FF),
      ),
      'dropbox' => ('assets/images/dropbox.png', const Color(0xFFEFF6FF)),
      'oneDrive' => ('assets/images/onedrive.png', const Color(0xFFE8F4FD)),
      'webdav' => ('assets/images/webdav.png', const Color(0xFFEFF3F8)),
      'sftp' => ('assets/images/sftp.png', const Color(0xFFEFF3F8)),
      's3' => ('assets/images/aws-s3-icon.png', const Color(0xFFFFF6E8)),
      _ => ('assets/images/dir.png', const Color(0xFFF3F4F6)),
    };
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Image.asset(asset, width: 20, height: 20),
          ),
          if (healthBadge != null)
            Positioned(right: -4, bottom: -4, child: healthBadge!),
        ],
      ),
    );
  }
}

class _DefaultStartupChip extends StatelessWidget {
  const _DefaultStartupChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _defaultBadgeBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 11, color: _defaultBadgeFg),
          const SizedBox(width: 2),
          Text(
            'Default',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: _defaultBadgeFg,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _VaultItemMenu extends StatelessWidget {
  const _VaultItemMenu({
    required this.isDefault,
    required this.onSetDefault,
    required this.onDuplicate,
    required this.onSaveAs,
    required this.onRemove,
    required this.onDelete,
  });

  final bool isDefault;
  final VoidCallback onSetDefault;
  final VoidCallback onDuplicate;
  final VoidCallback onSaveAs;
  final VoidCallback onRemove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Vault actions',
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      offset: const Offset(0, 40),
      onSelected: (value) {
        switch (value) {
          case 'default':
            onSetDefault();
            break;
          case 'saveAs':
            onSaveAs();
            break;
          case 'duplicate':
            onDuplicate();
            break;
          case 'remove':
            onRemove();
            break;
          case 'delete':
            onDelete();
            break;
        }
      },
      itemBuilder: (_) => <PopupMenuEntry<String>>[
        if (!isDefault)
          PopupMenuItem<String>(
            value: 'default',
            height: 36,
            padding: EdgeInsets.zero,
            child: Row(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: VaultMenuSetDefaultSvgIcon(size: 18),
                ),
                const SizedBox(width: 8),
                Text(
                  'Set default',
                  style: TextStyle(
                    color: _pickerInk,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'saveAs',
          height: 36,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: VaultMenuSaveAsSvgIcon(size: 18),
              ),
              const SizedBox(width: 8),
              Text(
                'Save As',
                style: TextStyle(
                  color: _pickerInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'duplicate',
          height: 36,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: VaultMenuDuplicateSvgIcon(size: 18),
              ),
              const SizedBox(width: 8),
              Text(
                'Duplicate',
                style: TextStyle(
                  color: _pickerInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'remove',
          height: 36,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Icon(
                  Icons.remove_circle_outline,
                  color: _pickerInk,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Remove',
                style: TextStyle(
                  color: _pickerInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          height: 42,
          padding: EdgeInsets.zero,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: VaultMenuDeleteSvgIcon(size: 18),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Delete this vault',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      child: const SizedBox(
        width: 36,
        height: 36,
        child: Center(
          child: Icon(Icons.more_vert_rounded, size: 20, color: _pickerMuted),
        ),
      ),
    );
  }
}

List<DatabaseRecord> _sortedVaults(List<DatabaseRecord> records) {
  final copy = List<DatabaseRecord>.from(records);
  copy.sort((a, b) {
    if (a.isDefaultStartup != b.isDefaultStartup) {
      return a.isDefaultStartup ? -1 : 1;
    }
    // Sort by last opened (most recent first); never-opened vaults go last.
    final aTime = a.lastOpenedAt;
    final bTime = b.lastOpenedAt;
    if (aTime == null && bTime == null) {
      // Fall through to name tiebreaker.
    } else if (aTime == null) {
      return 1;
    } else if (bTime == null) {
      return -1;
    } else {
      final cmp = bTime.compareTo(aTime);
      if (cmp != 0) return cmp;
    }
    final byName = a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase());
    if (byName != 0) return byName;
    return b.addedAt.compareTo(a.addedAt);
  });
  return copy;
}

bool _recordMatchesSearch(DatabaseRecord record, String q) {
  final terms = <String>[
    record.nickname,
    _storageSearchLabel(record.storageType),
    _visibleFileSearchLabel(record),
  ];

  return terms
      .where((term) => term.trim().isNotEmpty)
      .any((term) => term.toLowerCase().contains(q));
}

String _visibleFileSearchLabel(DatabaseRecord record) {
  final cloudFileName = record.cloudFileName?.trim();
  if (cloudFileName != null && cloudFileName.isNotEmpty) {
    return cloudFileName;
  }

  return p.basename(record.databasePath);
}

String _storageSearchLabel(String storageType) {
  switch (storageType) {
    case 'googleDrive':
      return 'Google Drive';
    case 'dropbox':
      return 'Dropbox';
    case 'oneDrive':
      return 'OneDrive';
    case 'webdav':
      return 'WebDAV';
    case 'sftp':
      return 'SFTP';
    case 's3':
      return 'Amazon S3';
    default:
      return 'Local';
  }
}

String _vaultSubtitle(DatabaseRecord record) {
  final storage = _storageSearchLabel(record.storageType);
  final fileName = _visibleFileSearchLabel(record);
  final date = _formatShortDate(record.lastOpenedAt ?? record.addedAt);
  if (fileName.isEmpty) {
    return '$storage · $date';
  }
  return '$storage · $fileName · $date';
}

String _formatShortDate(DateTime value) {
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[value.month - 1]} ${value.day}';
}

// ── Database health dialog ────────────────────────────────────────────────────

enum _DatabaseHealthDialogAction { close, retry, reconnect, unlinkDatabases }

class _DatabaseHealthIssueDialog extends StatelessWidget {
  const _DatabaseHealthIssueDialog({
    required this.record,
    required this.health,
  });

  final DatabaseRecord record;
  final DatabaseConnectionHealth health;

  bool get _canReconnect =>
      isCloudBackedDatabaseRecord(record) &&
      (record.storageType == 'googleDrive' ||
          record.storageType == 'dropbox' ||
          record.storageType == 'oneDrive');

  @override
  Widget build(BuildContext context) {
    final providerLabel =
        health.providerLabel ?? providerLabelForStorageType(record.storageType);

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFDC2626),
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              health.title ?? 'This vault needs attention',
              style: const TextStyle(
                color: Color(0xFF0B1F26),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${record.nickname}" is linked to $providerLabel.',
              style: const TextStyle(
                color: Color(0xFF0B1F26),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              health.details ?? 'The vault cannot confirm sync health.',
              style: const TextStyle(
                color: Color(0xFF6B858D),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (health.recommendedActions.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Recommended actions',
                style: TextStyle(
                  color: Color(0xFF0B1F26),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final action in health.recommendedActions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Icon(
                          Icons.circle,
                          size: 5,
                          color: Color(0xFF0A3B48),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          action,
                          style: const TextStyle(
                            color: Color(0xFF6B858D),
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: 12,
        top: 4,
      ),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_canReconnect)
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0A3B48),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.of(
                  context,
                ).pop(_DatabaseHealthDialogAction.reconnect),
                child: Text(
                  'Reconnect $providerLabel',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_DatabaseHealthDialogAction.close),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Color(0xFF6B858D)),
                  ),
                ),
                if (_canReconnect)
                  TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_DatabaseHealthDialogAction.unlinkDatabases),
                    child: const Text(
                      'Unlink',
                      style: TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_DatabaseHealthDialogAction.retry),
                  child: const Text(
                    'Check again',
                    style: TextStyle(
                      color: Color(0xFF0A3B48),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// ── Storage filter pills ──────────────────────────────────────────────────────

class _VaultFilterRow extends StatelessWidget {
  const _VaultFilterRow({
    required this.selected,
    required this.totalCount,
    required this.localCount,
    required this.cloudCount,
    required this.onSelected,
  });

  final _VaultStorageFilter selected;
  final int totalCount;
  final int localCount;
  final int cloudCount;
  final ValueChanged<_VaultStorageFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _FilterChipPill(
          label: 'All ($totalCount)',
          selected: selected == _VaultStorageFilter.all,
          onTap: () => onSelected(_VaultStorageFilter.all),
        ),
        const SizedBox(width: 8),
        _FilterChipPill(
          label: 'Local ($localCount)',
          selected: selected == _VaultStorageFilter.local,
          onTap: () => onSelected(_VaultStorageFilter.local),
        ),
        const SizedBox(width: 8),
        _FilterChipPill(
          label: 'Cloud ($cloudCount)',
          selected: selected == _VaultStorageFilter.cloud,
          onTap: () => onSelected(_VaultStorageFilter.cloud),
        ),
      ],
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _pickerInk : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _pickerInk : _pickerCardBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _pickerMuted,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Vault statistics strip ────────────────────────────────────────────────────

class _VaultStatsStrip extends StatelessWidget {
  const _VaultStatsStrip({
    required this.totalCount,
    required this.localCount,
    required this.cloudCount,
    required this.issueCount,
    required this.isRefreshing,
    required this.onRefreshHealth,
    this.onDarkSurface = false,
  });

  final int totalCount;
  final int localCount;
  final int cloudCount;
  final int issueCount;
  final bool isRefreshing;
  final Future<void> Function()? onRefreshHealth;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final primaryIconColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.90)
        : lumenBrandInk;
    final secondaryIconColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.72)
        : _pickerMuted;
    final textColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.90)
        : _pickerMuted;
    final issueColor = onDarkSurface
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          _StatItem(
            icon: Icons.inventory_2_outlined,
            iconColor: primaryIconColor,
            text: '$totalCount ${totalCount == 1 ? 'Vault' : 'Vaults'}',
            textColor: textColor,
          ),
          const SizedBox(width: 14),
          _StatItem(
            icon: Icons.smartphone_rounded,
            iconColor: secondaryIconColor,
            text: '$localCount Local',
            textColor: textColor,
          ),
          const SizedBox(width: 14),
          _StatItem(
            icon: Icons.cloud_outlined,
            iconColor: secondaryIconColor,
            text: '$cloudCount Cloud',
            textColor: textColor,
          ),
          if (totalCount > 0 && issueCount > 0 && !isRefreshing) ...[
            const Spacer(),
            _StatItem(
              icon: Icons.warning_amber_rounded,
              iconColor: issueColor,
              text: '$issueCount ${issueCount == 1 ? 'Issue' : 'Issues'}',
              textColor: issueColor,
              onTap: onRefreshHealth == null
                  ? null
                  : () => unawaited(onRefreshHealth!()),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.textColor,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 5),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textColor ?? _pickerMuted,
          ),
        ),
      ],
    );

    if (onTap == null) return row;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: row,
    );
  }
}

// ── Tactile 3D gradient action button ─────────────────────────────────────────

class _PickerGradientButton extends StatelessWidget {
  const _PickerGradientButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.isPrimary,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(8);
    final gradient = isPrimary
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFFCFCFC), Color(0xFFF1F1F1)],
            stops: [0.0, 0.52, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6F6F6), Color(0xFFEFEFEF), Color(0xFFE4E4E4)],
            stops: [0.0, 0.52, 1.0],
          );
    final shadows = isPrimary
        ? const <BoxShadow>[
            BoxShadow(
              color: Color(0x16000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
            BoxShadow(
              color: Color(0x0E000000),
              blurRadius: 1.5,
              offset: Offset(0, 0.75),
            ),
          ]
        : const <BoxShadow>[
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ];

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(
          color: Colors.black.withValues(alpha: isPrimary ? 0.13 : 0.09),
          width: 0.75,
        ),
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          splashColor: Colors.black.withValues(alpha: 0.06),
          highlightColor: Colors.black.withValues(alpha: 0.03),
          child: Stack(
            children: [
              // Subtle top glass reflection (upper half sheen)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(
                            alpha: isPrimary ? 0.80 : 0.60,
                          ),
                          Colors.white.withValues(
                            alpha: isPrimary ? 0.25 : 0.16,
                          ),
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.48, 0.50, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              // Delicate diagonal mirror glint
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-0.85, -1.0),
                        end: const Alignment(0.85, 1.0),
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(
                            alpha: isPrimary ? 0.55 : 0.42,
                          ),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.22, 0.44, 0.66],
                      ),
                    ),
                  ),
                ),
              ),
              // Crisp top glass rim highlight + content
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(
                        alpha: isPrimary ? 0.98 : 0.85,
                      ),
                      width: 0.9,
                    ),
                    bottom: BorderSide(
                      color: Colors.white.withValues(
                        alpha: isPrimary ? 0.45 : 0.30,
                      ),
                      width: 0.5,
                    ),
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: isPrimary ? 11 : 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 13.5,
                      color: isPrimary ? _pickerInk : const Color(0xFF435B64),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: isPrimary ? _pickerInk : const Color(0xFF435B64),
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

// ── Shared section card with tinted header ────────────────────────────────────

class _PickerSectionCard extends StatelessWidget {
  const _PickerSectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
    this.isSecondary = false,
    this.onTapHeader,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;
  final bool isSecondary;
  final VoidCallback? onTapHeader;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_pickerCardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: _pickerCardBorder),
        boxShadow: _pickerCardShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTapHeader,
                child: LumenCardHeader(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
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
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: lumenBrandInk,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 8),
                        trailing!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

// ── KeePass compatibility & supported cloud storage card ──────────────────────

class _VaultAboutCard extends StatefulWidget {
  const _VaultAboutCard();

  @override
  State<_VaultAboutCard> createState() => _VaultAboutCardState();

  static const _providers = <(String, String)>[
    ('Local', 'assets/images/dir.png'),
    ('Google Drive', 'assets/images/google-drive.png'),
    ('Dropbox', 'assets/images/dropbox.png'),
    ('OneDrive', 'assets/images/onedrive.png'),
    ('WebDAV', 'assets/images/webdav.png'),
    ('SFTP', 'assets/images/sftp.png'),
    ('Amazon S3', 'assets/images/aws-s3-icon.png'),
  ];

  static const _platforms = <(String, IconData, Color)>[
    ('macOS', TablerIcons.brand_apple, Color(0xFF1D1D1F)),
    ('Windows', TablerIcons.brand_windows, Color(0xFF0078D4)),
    ('Linux', TablerIcons.brand_ubuntu, Color(0xFFE95420)),
    ('iOS', TablerIcons.brand_apple, Color(0xFF1D1D1F)),
    ('Android', TablerIcons.brand_android, Color(0xFF2E9E5B)),
  ];

  static const _extensions = <(String, IconData, Color)>[
    ('Chrome', TablerIcons.brand_chrome, Color(0xFF4285F4)),
    ('Edge', TablerIcons.brand_edge, Color(0xFF0078D7)),
    ('Firefox', TablerIcons.brand_firefox, Color(0xFFFF7139)),
    ('Safari', TablerIcons.brand_safari, Color(0xFF006CFF)),
  ];
}

class _VaultAboutCardState extends State<_VaultAboutCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final detail = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AES-256 / ChaCha20 · Argon2id encryption. Your vaults use the open KeePass database standard—offline-first with zero lock-in, compatible with KeePassXC, KeePassDX, and other KeePass clients.',
            style: TextStyle(fontSize: 12.5, color: _pickerMuted, height: 1.45),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _pickerCardBorder),
          ),
          const Text(
            'Supported Cloud & Storage',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _pickerInk,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _VaultAboutCard._providers
                .map(
                  (item) => _AboutChip(
                    leading: Image.asset(
                      item.$2,
                      width: 15,
                      height: 15,
                      fit: BoxFit.contain,
                    ),
                    label: item.$1,
                  ),
                )
                .toList(),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _pickerCardBorder),
          ),
          const Text(
            'Supported Platforms',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _pickerInk,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _VaultAboutCard._platforms
                .map(
                  (item) => _AboutChip(
                    leading: Icon(item.$2, size: 15, color: item.$3),
                    label: item.$1,
                  ),
                )
                .toList(),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _pickerCardBorder),
          ),
          const Text(
            'Browser Extensions',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _pickerInk,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _VaultAboutCard._extensions
                .map(
                  (item) => _AboutChip(
                    leading: Icon(item.$2, size: 15, color: item.$3),
                    label: item.$1,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );

    return _PickerSectionCard(
      icon: Icons.verified_user_outlined,
      title: 'KeePass Compatible (.kdbx)',
      isSecondary: true,
      onTapHeader: () => setState(() => _expanded = !_expanded),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _pickerCardBorder),
            ),
            child: const Text(
              'KDBX 3.x / 4.x',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _pickerMuted,
              ),
            ),
          ),
          AnimatedRotation(
            turns: _expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: _pickerMuted,
            ),
          ),
        ],
      ),
      child: _expanded
          ? detail
          : const Padding(
              padding: EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Text(
                'AES-256 / ChaCha20 · Argon2id · Offline-first · Zero lock-in',
                style: TextStyle(fontSize: 11.5, color: _pickerMuted),
              ),
            ),
    );
  }
}

class _AboutChip extends StatelessWidget {
  const _AboutChip({required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _pickerBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _pickerCardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _pickerInk,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pinned bottom footer bar ──────────────────────────────────────────────────

class _VaultBottomFooterBar extends StatelessWidget {
  const _VaultBottomFooterBar({
    required this.runtimeInfo,
    required this.onOpenUrl,
  });

  static const _releaseDate = String.fromEnvironment(
    'APP_RELEASE_DATE',
    defaultValue: 'Dec 24, 2026',
  );

  static const _osPlatforms = <(String, String)>[
    ('macOS & iOS', PlatformBrandSvg.macos),
    ('Windows', PlatformBrandSvg.windows),
    ('Linux', PlatformBrandSvg.linux),
    ('Android', PlatformBrandSvg.android),
  ];

  static const _browserPlatforms = <(String, String)>[
    ('Chrome', PlatformBrandSvg.chrome),
    ('Firefox', PlatformBrandSvg.firefox),
    ('Edge', PlatformBrandSvg.edge),
  ];

  final AppRuntimeInfo? runtimeInfo;
  final ValueChanged<String> onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final version = runtimeInfo?.version.isNotEmpty == true
        ? runtimeInfo!.version
        : '1.1.0';
    final buildNumber = runtimeInfo?.buildNumber.isNotEmpty == true
        ? runtimeInfo!.buildNumber
        : '10';

    const allPlatforms = <(String, String)>[
      ..._osPlatforms,
      ..._browserPlatforms,
    ];

    return LumenBrandFooterContainer(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(TablerIcons.tag, size: 11.5, color: Color(0xFF0F766E)),
              const SizedBox(width: 3),
              Text(
                'Version v$version Build $buildNumber',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: lumenBrandInk,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                TablerIcons.calendar,
                size: 11,
                color: lumenBrandMuted,
              ),
              const SizedBox(width: 3),
              const Expanded(
                child: Text(
                  'Release $_releaseDate',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: lumenBrandMuted,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(TablerIcons.scale, size: 11, color: lumenBrandMuted),
              const SizedBox(width: 3),
              const Text(
                'Apache-2.0',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: lumenBrandMuted,
                  height: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onOpenUrl(_githubRepoUrl),
                      borderRadius: BorderRadius.circular(4),
                      splashColor: Colors.black.withValues(alpha: 0.08),
                      highlightColor: Colors.black.withValues(alpha: 0.04),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 1,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/github.svg',
                              width: 12,
                              height: 12,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(width: 4),
                            const Flexible(
                              child: Text(
                                _githubRepoUrl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: lumenBrandInk,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.07),
                    width: 0.7,
                  ),
                ),
                child: SizedBox(
                  width: 15.0 * (allPlatforms.length - 1) + 19.0,
                  height: 19,
                  child: Stack(
                    children: [
                      for (var i = 0; i < allPlatforms.length; i++)
                        Positioned(
                          left: i * 15.0,
                          top: 0,
                          child: _FooterPlatformDot(
                            label: allPlatforms[i].$1,
                            svg: allPlatforms[i].$2,
                            size: 19,
                            iconSize: 11.5,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 0.7,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0x00D8D8D8),
                  Color(0xFFD6D6D6),
                  Color(0x00D8D8D8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: [
              _FooterTextLink(
                label: 'Terms and Conditions',
                onTap: () => onOpenUrl(_termsUrl),
              ),
              Text(
                '·',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: lumenBrandMuted.withValues(alpha: 0.55),
                ),
              ),
              _FooterTextLink(
                label: 'Privacy Policy',
                onTap: () => onOpenUrl(_privacyUrl),
              ),
              Text(
                '·',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: lumenBrandMuted.withValues(alpha: 0.55),
                ),
              ),
              _FooterTextLink(
                label: 'LumenPass.app',
                onTap: () => onOpenUrl(_websiteUrl),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '© ${DateTime.now().year} LumenPass. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: lumenBrandMuted.withValues(alpha: 0.78),
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterTextLink extends StatelessWidget {
  const _FooterTextLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        splashColor: Colors.black.withValues(alpha: 0.08),
        highlightColor: Colors.black.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: lumenBrandMuted,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterPlatformDot extends StatelessWidget {
  const _FooterPlatformDot({
    required this.label,
    required this.svg,
    this.size = 21,
    this.iconSize = 13,
  });

  final String label;
  final String svg;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.09),
            width: 0.7,
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: PlatformBrandSvg.icon(
          svg,
          size: iconSize,
          semanticsLabel: label,
        ),
      ),
    );
  }
}
