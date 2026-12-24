import 'dart:math' as math;

import 'package:flutter/material.dart';

class FloatingGlassToolbarAction {
  const FloatingGlassToolbarAction({
    required this.semanticLabel,
    required this.icon,
    required this.onTap,
    this.closeTrayOnTap = true,
    this.key,
  });

  final Key? key;
  final String semanticLabel;
  final Widget icon;
  final VoidCallback onTap;
  final bool closeTrayOnTap;
}

/// Floating search/add controls.
///
/// It starts as a single compact action button. Tapping it reveals Search and
/// Add controls, and tapping Search expands the search field leftward.
class FloatingGlassSearchToolbar extends StatefulWidget {
  const FloatingGlassSearchToolbar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onAdd,
    this.actions = const [],
    this.onSearchTap,
    this.searchKey,
    this.addKey,
    this.isLoading = false,
    this.addSemanticLabel = 'Add',
    this.height = 42,
    this.circleDiameter,
    this.initiallyExpanded = false,
    this.forceActionButtonsVisible = false,
    this.showTrayToggle = true,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onAdd;
  final List<FloatingGlassToolbarAction> actions;
  final VoidCallback? onSearchTap;
  final GlobalKey? searchKey;
  final GlobalKey? addKey;
  final bool isLoading;
  final String addSemanticLabel;
  final double height;

  /// Visual diameter of solid buttons, whose tap targets stay [height] square.
  final double? circleDiameter;
  final bool initiallyExpanded;
  final bool forceActionButtonsVisible;
  final bool showTrayToggle;

  @override
  State<FloatingGlassSearchToolbar> createState() =>
      _FloatingGlassSearchToolbarState();
}

