import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/app_runtime_info.dart';
import '../../../core/services/vault_auto_sync_controller.dart';
import '../../../core/ui/app_snack_bar.dart';
import '../../../core/ui/app_svg_icons.dart';
import '../../../core/ui/lumen_brand_chrome.dart';
import 'vault_settings_modal.dart';

const Color _kInk = Color(0xFF0A3B48);
const Color _kText = Color(0xFF163640);
const Color _kMuted = Color(0xFF6B858D);
const Color _kBorder = Color(0xFFE3EAF0);
const _kProfileButtonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(6)),
);

const double _kFloatingBottomNavClearance = 170;

const String _kAppName = 'LumenPass';
const String _kSupportEmail = 'staff@lumenpass.app';
const String _kWebsiteUrl = 'https://www.lumenpass.app';
const String _kTermsUrl = 'https://lumenpass.app/terms';
const String _kPrivacyUrl = 'https://lumenpass.app/policy';
const String _kSourceCodeUrl = 'https://github.com/lumenpass/lumenpass';
const String _kLicenseUrl = 'https://www.apache.org/licenses/LICENSE-2.0';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({
    super.key,
    required this.headerContentTopPadding,
    required this.onDeleteVault,
  });

  final double headerContentTopPadding;
  final VoidCallback onDeleteVault;

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  AppRuntimeInfo? _runtimeInfo;

  @override
  void initState() {
    super.initState();
    _loadRuntimeInfo();
  }

  Future<void> _loadRuntimeInfo() async {
    final info = await AppRuntimeInfoService.load();
    if (!mounted) return;
    setState(() => _runtimeInfo = info);
  }

  void _openSettings() => showVaultSettingsModal(context);

  Future<void> _openSupportEmail() async {
    await _openUrl(
      Uri(
        scheme: 'mailto',
        path: _kSupportEmail,
        queryParameters: {'subject': 'LumenPass Support'},
      ),
      fallback: 'Could not open your email app.',
    );
  }

  Future<void> _openWebsite() async {
    await _openUrl(
      Uri.parse(_kWebsiteUrl),
      fallback: 'Could not open website.',
    );
  }

  Future<void> _openUrl(Uri uri, {required String fallback}) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _toast(fallback);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppSnackBar.info(context, message);
  }

  Future<void> _refreshVaultData() async {
    await ref.read(vaultAutoSyncControllerProvider.notifier).sync();
    final syncState = ref.read(vaultAutoSyncControllerProvider);
    if (syncState.hasError && mounted) {
      AppSnackBar.error(
        context,
        'Sync failed: ${syncState.error ?? 'unknown error'}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding =
        (bottomInset > 12 ? bottomInset + 12 : 24.0) +
        _kFloatingBottomNavClearance;
    final version = _runtimeInfo?.version.isNotEmpty == true
        ? _runtimeInfo!.version
        : '—';
    final build = _runtimeInfo?.buildNumber.isNotEmpty == true
        ? _runtimeInfo!.buildNumber
        : '—';

    return RefreshIndicator(
      onRefresh: _refreshVaultData,
      edgeOffset: widget.headerContentTopPadding,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          widget.headerContentTopPadding,
          20,
          bottomPadding,
        ),
        children: [
          _ProfileSection(
            title: 'Vault',
            rows: [
              _ProfileRow(
                icon: const MenuSettingsSvgIcon(),
                title: 'Settings',
                subtitle: 'Manage preferences and security',
                onTap: _openSettings,
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              ),
              const _VaultSyncStatusRow(),
            ],
          ),
          const SizedBox(height: 12),
          _ProfileSection(
            title: 'Help & About',
            rows: [
              _ProfileRow(
                icon: const _ProfileAssetIcon('email_support'),
                title: 'Email support',
                subtitle: _kSupportEmail,
                onTap: _openSupportEmail,
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
              _ProfileRow(
                icon: const _ProfileAssetIcon('website'),
                title: 'Visit website',
                subtitle: _kWebsiteUrl,
                onTap: _openWebsite,
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
              _ProfileRow(
                icon: const _ProfileAssetIcon('legal_document'),
                title: 'Terms and Conditions',
                subtitle: _kTermsUrl,
                onTap: () => _openUrl(
                  Uri.parse(_kTermsUrl),
                  fallback: 'Could not open Terms and Conditions.',
                ),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
              _ProfileRow(
                icon: const _ProfileAssetIcon('legal_document'),
                title: 'Privacy Policy',
                subtitle: _kPrivacyUrl,
                onTap: () => _openUrl(
                  Uri.parse(_kPrivacyUrl),
                  fallback: 'Could not open Privacy Policy.',
                ),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
              _ProfileRow(
                icon: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/images/lumenpass-dark.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.cover,
                  ),
                ),
                title: _kAppName,
                subtitle:
                    'Version $version ($build)\n© ${DateTime.now().year} $_kAppName',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ProfileSection(
            title: 'Open Source',
            rows: [
              _ProfileRow(
                icon: const _ProfileAssetIcon('github'),
                title: 'Source code',
                subtitle: _kSourceCodeUrl,
                onTap: () => _openUrl(
                  Uri.parse(_kSourceCodeUrl),
                  fallback: 'Could not open the source repository.',
                ),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
              _ProfileRow(
                icon: const Icon(Icons.description_outlined),
                title: 'Source code license',
                subtitle: 'Apache License 2.0',
                onTap: () => _openUrl(
                  Uri.parse(_kLicenseUrl),
                  fallback: 'Could not open the license.',
                ),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: widget.onDeleteVault,
            style: OutlinedButton.styleFrom(
              foregroundColor: errorColor,
              side: BorderSide(color: errorColor.withValues(alpha: 0.35)),
              shape: _kProfileButtonShape,
            ),
            icon: const VaultMenuDeleteSvgIcon(size: 20),
            label: const Text('Delete this vault'),
          ),
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(8));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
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
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: _kBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LumenCardHeader(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              pattern: switch (title) {
                'Help & About' => LumenCardHeaderPattern.mesh,
                'Open Source' => LumenCardHeaderPattern.rings,
                _ => LumenCardHeaderPattern.prism,
              },
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: lumenBrandInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (var index = 0; index < rows.length; index++) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  indent: 60,
                  endIndent: 16,
                  color: _kBorder,
                ),
              rows[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileAssetIcon extends StatelessWidget {
  const _ProfileAssetIcon(this.filename);

  final String filename;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/$filename.svg',
      width: 22,
      height: 22,
      excludeFromSemantics: true,
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitleColor = _kMuted,
    this.onTap,
    this.trailing,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minTileHeight: 60,
      minVerticalPadding: 6,
      horizontalTitleGap: 12,
      minLeadingWidth: 32,
      leading: SizedBox.square(
        dimension: 32,
        child: Center(
          child: IconTheme.merge(
            data: const IconThemeData(size: 17, color: _kInk),
            child: icon,
          ),
        ),
      ),
      title: Text(
        title,
        style: textTheme.titleSmall?.copyWith(
          color: _kText,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: textTheme.bodySmall?.copyWith(color: subtitleColor),
      ),
      onTap: onTap,
      trailing: trailing,
      iconColor: _kMuted,
    );
  }
}

class _VaultSyncStatusRow extends ConsumerStatefulWidget {
  const _VaultSyncStatusRow();

  @override
  ConsumerState<_VaultSyncStatusRow> createState() =>
      _VaultSyncStatusRowState();
}

class _VaultSyncStatusRowState extends ConsumerState<_VaultSyncStatusRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _spin.dispose();
    super.dispose();
  }

  void _syncSpinner(VaultSyncState state) {
    if (state.isSyncing) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      if (_spin.isAnimating) {
        _spin.stop();
        _spin.value = 0;
      }
    }
  }

  Future<void> _onPressed() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(vaultAutoSyncControllerProvider.notifier);
    await controller.sync();
    if (!mounted) return;
    final state = ref.read(vaultAutoSyncControllerProvider);
    if (state.hasError && messenger != null) {
      AppSnackBar.error(
        context,
        'Sync failed: ${state.error ?? 'unknown error'}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaultAutoSyncControllerProvider);
    _syncSpinner(state);

    final disabled = state.isSyncing;
    final label = state.isSyncing
        ? 'Syncing…'
        : (state.hasError
              ? 'Sync failed — tap to retry'
              : formatLastSync(state.lastSyncAt));
    final labelColor = state.hasError ? const Color(0xFFEF4444) : _kMuted;

    return _ProfileRow(
      icon: const _ProfileAssetIcon('sync_status'),
      title: 'Sync status',
      subtitle: label,
      subtitleColor: labelColor,
      trailing: IconButton(
        tooltip: state.hasError ? 'Retry sync' : 'Sync now',
        onPressed: disabled ? null : _onPressed,
        color: _kInk,
        style: IconButton.styleFrom(shape: _kProfileButtonShape),
        icon: RotationTransition(
          turns: _spin,
          child: const Icon(Icons.refresh_rounded, size: 18),
        ),
      ),
    );
  }
}
