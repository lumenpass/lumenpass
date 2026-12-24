import 'dart:async';

import 'package:flutter/material.dart';

import 'lumen_brand_chrome.dart';

enum SnackBarVariant { success, error, info }

abstract final class AppSnackBar {
  static const _defaultDuration = Duration(seconds: 3);
  static const _defaultDelay = Duration(seconds: 1);

  static OverlayEntry? _activeEntry;
  static Timer? _activeTimer;
  static Timer? _pendingShowTimer;

  static void show(
    BuildContext context,
    String message, {
    SnackBarVariant variant = SnackBarVariant.info,
    Duration duration = _defaultDuration,
    Duration delay = _defaultDelay,
    IconData? icon,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) {
    final overlay =
        Navigator.maybeOf(context, rootNavigator: true)?.overlay ??
        Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    showOnOverlay(
      overlay,
      message,
      variant: variant,
      duration: duration,
      delay: delay,
      icon: icon,
      backgroundColor: backgroundColor,
      onTap: onTap,
    );
  }

  static void showOnOverlay(
    OverlayState overlay,
    String message, {
    SnackBarVariant variant = SnackBarVariant.info,
    Duration duration = _defaultDuration,
    Duration delay = _defaultDelay,
    IconData? icon,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) {
    final media = MediaQuery.maybeOf(overlay.context);
    final viewInsetsBottom = media?.viewInsets.bottom ?? 0;
    final safeBottom = media?.padding.bottom ?? 0;
    final bottomOffset = viewInsetsBottom > 0
        ? viewInsetsBottom + 12
        : safeBottom + 60;
    final style = _resolveStyle(
      variant,
      icon: icon,
      backgroundColor: backgroundColor,
    );

    dismissCurrent();

    late final OverlayEntry entry;
    final entranceKey = GlobalKey<_ToastEntranceState>();
    var isDismissing = false;

    void removeEntry() {
      _activeTimer?.cancel();
      _activeTimer = null;
      if (_activeEntry == entry) {
        _activeEntry = null;
      }
      if (entry.mounted) {
        entry.remove();
      }
    }

    Future<void> dismiss() async {
      if (isDismissing) return;
      isDismissing = true;
      _activeTimer?.cancel();
      _activeTimer = null;
      final state = entranceKey.currentState;
      if (state != null) {
        await state.reverse();
      }
      removeEntry();
    }

    entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: bottomOffset,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: _ToastEntrance(
            key: entranceKey,
            child: _ToastBanner(
              message: message,
              backgroundColor: style.backgroundColor,
              iconBackgroundColor: style.iconBackgroundColor,
              borderColor: style.borderColor,
              accentColor: style.accentColor,
              icon: style.icon,
              onDismiss: dismiss,
              onTap: onTap == null
                  ? null
                  : () {
                      dismiss();
                      onTap();
                    },
            ),
          ),
        ),
      ),
    );

    void insertNow() {
      if (!overlay.mounted) return;
      overlay.insert(entry);
      _activeEntry = entry;
      _activeTimer = Timer(duration, dismiss);
    }