class _FloatingGlassSearchToolbarState
    extends State<FloatingGlassSearchToolbar> {
  static const _gap = 10.0;
  static const _animationDuration = Duration(milliseconds: 320);
  static const _animationCurve = Curves.easeOutCubic;

  late bool _isTrayOpen;
  late bool _isSearchExpanded;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    final hasText = widget.controller.text.trim().isNotEmpty;
    _isTrayOpen = widget.initiallyExpanded || hasText;
    _isSearchExpanded = hasText;
    _focusNode = FocusNode();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant FloatingGlassSearchToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
      if (widget.controller.text.trim().isNotEmpty && !_isSearchExpanded) {
        _isTrayOpen = true;
        _isSearchExpanded = true;
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText && (!_isTrayOpen || !_isSearchExpanded)) {
      setState(() {
        _isTrayOpen = true;
        _isSearchExpanded = true;
      });
    }
  }

  void _toggleTray() {
    if (_isTrayOpen) {
      _closeTray();
      return;
    }

    setState(() => _isTrayOpen = true);
  }

  void _closeTray() {
    _focusNode.unfocus();
    setState(() {
      _isTrayOpen = false;
      _isSearchExpanded = false;
    });
  }

  void _toggleSearch() {
    if (!_isTrayOpen) {
      setState(() => _isTrayOpen = true);
    }
    if (_isSearchExpanded) {
      if (widget.controller.text.trim().isEmpty) {
        _focusNode.unfocus();
        setState(() => _isSearchExpanded = false);
        return;
      }
      _focusNode.requestFocus();
      return;
    }

    setState(() => _isSearchExpanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  void _handleSearchTap() {
    final onSearchTap = widget.onSearchTap;
    if (onSearchTap == null) {
      _toggleSearch();
      return;
    }

    _closeTray();
    onSearchTap();
  }

  void _runAction(FloatingGlassToolbarAction action) {
    if (action.closeTrayOnTap) {
      _closeTray();
    }
    action.onTap();
  }

  void _clearSearch() {
    if (widget.controller.text.isEmpty) {
      return;
    }

    widget.controller.clear();
    widget.onChanged('');
    _focusNode.requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showSearchField =
            !widget.forceActionButtonsVisible &&
            _isSearchExpanded &&
            (widget.showTrayToggle ? _isTrayOpen : true);
        final showActionButtons =
            widget.forceActionButtonsVisible ||
            (widget.showTrayToggle
                ? (_isTrayOpen && !_isSearchExpanded)
                : !_isSearchExpanded);
        final trayOpen = widget.forceActionButtonsVisible || _isTrayOpen;
        final fieldWidth = math.max(
          0.0,
          constraints.maxWidth -
              (widget.height *
                  (showSearchField || !widget.showTrayToggle ? 1 : 3)) -
              (_gap * (showSearchField || !widget.showTrayToggle ? 1 : 3)),
        );

        const iconColor = Color(0xFF0A3B48);
        final compact = widget.circleDiameter != null || widget.height <= 44;
        final buttonGap = widget.circleDiameter == null
            ? _gap
            : math.max(0.0, _gap - (widget.height - widget.circleDiameter!));

        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.onSearchTap == null) ...[
              AnimatedContainer(
                duration: _animationDuration,
                curve: _animationCurve,
                width: showSearchField ? fieldWidth : 0,
                height: widget.height,
                child: IgnorePointer(
                  ignoring: !showSearchField,
                  child: ClipRect(
                    clipper: _SearchFieldShadowClipper(
                      fullWidth: fieldWidth,
                      shadowBleed: 18,
                    ),
                    child: OverflowBox(
                      alignment: Alignment.centerRight,
                      minWidth: fieldWidth,
                      maxWidth: fieldWidth,
                      minHeight: widget.height,
                      maxHeight: widget.height,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: showSearchField ? 1 : 0,
                        child: SizedBox(
                          width: fieldWidth,
                          child: _buildSearchField(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: _animationDuration,
                curve: _animationCurve,
                width: showSearchField ? _gap : 0,
              ),
            ],
            AnimatedSize(
              duration: _animationDuration,
              curve: _animationCurve,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showActionButtons) ...[
                    // The search button is only rendered when the parent does
                    // NOT wire it to an external destination. When [onSearchTap]
                    // is set (e.g. the home screen, which now exposes search via
                    // the bottom bar), the local search button is hidden to
                    // avoid two redundant entry points.
                    if (widget.onSearchTap == null)
                      _buildCircleButton(
                        key: widget.searchKey,
                        semanticLabel: 'Search',
                        icon: widget.isLoading
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    iconColor,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.search_rounded,
                                size: compact ? 19 : 25,
                                color: iconColor,
                              ),
                        onTap: _handleSearchTap,
                      ),
                    if (widget.onSearchTap == null)
                      SizedBox(width: buttonGap),
                    _buildCircleButton(
                      key: widget.addKey,
                      semanticLabel: widget.addSemanticLabel,
                      icon: Icon(
                        Icons.add_rounded,
                        size: compact ? 22 : 30,
                        color: iconColor,
                      ),
                      onTap: widget.onAdd,
                    ),
                    for (final action in widget.actions) ...[
                      SizedBox(width: buttonGap),
                      _buildCircleButton(
                        key: action.key,
                        semanticLabel: action.semanticLabel,
                        icon: action.icon,
                        onTap: () => _runAction(action),
                      ),
                    ],
                    if (widget.showTrayToggle) SizedBox(width: buttonGap),
                  ],
                  if (widget.showTrayToggle)
                    _buildCircleButton(
                      key: null,
                      semanticLabel: trayOpen ? 'Close' : 'Open actions',
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: Icon(
                          trayOpen
                              ? Icons.close_rounded
                              : Icons.view_list_rounded,
                          key: ValueKey<bool>(trayOpen),
                          size: compact ? 20 : 28,
                          color: iconColor,
                        ),
                      ),
                      onTap: widget.forceActionButtonsVisible
                          ? null
                          : _toggleTray,
                    )
                  else if (showSearchField)
                    _buildCircleButton(
                      key: null,
                      semanticLabel: 'Close search',
                      icon: Icon(
                        Icons.close_rounded,
                        size: compact ? 18 : 26,
                        color: iconColor,
                      ),
                      onTap: _closeTray,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final hasText = widget.controller.text.trim().isNotEmpty;
    const foregroundColor = Color(0xFF0A3B48);
    const hintColor = Color(0xFF6B858D);
    final fieldContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              readOnly: widget.isLoading,
              showCursor: !widget.isLoading,
              cursorColor: foregroundColor,
              style: const TextStyle(
                color: foregroundColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  color: hintColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (widget.isLoading) ...[
            const SizedBox(width: 8),
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
              ),
            ),
          ] else if (hasText) ...[
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Clear search',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _clearSearch,
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 17, color: hintColor),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final radius = BorderRadius.circular(widget.height / 2);
    return DecoratedBox(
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
        borderRadius: radius,
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.13),
          width: 0.8,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x1E000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: widget.height,
          child: Center(child: fieldContent),
        ),
      ),
    );
  }

  Widget _buildGlassCircleSurface(double size) {
    return Container(
      width: size,
      height: size,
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
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x20000000),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle top glass reflection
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
            // Delicate diagonal mirror glint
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
    );
  }

  Widget _buildCircleButton({
    required Key? key,
    required String semanticLabel,
    required Widget icon,
    required VoidCallback? onTap,
  }) {
    final diameter = widget.circleDiameter;
    if (diameter != null) {
      return Semantics(
        key: key,
        container: true,
        button: true,
        enabled: onTap != null,
        label: semanticLabel,
        child: SizedBox.square(
          dimension: widget.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(child: _buildGlassCircleSurface(diameter)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  splashColor: Colors.black.withValues(alpha: 0.08),
                  highlightColor: Colors.black.withValues(alpha: 0.04),
                  onTap: onTap,
                  child: Center(
                    child: IconTheme.merge(
                      data: const IconThemeData(color: Color(0xFF0A3B48)),
                      child: icon,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildGlassCircleSurface(widget.height),
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                splashColor: Colors.black.withValues(alpha: 0.08),
                highlightColor: Colors.black.withValues(alpha: 0.04),
                onTap: onTap,
                child: Center(
                  child: IconTheme.merge(
                    data: const IconThemeData(color: Color(0xFF0A3B48)),
                    child: icon,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return key != null ? KeyedSubtree(key: key, child: button) : button;
  }
}

class _SearchFieldShadowClipper extends CustomClipper<Rect> {
  const _SearchFieldShadowClipper({
    required this.fullWidth,
    required this.shadowBleed,
  });

  final double fullWidth;
  final double shadowBleed;

  @override
  Rect getClip(Size size) {
    if (size.width <= 0.5) return Rect.zero;
    final expanded = size.width >= fullWidth - 1.0;
    return Rect.fromLTRB(
      expanded ? -shadowBleed : 0,
      -shadowBleed,
      expanded ? size.width + shadowBleed : size.width,
      size.height + shadowBleed,
    );
  }

  @override
  bool shouldReclip(covariant _SearchFieldShadowClipper oldClipper) =>
      oldClipper.fullWidth != fullWidth ||
      oldClipper.shadowBleed != shadowBleed;
}
