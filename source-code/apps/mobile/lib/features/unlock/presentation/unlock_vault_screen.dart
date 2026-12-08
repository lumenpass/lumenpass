import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lumenpass_core/lumenpass_core.dart';

import '../../../core/services/biometric_auth_service.dart';
import '../../../core/services/cloud_sync_service.dart';

import '../../../core/repository/providers.dart';
import '../../../core/repository/vault_write_scheduler_provider.dart';
import '../../../core/services/cloud_vault_cache.dart';
import '../../../core/ui/app_snack_bar.dart';
import '../../../core/ui/floating_glass_search_bar.dart';
import '../../../core/ui/lumenpass_wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/home_screen.dart';
import '../../startup/presentation/startup_router.dart';
import '../application/database_registry.dart';
import 'unlocking_progress_screen.dart';

const _unlockBackground = Color(0xFFF4F9FA);
const _unlockInk = Color(0xFF0A3B48);
const _unlockText = Color(0xFF0B1F26);
const _unlockMuted = Color(0xFF5C7680);
const _unlockSoftBorder = Color(0xFFE1ECF1);
const _unlockField = Color(0xF4F8FBFC);

String _unlockVaultStorageIconAsset(String storageType) {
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

String _unlockVaultStorageLabel(String storageType) {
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

/// Shared [RouteObserver] used by [UnlockVaultScreen] to detect when the
/// screen becomes visible again (e.g. after returning from settings) so it can
/// reload the PIN / biometric availability state.
final unlockRouteObserver = RouteObserver<ModalRoute<void>>();

class UnlockVaultScreen extends ConsumerStatefulWidget {
  const UnlockVaultScreen({
    super.key,
    required this.record,
    this.onUnlocked,
    this.allowPersistentAutoUnlock = false,
    this.autoTriggerQuickUnlock = true,
  });

  final DatabaseRecord record;

  /// Optional callback invoked after a successful unlock.  When provided the
  /// screen simply pops itself and calls [onUnlocked]; when null the screen
  /// pushes (and removes all routes below) a new [HomeScreen] — the default
  /// behaviour used from the vault-picker launch flow.
  final VoidCallback? onUnlocked;

  /// Whether a valid "stay unlocked" persistent token may auto-unlock this
  /// screen without prompting. Only enabled on genuine cold-start launches
  /// (`StartupRouter`); explicit locks, auto-locks, and manual vault switches
  /// must always require authentication.
  final bool allowPersistentAutoUnlock;

  /// Whether biometric / PIN quick-unlock should automatically prompt on
  /// screen open. Disabled when arriving from an explicit or automatic lock so
  /// the vault stays locked until the user initiates unlock.
  final bool autoTriggerQuickUnlock;

  @override
  ConsumerState<UnlockVaultScreen> createState() => _UnlockVaultScreenState();
}

class _UnlockVaultScreenState extends ConsumerState<UnlockVaultScreen>
    with RouteAware {
  final _passwordCtrl = TextEditingController();
  bool _hasPasswordText = false;
  bool _obscurePw = true;
  bool _emptyPassword = false;
  bool _advanced = false;
  bool _isUnlocking = false;
  String? _keyFilePath;
  Uint8List? _keyFileBytes;
  int? _localFileSizeBytes;

  bool get _canUnlock => !_isUnlocking && (_emptyPassword || _hasPasswordText);

  // Quick-unlock availability — reloaded every time the route becomes active.
  bool _pinEnabled = false;
  bool _biometricEnabled = false;

  /// Master password recovered from a valid "stay unlocked" token, used to
  /// auto-unlock on cold start without any prompt. Null when the feature is
  /// off, no token is stored, or the 2-week hard cap has elapsed.
  String? _persistentPassword;

  /// Guards auto-trigger so biometric/PIN is only prompted once on initial
  /// screen open — not again when returning from settings via [didPopNext].
  bool _hasAutoTriggered = false;

  static final _routeObserver = unlockRouteObserver;

  @override
  void initState() {
    super.initState();
    _passwordCtrl.addListener(_onPasswordChanged);
    _loadQuickUnlockState();
    unawaited(_loadLocalFileSize());
  }

  void _onPasswordChanged() {
    final hasText = _passwordCtrl.text.isNotEmpty;
    if (hasText != _hasPasswordText && mounted) {
      setState(() => _hasPasswordText = hasText);
    }
  }

  Future<void> _loadLocalFileSize() async {
    if (widget.record.storageType != 'local') return;
    try {
      final file = File(widget.record.databasePath);
      if (!await file.exists()) return;
      final size = await file.length();
      if (!mounted) return;
      setState(() => _localFileSizeBytes = size);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      _routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _routeObserver.unsubscribe(this);
    _passwordCtrl.removeListener(_onPasswordChanged);
    _passwordCtrl.dispose();
    super.dispose();
  }

  /// Called when a route above this one is popped, making this route visible again.
  @override
  void didPopNext() => _loadQuickUnlockState();

  Future<void> _loadQuickUnlockState() async {
    final svc = ref.read(vaultUnlockServiceProvider);
    final vaultId = await resolvedVaultUnlockId(widget.record, svc);

    // A valid "stay unlocked" token lets us skip the prompt entirely on cold
    // start. Expired tokens are purged inside this call.
    final persistentPassword = widget.allowPersistentAutoUnlock
        ? await svc.getPersistentUnlockPassword(
            vaultId,
            maxAge: persistentUnlockMaxAge,
          )
        : null;

    final bio = ref.read(biometricAuthServiceProvider);
    final results = await Future.wait([
      svc.isPinEnabled(vaultId),
      svc.isBiometricEnabled(vaultId),
      bio.isAvailable(),
    ]);
    final pinEnabled = results[0];
    final biometricEnabled = results[1] && results[2];

    if (!mounted) return;
    setState(() {
      _pinEnabled = pinEnabled;
      _biometricEnabled = biometricEnabled;
      _persistentPassword = persistentPassword;
    });

    _maybeAutoTriggerQuickUnlock();
  }

  /// Automatically starts the highest-priority quick-unlock method the vault
  /// has configured, so the user doesn't have to tap the icon manually.
  /// Priority: Persistent ("stay unlocked") → Biometric → PIN → (fall back to
  /// master password input). Runs only once per screen instance.
  void _maybeAutoTriggerQuickUnlock() {
    if (!widget.autoTriggerQuickUnlock) return;
    if (_hasAutoTriggered) return;
    if (_isUnlocking) return;
    if (_persistentPassword == null && !_biometricEnabled && !_pinEnabled) {
      return;
    }
    _hasAutoTriggered = true;

    // Defer to the next frame so the initial layout is visible before the
    // OS biometric sheet / PIN modal takes over.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final persistent = _persistentPassword;
      if (persistent != null) {
        // Cold-start auto-unlock: no re-auth, and it must not refresh the
        // last-manual-unlock timestamp (isManual: false).
        _unlockWithPassword(persistent, isManual: false);
      } else if (_biometricEnabled) {
        _unlockWithBiometric();
      } else if (_pinEnabled) {
        _unlockWithPin();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final hasQuickUnlock = _pinEnabled || _biometricEnabled;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final headerHeight = topInset + 10 + 58;

    return Scaffold(
      backgroundColor: _unlockBackground,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          const _UnlockBackdrop(),
          Positioned.fill(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                headerHeight + 22,
                20,
                bottomInset + 104,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _UnlockHero(title: l.unlockTitle),
                  const SizedBox(height: 16),
                  _CredentialCard(
                    vaultName: widget.record.nickname,
                    storageType: widget.record.storageType,
                    passwordController: _passwordCtrl,
                    passwordLabel: l.unlockPasswordLabel,
                    passwordHint: l.unlockPasswordHint,
                    emptyPasswordLabel: l.unlockEmptyPassword,
                    advancedLabel: l.unlockAdvancedKeyFile,
                    keyFileLabel: l.unlockKeyFileLabel,
                    chooseKeyFileLabel: l.unlockChooseKeyFile,
                    keyFileName: _keyFilePath?.split(RegExp(r'[/\\]')).last,
                    obscurePassword: _obscurePw,
                    emptyPassword: _emptyPassword,
                    advanced: _advanced,
                    isUnlocking: _isUnlocking,
                    onToggleObscure: () {
                      setState(() => _obscurePw = !_obscurePw);
                    },
                    onEmptyPasswordChanged: (v) {
                      setState(() {
                        _emptyPassword = v;
                        if (v) _passwordCtrl.clear();
                      });
                    },
                    onAdvancedChanged: (v) => setState(() => _advanced = v),
                    onPickKeyFile: _pickKeyFile,
                    onClearKeyFile: () {
                      setState(() {
                        _keyFilePath = null;
                        _keyFileBytes = null;
                      });
                    },
                    onSubmit: _unlock,
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: !_isUnlocking && hasQuickUnlock
                        ? Padding(
                            key: const ValueKey('quick-unlock'),
                            padding: const EdgeInsets.only(top: 18),
                            child: Center(
                              child: _QuickUnlockRail(
                                pinEnabled: _pinEnabled,
                                biometricEnabled: _biometricEnabled,
                                onPinTap: _unlockWithPin,
                                onBiometricTap: _unlockWithBiometric,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('quick-unlock-empty'),
                          ),
                  ),
                  const SizedBox(height: 16),
                  _VaultDetailsCard(
                    record: widget.record,
                    fileSizeBytes: _localFileSizeBytes,
                  ),
                  const SizedBox(height: 14),
                  const _ZeroKnowledgeNote(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _UnlockVaultHeader(
              topInset: topInset,
              onBack: _isUnlocking ? null : () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: bottomInset + 20,
            child: SafeArea(
              top: false,
              child: _UnlockPrimaryButton(
                label: l.unlockButton,
                isLoading: _isUnlocking,
                onPressed: _canUnlock ? _unlock : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickKeyFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    setState(() {
      _keyFilePath = path;
      _keyFileBytes = bytes;
    });
  }

  Future<void> _unlockWithPin() async {
    if (_isUnlocking) return;

    final pin = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PinEntrySheet(
        onSubmit: (digits) => Navigator.of(context).pop(digits),
      ),
    );
    if (pin == null || !mounted) return;

    // Immediate feedback: hide PIN actions and show loading state before work.
    setState(() => _isUnlocking = true);
    await Future<void>.delayed(const Duration(seconds: 1));

    final svc = ref.read(vaultUnlockServiceProvider);
    final vaultId = await resolvedVaultUnlockId(widget.record, svc);
    final password = await svc.getMasterPasswordForPin(vaultId, pin);
    if (password == null) {
      if (mounted) {
        setState(() => _isUnlocking = false);
        AppSnackBar.error(context, 'Incorrect PIN');
      }
      return;
    }
    await _unlockWithPassword(password, startLoading: false);
  }

  Future<void> _unlockWithBiometric() async {
    if (_isUnlocking) return;

    final bio = ref.read(biometricAuthServiceProvider);
    final authenticated = await bio.authenticate(
      reason: 'Authenticate to unlock your vault',
    );
    if (!authenticated || !mounted) return;

    final svc = ref.read(vaultUnlockServiceProvider);
    final vaultId = await resolvedVaultUnlockId(widget.record, svc);
    final password = await svc.getBiometricPassword(vaultId);
    if (password == null) {
      if (mounted) {
        AppSnackBar.error(
          context,
          'Biometric data not found. Please re-enable it in Settings.',
        );
      }
      return;
    }
    await _unlockWithPassword(password);
  }

  Future<void> _unlockWithPassword(
    String password, {
    bool startLoading = true,
    bool isManual = true,
  }) async {
    if (startLoading) {
      setState(() => _isUnlocking = true);
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UnlockingProgressScreen(
          vaultName: widget.record.nickname,
          unlockTask: () => _performUnlock(password, isManual: isManual),
          onSuccess: () {
            if (widget.onUnlocked != null) {
              // Called from the lock-vault flow: pop back to the existing
              // HomeScreen and notify it to reset its state.
              Navigator.of(context).pop();
              widget.onUnlocked!();
            } else {
              // Called from the vault-picker launch flow: replace the whole
              // navigation stack with a fresh HomeScreen.
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
                (route) => false,
              );
            }
          },
          onFailure: (msg) {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _isUnlocking = false);
  }

  Future<void> _performUnlock(String password, {bool isManual = true}) async {
    try {
      final repo = ref.read(kdbxRepositoryProvider);
      final databasePath = await resolvedLocalDatabasePath(widget.record);
      final localFile = File(databasePath);
      if (!await localFile.exists()) {
        final r = widget.record;
        if (r.storageType == 'googleDrive' ||
            r.storageType == 'dropbox' ||
            r.storageType == 'oneDrive' ||
            r.storageType == 'webdav') {
          if (r.cloudFileId != null &&
              r.cloudFileId!.isNotEmpty &&
              r.cloudFileName != null &&
              r.cloudFileName!.isNotEmpty) {
            await ensureCloudDatabaseCached(r);
          } else {
            throw const VaultAccessException(
              'The local copy of this cloud vault is missing. Remove it from '
              'your list and add it again from Google Drive or Dropbox.',
            );
          }
        }
      } else if (widget.record.storageType == 'local' &&
          databasePath != widget.record.databasePath) {
        // The resolver healed a stale path (iOS container UUID rotated on
        // rebuild). Persist the current absolute path so saves target it.
        unawaited(
          ref
              .read(databaseRegistryProvider.notifier)
              .updateDatabasePath(widget.record.id, databasePath),
        );
      }
      await CloudSyncService.instance.refreshFromCloud(widget.record);
      final db = await repo.openDatabase(
        databasePath: databasePath,
        password: password.isEmpty ? null : password,
        keyFileBytes: _keyFileBytes,
      );
      ref.read(vaultWriteSchedulerProvider).reset();
      ref.read(activeDatabaseProvider.notifier).state = db;
      ref.read(cachedMasterPasswordProvider.notifier).state = password;
      await applyPostUnlockPreferences(ref, widget.record.id);

      // Refresh the "stay unlocked" token only on a genuine manual unlock, so
      // the 2-week hard cap is measured from real user unlocks. A cold-start
      // auto-unlock (isManual: false) must not reset that clock.
      if (isManual) {
        final svc = ref.read(vaultUnlockServiceProvider);
        final vaultId = await resolvedVaultUnlockId(widget.record, svc);
        unawaited(svc.recordManualUnlock(vaultId, password));
      }

      // Record the last-opened timestamp so this vault sorts by recency.
      unawaited(
        ref
            .read(databaseRegistryProvider.notifier)
            .setLastOpenedAt(widget.record.id),
      );
    } catch (e, st) {
      debugPrint('UNLOCK ERROR: $e\n$st');
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '');
        AppSnackBar.error(
          context,
          msg.isEmpty ? 'Unlock failed. Please try again.' : msg,
        );
      }
      rethrow;
    }
  }

  Future<void> _unlock() async {
    if (!_canUnlock) return;
    final password = _emptyPassword ? '' : _passwordCtrl.text;
    await _unlockWithPassword(password);
  }
}

class _UnlockBackdrop extends StatelessWidget {
  const _UnlockBackdrop();

  @override
  Widget build(BuildContext context) {
    return const Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8FCFD),
              _unlockBackground,
              Color(0xFFE9F4F6),
              Color(0xFFF8F4EA),
            ],
            stops: [0, 0.42, 0.74, 1],
          ),
        ),
      ),
    );
  }
}

class _UnlockVaultHeader extends StatelessWidget {
  const _UnlockVaultHeader({
    required this.topInset,
    required this.onBack,
  });

  final double topInset;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _unlockBackground,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE3EAF0), width: 1),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, topInset + 10, 20, 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/lumenpass-dark.png',
              width: 34,
              height: 34,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const LumenPassWordmark(
                  fontSize: 17,
                  lumenColor: lumenPassInk,
                  passColor: lumenPassBlue,
                  suffix: ' - Your Vaults',
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Your Private, Opensource KeePass Password Manager',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: _unlockMuted,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _HeaderBackButton(onTap: onBack),
        ],
      ),
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Back',
      button: onTap != null,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap != null ? 1 : 0.45,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: Colors.white.withValues(alpha: 0.18),
              highlightColor: Colors.white.withValues(alpha: 0.10),
              onTap: onTap,
              child: const Center(
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CustomPaint(
                    painter: _BackArrowSvgPainter(color: Colors.white),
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

class _BackArrowSvgPainter extends CustomPainter {
  const _BackArrowSvgPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48.0, size.height / 48.0);

    final path = Path()
      ..moveTo(44, 40.836)
      ..cubicTo(39.107, 34.863, 34.762, 31.474, 30.964, 30.668)
      ..cubicTo(27.167, 29.863, 23.552, 29.741, 20.118, 30.303)
      ..lineTo(20.118, 41)
      ..lineTo(4, 23.545)
      ..lineTo(20.118, 7)
      ..lineTo(20.118, 17.167)
      ..cubicTo(26.467, 17.217, 31.864, 19.495, 36.310, 24.000)
      ..cubicTo(40.755, 28.505, 43.319, 34.117, 44.000, 40.836)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackArrowSvgPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _UnlockHero extends StatelessWidget {
  const _UnlockHero({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: _unlockText,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.15,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Enter your master password to decrypt and open this vault.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: _unlockMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _CredentialCard extends StatelessWidget {
  const _CredentialCard({
    required this.vaultName,
    required this.storageType,
    required this.passwordController,
    required this.passwordLabel,
    required this.passwordHint,
    required this.emptyPasswordLabel,
    required this.advancedLabel,
    required this.keyFileLabel,
    required this.chooseKeyFileLabel,
    required this.obscurePassword,
    required this.emptyPassword,
    required this.advanced,
    required this.isUnlocking,
    required this.onToggleObscure,
    required this.onEmptyPasswordChanged,
    required this.onAdvancedChanged,
    required this.onPickKeyFile,
    required this.onClearKeyFile,
    required this.onSubmit,
    this.keyFileName,
  });

  final String vaultName;
  final String storageType;
  final TextEditingController passwordController;
  final String passwordLabel;
  final String passwordHint;
  final String emptyPasswordLabel;
  final String advancedLabel;
  final String keyFileLabel;
  final String chooseKeyFileLabel;
  final String? keyFileName;
  final bool obscurePassword;
  final bool emptyPassword;
  final bool advanced;
  final bool isUnlocking;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool> onEmptyPasswordChanged;
  final ValueChanged<bool> onAdvancedChanged;
  final VoidCallback onPickKeyFile;
  final VoidCallback onClearKeyFile;
  final VoidCallback onSubmit;

  String get _storageLabel => switch (storageType) {
    'googleDrive' => 'Google Drive',
    'dropbox' => 'Dropbox',
    'oneDrive' => 'OneDrive',
    'webdav' => 'WebDAV',
    'sftp' => 'SFTP',
    's3' => 'Amazon S3',
    _ => 'Local',
  };

  @override
  Widget build(BuildContext context) {
    final iconAsset = _unlockVaultStorageIconAsset(storageType);
    final radius = BorderRadius.circular(12);

    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Container(
            width: constraints.maxWidth,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(color: const Color(0xFFE3EAF0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x100A3B48),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: _unlockInk,
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            iconAsset,
                            width: 16,
                            height: 16,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            vaultName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _storageLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PanelLabel(passwordLabel),
                        const SizedBox(height: 10),
                        _PasswordInput(
                          controller: passwordController,
                          hintText: passwordHint,
                          obscureText: obscurePassword,
                          enabled: !emptyPassword && !isUnlocking,
                          onToggleObscure: onToggleObscure,
                          onSubmitted: onSubmit,
                        ),
                        const SizedBox(height: 12),
                        _SwitchRow(
                          title: emptyPasswordLabel,
                          value: emptyPassword,
                          onChanged:
                              isUnlocking ? null : onEmptyPasswordChanged,
                        ),
                        const SizedBox(height: 4),
                        _SwitchRow(
                          title: advancedLabel,
                          value: advanced,
                          onChanged: isUnlocking ? null : onAdvancedChanged,
                        ),
                        if (advanced) ...[
                          const SizedBox(height: 12),
                          _PanelLabel(keyFileLabel),
                          const SizedBox(height: 8),
                          _KeyFileSelector(
                            label: keyFileName ?? chooseKeyFileLabel,
                            hasFile: keyFileName != null,
                            enabled: !isUnlocking,
                            onTap: onPickKeyFile,
                            onClear: onClearKeyFile,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PanelLabel extends StatelessWidget {
  const _PanelLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: _unlockMuted,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0,
      ),
    );
  }
}

class _PasswordInput extends StatelessWidget {
  const _PasswordInput({
    required this.controller,
    required this.hintText,
    required this.obscureText,
    required this.enabled,
    required this.onToggleObscure,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final bool enabled;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled ? 1 : 0.58,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _unlockField,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _unlockSoftBorder),
        ),
        child: Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: _unlockInk.withValues(alpha: 0.58),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                obscureText: obscureText,
                enabled: enabled,
                style: const TextStyle(
                  color: _unlockInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: const TextStyle(
                    color: Color(0xFF879AA2),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => onSubmitted(),
              ),
            ),
            Tooltip(
              message: obscureText
                  ? 'Show master password'
                  : 'Hide master password',
              child: TextButton.icon(
                onPressed: enabled ? onToggleObscure : null,
                style: TextButton.styleFrom(
                  foregroundColor: _unlockInk.withValues(alpha: 0.72),
                  disabledForegroundColor: _unlockInk.withValues(alpha: 0.28),
                  minimumSize: const Size(76, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                icon: Icon(
                  obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                ),
                label: Text(obscureText ? 'Show' : 'Hide'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyFileSelector extends StatelessWidget {
  const _KeyFileSelector({
    required this.label,
    required this.hasFile,
    required this.enabled,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final bool hasFile;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return Opacity(
      opacity: enabled ? 1 : 0.58,
      child: Material(
        color: hasFile ? const Color(0xFFF0F8FA) : const Color(0xFFF7FAFC),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: hasFile
                    ? _unlockInk.withValues(alpha: 0.32)
                    : const Color(0xFFD5E2E8),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: hasFile ? _unlockInk : const Color(0xFFE8F1F4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    hasFile ? Icons.key_rounded : Icons.vpn_key_outlined,
                    size: 17,
                    color: hasFile ? Colors.white : _unlockInk,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _unlockInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasFile
                            ? 'Key file attached · Tap to change'
                            : 'Select a .keyx or .key file',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasFile
                              ? const Color(0xFF1A7A5E)
                              : _unlockMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (hasFile)
                  Semantics(
                    button: true,
                    label: 'Clear key file',
                    child: InkWell(
                      onTap: enabled ? onClear : null,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: _unlockInk.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: _unlockInk,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _unlockInk,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Text(
                      'Browse',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnlockPrimaryButton extends StatelessWidget {
  const _UnlockPrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final showActiveStyle = enabled || isLoading;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isLoading ? 0.78 : (enabled ? 1.0 : 0.42),
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: showActiveStyle ? Colors.black : const Color(0xFF8C9DA5),
          borderRadius: BorderRadius.circular(12),
          boxShadow: showActiveStyle
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 16,
                    spreadRadius: -4,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(12),
            splashColor: Colors.white.withValues(alpha: 0.16),
            highlightColor: Colors.white.withValues(alpha: 0.08),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  else ...[
                    const Icon(
                      Icons.lock_open_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;

    return Opacity(
      opacity: enabled ? 1 : 0.56,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? () => onChanged!(!value) : null,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 38,
            child: Row(
              children: [
                _MiniGlassSwitch(value: value, enabled: enabled),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: value ? _unlockInk : _unlockMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniGlassSwitch extends StatelessWidget {
  const _MiniGlassSwitch({required this.value, required this.enabled});

  final bool value;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: value
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF17697A), _unlockInk],
              )
            : null,
        color: value ? null : const Color(0xFFE3EAEF),
        border: Border.all(
          color: value
              ? Colors.white.withValues(alpha: 0.16)
              : const Color(0xFFD2DEE5),
        ),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFDFEFE),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: enabled ? 0.16 : 0.08),
              blurRadius: 6,
              spreadRadius: -2,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickUnlockRail extends StatelessWidget {
  const _QuickUnlockRail({
    required this.pinEnabled,
    required this.biometricEnabled,
    required this.onPinTap,
    required this.onBiometricTap,
  });

  final bool pinEnabled;
  final bool biometricEnabled;
  final VoidCallback onPinTap;
  final VoidCallback onBiometricTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = (pinEnabled ? 1 : 0) + (biometricEnabled ? 1 : 0);
    final width = itemCount == 1 ? 58.0 : 118.0;

    return GlassSurface(
      height: 54,
      width: width,
      borderRadius: 27,
      tint: Colors.white.withValues(alpha: 0.4),
      borderColor: Colors.white.withValues(alpha: 0.7),
      blurSigma: 12,
      highlightOpacity: 0.22,
      quality: GlassQuality.premium,
      thickness: 34,
      chromaticAberration: 0.18,
      lightIntensity: 0.48,
      saturation: 1.16,
      ambientStrength: 0.76,
      shadowOpacity: 0.08,
      shadowBlurRadius: 22,
      shadowSpreadRadius: -9,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (pinEnabled)
            _MethodButton(
              icon: Icons.dialpad_rounded,
              semanticLabel: 'Unlock with PIN',
              onTap: onPinTap,
            ),
          if (pinEnabled && biometricEnabled) const SizedBox(width: 6),
          if (biometricEnabled)
            _MethodButton(
              icon: Icons.fingerprint_rounded,
              semanticLabel: 'Unlock with biometrics',
              onTap: onBiometricTap,
            ),
        ],
      ),
    );
  }
}

class _MethodButton extends StatelessWidget {
  const _MethodButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: _unlockInk, size: 21),
          ),
        ),
      ),
    );
  }
}

// ── PIN entry sheet ──────────────────────────────────────────────────────────

class _PinEntrySheet extends StatefulWidget {
  const _PinEntrySheet({required this.onSubmit});
  final void Function(String digits) onSubmit;

  @override
  State<_PinEntrySheet> createState() => _PinEntrySheetState();
}

class _PinEntrySheetState extends State<_PinEntrySheet> {
  List<int> _digits = const [];

  void _addDigit(int d) {
    if (_digits.length >= 6) return;
    final updated = <int>[..._digits, d];
    setState(() => _digits = updated);
    if (updated.length == 6) {
      widget.onSubmit(updated.map((x) => '$x').join());
    }
  }

  void _removeDigit() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.sublist(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = (MediaQuery.sizeOf(context).height * 0.68)
        .clamp(474.0, 540.0)
        .toDouble();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return GlassSurface(
              height: sheetHeight,
              width: constraints.maxWidth,
              borderRadius: 30,
              tint: Colors.white.withValues(alpha: 0.5),
              borderColor: Colors.white.withValues(alpha: 0.72),
              blurSigma: 14,
              highlightOpacity: 0.24,
              quality: GlassQuality.premium,
              thickness: 40,
              chromaticAberration: 0.2,
              lightIntensity: 0.5,
              saturation: 1.18,
              ambientStrength: 0.78,
              shadowOpacity: 0.16,
              shadowBlurRadius: 32,
              shadowSpreadRadius: -10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.28),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _unlockInk.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Enter your PIN',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: _unlockInk,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(6, (i) {
                          final filled = i < _digits.length;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              width: filled ? 16 : 13,
                              height: filled ? 16 : 13,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: filled ? _unlockInk : Colors.white,
                                border: Border.all(
                                  color: filled
                                      ? _unlockInk
                                      : _unlockInk.withValues(alpha: 0.22),
                                  width: 1.4,
                                ),
                                boxShadow: filled
                                    ? [
                                        BoxShadow(
                                          color: _unlockInk.withValues(
                                            alpha: 0.18,
                                          ),
                                          blurRadius: 8,
                                          spreadRadius: -2,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final row in <List<int>>[
                              [1, 2, 3],
                              [4, 5, 6],
                              [7, 8, 9],
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: row
                                      .map(
                                        (n) => Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            child: _PinKey(
                                              label: '$n',
                                              onTap: () => _addDigit(n),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            Row(
                              children: [
                                const Expanded(child: SizedBox()),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: _PinKey(
                                      label: '0',
                                      onTap: () => _addDigit(0),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: _PinKey(
                                      icon: Icons.backspace_outlined,
                                      enabled: _digits.isNotEmpty,
                                      onTap: _removeDigit,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: _unlockMuted,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({
    this.label,
    this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: enabled ? 1 : 0.46,
      child: Material(
        color: Colors.white.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.76)),
              boxShadow: [
                BoxShadow(
                  color: _unlockInk.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 22, color: _unlockInk)
                  : Text(
                      label!,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _unlockInk,
                        letterSpacing: 0,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Vault details card, quick switcher & security note ────────────────────────

class _VaultDetailsCard extends StatelessWidget {
  const _VaultDetailsCard({
    required this.record,
    required this.fileSizeBytes,
  });

  final DatabaseRecord record;
  final int? fileSizeBytes;

  Color _storageIconBg(String storageType) => switch (storageType) {
    'googleDrive' => const Color(0xFFF0F4FF),
    'dropbox' => const Color(0xFFEFF6FF),
    'oneDrive' => const Color(0xFFE8F4FD),
    'webdav' => const Color(0xFFEFF3F8),
    'sftp' => const Color(0xFFEFF3F8),
    's3' => const Color(0xFFFFF6E8),
    _ => const Color(0xFFF3F4F6),
  };

  String get _fileName {
    final cloudName = record.cloudFileName?.trim();
    if (cloudName != null && cloudName.isNotEmpty) return cloudName;
    final parts = record.databasePath.split(RegExp(r'[/\\]'));
    return parts.isNotEmpty ? parts.last : record.databasePath;
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatLastOpened(DateTime? dt) {
    if (dt == null) return 'First time opening';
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
    final local = dt.toLocal();
    final m = months[local.month - 1];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final min = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$m ${local.day}, ${local.year} · $hour12:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final fileValue = fileSizeBytes != null
        ? '$_fileName · ${_formatBytes(fileSizeBytes!)}'
        : _fileName;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: const Color(0xFFE3EAF0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100A3B48),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F8),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE3EAF0), width: 1),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: _unlockMuted,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Vault Details',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _unlockInk,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.description_outlined,
                    label: 'File',
                    value: fileValue,
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    icon: Icons.cloud_outlined,
                    label: 'Storage',
                    value: _unlockVaultStorageLabel(record.storageType),
                    valueLeading: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _storageIconBg(record.storageType),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Image.asset(
                        _unlockVaultStorageIconAsset(record.storageType),
                        width: 14,
                        height: 14,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    icon: Icons.schedule_rounded,
                    label: 'Last Opened',
                    value: _formatLastOpened(record.lastOpenedAt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueLeading,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? valueLeading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: _unlockMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _unlockMuted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (valueLeading != null) ...[
                valueLeading!,
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _unlockText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZeroKnowledgeNote extends StatelessWidget {
  const _ZeroKnowledgeNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3EAF0)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: 16,
            color: _unlockMuted,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Decrypted locally on your device. Your master password is never stored or transmitted.',
              style: TextStyle(
                fontSize: 11.5,
                color: _unlockMuted,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