    if (delay <= Duration.zero) {
      insertNow();
    } else {
      _pendingShowTimer = Timer(delay, () {
        _pendingShowTimer = null;
        insertNow();
      });
    }
  }

  static void dismissCurrent() {
    _pendingShowTimer?.cancel();
    _pendingShowTimer = null;
    _activeTimer?.cancel();
    _activeTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static _ToastStyle _resolveStyle(
    SnackBarVariant variant, {
    IconData? icon,
    Color? backgroundColor,
  }) {
    final defaults = switch (variant) {
      SnackBarVariant.success => const _ToastStyle(
        iconBackgroundColor: Color(0xFFECFDF3),
        borderColor: Color(0xFFBBF7D0),
        accentColor: Color(0xFF15803D),
        icon: Icons.check_circle_rounded,
      ),
      SnackBarVariant.error => const _ToastStyle(
        iconBackgroundColor: Color(0xFFFEF2F2),
        borderColor: Color(0xFFFECACA),
        accentColor: Color(0xFFB91C1C),
        icon: Icons.error_rounded,
      ),
      SnackBarVariant.info => const _ToastStyle(
        iconBackgroundColor: Color(0xFFFFF3E6),
        borderColor: Color(0xFFFED7AA),
        accentColor: Color(0xFFEA580C),
        icon: Icons.info_rounded,
      ),
    };
    return _ToastStyle(
      backgroundColor: backgroundColor,
      iconBackgroundColor: defaults.iconBackgroundColor,
      borderColor: defaults.borderColor,
      accentColor: backgroundColor ?? defaults.accentColor,
      icon: icon ?? defaults.icon,
    );
  }

  static void success(
    BuildContext context,
    String message, {
    Duration duration = _defaultDuration,
  }) => show(
    context,
    message,
    variant: SnackBarVariant.success,
    duration: duration,
  );

  static void error(
    BuildContext context,
    String message, {
    Duration duration = _defaultDuration,
  }) => show(
    context,
    message,
    variant: SnackBarVariant.error,
    duration: duration,
  );

  static void info(
    BuildContext context,
    String message, {
    Duration duration = _defaultDuration,
    VoidCallback? onTap,
  }) =>
      show(
        context,
        message,
        variant: SnackBarVariant.info,
        duration: duration,
        onTap: onTap,
      );
}

class _ToastStyle {
  const _ToastStyle({
    this.backgroundColor,
    required this.iconBackgroundColor,
    required this.borderColor,
    required this.accentColor,
    required this.icon,
  });

  final Color? backgroundColor;
  final Color iconBackgroundColor;
  final Color borderColor;
  final Color accentColor;
  final IconData icon;
}

class _ToastEntrance extends StatefulWidget {
  const _ToastEntrance({super.key, required this.child});

  final Widget child;

  @override
  State<_ToastEntrance> createState() => _ToastEntranceState();
}

class _ToastEntranceState extends State<_ToastEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 220),
  );

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  // Enters right -> left (1.0 -> 0.0); reverses left -> right (0.0 -> 1.0).
  late final Animation<Offset> _offset =
      Tween<Offset>(begin: const Offset(1.0, 0), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        ),
      );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  Future<void> reverse() async {
    if (!mounted) return;
    await _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

class _ToastBanner extends StatelessWidget {
  const _ToastBanner({
    required this.message,
    this.backgroundColor,
    required this.iconBackgroundColor,
    required this.borderColor,
    required this.accentColor,
    required this.icon,
    required this.onDismiss,
    this.onTap,
  });

  final String message;
  final Color? backgroundColor;
  final Color iconBackgroundColor;
  final Color borderColor;
  final Color accentColor;
  final IconData icon;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final useCustomDarkBg = backgroundColor != null;
    final textColor = useCustomDarkBg ? Colors.white : lumenBrandInk;
    final closeColor = useCustomDarkBg ? Colors.white : lumenBrandMuted;
    final radius = BorderRadius.circular(22);

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: useCustomDarkBg ? Colors.white : iconBackgroundColor,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: accentColor, size: 15),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: textColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: useCustomDarkBg ? backgroundColor : null,
        gradient: useCustomDarkBg ? null : lumenBrandSurfaceGradient,
        borderRadius: radius,
        border: useCustomDarkBg
            ? null
            : Border.all(color: borderColor, width: 0.9),
        boxShadow: useCustomDarkBg
            ? const [
                BoxShadow(
                  color: Color(0x2E000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ]
            : lumenBrandFooterShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            if (!useCustomDarkBg)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.72),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.52],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: onTap == null
                        ? body
                        : GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onTap,
                            child: body,
                          ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: onDismiss,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(
                        Icons.close_rounded,
                        color: closeColor,
                        size: 16,
                      ),
                    ),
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
