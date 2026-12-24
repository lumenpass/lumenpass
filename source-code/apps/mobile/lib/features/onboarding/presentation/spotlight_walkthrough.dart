import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/ui/lumen_brand_chrome.dart';

class SpotlightWalkthroughStep {
  const SpotlightWalkthroughStep({
    required this.key,
    required this.title,
    this.message,
    this.borderRadius = 18,
  });

  final GlobalKey key;
  final String title;
  final String? message;
  final double borderRadius;
}

class SpotlightWalkthroughOverlay extends StatefulWidget {
  const SpotlightWalkthroughOverlay({
    super.key,
    required this.steps,
    required this.initialIndex,
    required this.onStepChanged,
    required this.onFinish,
    required this.onSkip,
  });

  final List<SpotlightWalkthroughStep> steps;
  final int initialIndex;
  final ValueChanged<int> onStepChanged;
  final VoidCallback onFinish;
  final VoidCallback onSkip;

  @override
  State<SpotlightWalkthroughOverlay> createState() =>
      _SpotlightWalkthroughOverlayState();
}

class _SpotlightWalkthroughOverlayState
    extends State<SpotlightWalkthroughOverlay>
    with WidgetsBindingObserver {
  late int _index;
  int _direction = 1;
  Rect? _targetRect;
  bool _isClosing = false;
  bool _overlayVisible = true;

  SpotlightWalkthroughStep get _step => widget.steps[_index];

  @override
  void initState() {
    super.initState();
    _overlayVisible = false;
    WidgetsBinding.instance.addObserver(this);
    _index = widget.initialIndex.clamp(0, widget.steps.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _measure();
      if (mounted && !_isClosing) {
        setState(() => _overlayVisible = true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant SpotlightWalkthroughOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _measure() async {
    if (!mounted) return;
    final context = _step.key.currentContext;
    if (context == null) return;

    await Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(this.context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.42,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );

    if (!mounted) return;
    final renderObject = _step.key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return;
    final offset = renderObject.localToGlobal(Offset.zero);
    setState(() {
      _targetRect = offset & renderObject.size;
      if (!_isClosing) _overlayVisible = true;
    });
  }

  Future<void> _dismissWith(VoidCallback callback) async {
    if (_isClosing) return;
    _isClosing = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      setState(() => _overlayVisible = false);
      await Future<void>.delayed(const Duration(milliseconds: 190));
    }
    if (mounted) {
      callback();
    }
  }

  void _next() {
    if (_isClosing) return;
    if (_index >= widget.steps.length - 1) {
      _dismissWith(widget.onFinish);
      return;
    }
    setState(() {
      _direction = 1;
      _index += 1;
    });
    widget.onStepChanged(_index);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _back() {
    if (_isClosing || _index == 0) return;
    setState(() {
      _direction = -1;
      _index -= 1;
    });
    widget.onStepChanged(_index);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _skip() => _dismissWith(widget.onSkip);

  @override
  Widget build(BuildContext context) {
    final target = _targetRect;
    if (target == null || widget.steps.isEmpty) {
      return const SizedBox.expand();
    }

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 380);
    const curve = Curves.easeInOutCubic;
    final screenSize = MediaQuery.sizeOf(context);
    final rawSpotlight = target.inflate(5);
    final spotlightRect = Rect.fromLTRB(
      rawSpotlight.left.clamp(0.0, screenSize.width),
      rawSpotlight.top.clamp(0.0, screenSize.height),
      rawSpotlight.right.clamp(0.0, screenSize.width),
      rawSpotlight.bottom.clamp(0.0, screenSize.height),
    );
    final effectiveRadius = _step.borderRadius >= 100
        ? math.min(spotlightRect.width, spotlightRect.height) / 2
        : _step.borderRadius + 4;

    return AnimatedOpacity(
      opacity: _isClosing ? 0.0 : (_overlayVisible ? 1.0 : 0.0),
      duration: _isClosing
          ? const Duration(milliseconds: 180)
          : const Duration(milliseconds: 220),
      curve: _isClosing ? Curves.easeInCubic : Curves.easeOutCubic,
      child: Semantics(
        label:
            'Walkthrough step ${_index + 1} of ${widget.steps.length}. ${_step.title}',
        explicitChildNodes: true,
        child: Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<Rect?>(
                  tween: RectTween(end: spotlightRect),
                  duration: duration,
                  curve: curve,
                  builder: (context, rect, _) {
                    return TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: effectiveRadius),
                      duration: duration,
                      curve: curve,
                      builder: (context, radius, _) {
                        return CustomPaint(
                          painter: _SpotlightPainter(
                            target: rect ?? spotlightRect,
                            borderRadius: radius,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              _TooltipCard(
                target: spotlightRect,
                step: _step,
                index: _index,
                direction: _direction,
                count: widget.steps.length,
                duration: duration,
                curve: curve,
                onBack: _index == 0 ? null : _back,
                onNext: _next,
                onSkip: _skip,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TooltipCard extends StatefulWidget {
  const _TooltipCard({
    required this.target,
    required this.step,
    required this.index,
    required this.direction,
    required this.count,
    required this.duration,
    required this.curve,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
  });

  final Rect target;
  final SpotlightWalkthroughStep step;
  final int index;
  final int direction;
  final int count;
  final Duration duration;
  final Curve curve;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  State<_TooltipCard> createState() => _TooltipCardState();
}

class _TooltipCardState extends State<_TooltipCard> {
  final GlobalKey _cardBoxKey = GlobalKey();
  double _measuredCardHeight = 164.0;

  @override
  void initState() {
    super.initState();
    _scheduleHeightMeasure();
  }

  @override
  void didUpdateWidget(covariant _TooltipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.step.title != widget.step.title ||
        oldWidget.step.message != widget.step.message) {
      _scheduleHeightMeasure();
    }
  }

  void _scheduleHeightMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _cardBoxKey.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        final h = box.size.height;
        if ((h - _measuredCardHeight).abs() > 0.5) {
          setState(() => _measuredCardHeight = h);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final cardWidth = math.min(296.0, size.width - 32.0);
    const margin = 16.0;
    const arrowHeight = 38.0;
    const targetGap = 8.0;

    final spaceBelow = size.height - padding.bottom - widget.target.bottom;
    final spaceAbove = widget.target.top - padding.top;
    final showAbove = spaceBelow < 236 && spaceAbove > spaceBelow;

    final left = (widget.target.center.dx - cardWidth / 2).clamp(
      margin,
      size.width - cardWidth - margin,
    );
    final rawTop = showAbove
        ? widget.target.top - targetGap - arrowHeight - _measuredCardHeight
        : widget.target.bottom + targetGap;
    final clampedTop = rawTop.clamp(
      padding.top + margin,
      size.height - padding.bottom - _measuredCardHeight - arrowHeight - margin,
    );
    final tipX = (widget.target.center.dx - left).clamp(24.0, cardWidth - 24.0);
    final isLast = widget.index == widget.count - 1;
    final slideSign = widget.direction >= 0 ? 1.0 : -1.0;

    final cardContent = Container(
      key: _cardBoxKey,
      decoration: BoxDecoration(
        gradient: lumenBrandSurfaceGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8D8D8), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3D000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: CustomPaint(
          painter: const LumenCardHeaderVectorPainter(
            pattern: LumenCardHeaderPattern.rings,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F1F1),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Text(
                          '${widget.index + 1} / ${widget.count}',
                          key: ValueKey(widget.index),
                          style: const TextStyle(
                            color: lumenBrandInk,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _WalkthroughGlassActionButton(
                      label: 'Skip',
                      isPrimary: false,
                      height: 27,
                      borderRadius: 999,
                      horizontalPadding: 11,
                      fontSize: 11.5,
                      onPressed: widget.onSkip,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key == ValueKey(widget.index);
                      final beginX = isIncoming
                          ? 0.08 * slideSign
                          : -0.06 * slideSign;
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(beginX, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      key: ValueKey(widget.index),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.step.title,
                          style: const TextStyle(
                            color: lumenBrandInk,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        if (widget.step.message != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.step.message!,
                            style: const TextStyle(
                              color: lumenBrandMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: widget.onBack != null
                          ? Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _WalkthroughGlassActionButton(
                                label: 'Back',
                                leadingIcon: Icons.arrow_back_rounded,
                                isPrimary: false,
                                onPressed: widget.onBack!,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    _WalkthroughGlassActionButton(
                      label: isLast ? 'Done' : 'Next',
                      trailingIcon: isLast
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      isPrimary: true,
                      onPressed: widget.onNext,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return AnimatedPositioned(
      duration: widget.duration,
      curve: widget.curve,
      left: left,
      top: clampedTop,
      width: cardWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
            child: !showAbove
                ? TweenAnimationBuilder<double>(
                    key: const ValueKey('arrow_up'),
                    tween: Tween<double>(end: tipX),
                    duration: widget.duration,
                    curve: widget.curve,
                    builder: (context, animatedTipX, _) => _CurvedArrowPointer(
                      width: cardWidth,
                      height: arrowHeight,
                      tipX: animatedTipX,
                      pointsUp: true,
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('arrow_up_empty')),
          ),
          cardContent,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
            child: showAbove
                ? TweenAnimationBuilder<double>(
                    key: const ValueKey('arrow_down'),
                    tween: Tween<double>(end: tipX),
                    duration: widget.duration,
                    curve: widget.curve,
                    builder: (context, animatedTipX, _) => _CurvedArrowPointer(
                      width: cardWidth,
                      height: arrowHeight,
                      tipX: animatedTipX,
                      pointsUp: false,
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('arrow_down_empty')),
          ),
        ],
      ),
    );
  }
}

class _WalkthroughGlassActionButton extends StatelessWidget {
  const _WalkthroughGlassActionButton({
    required this.label,
    required this.isPrimary,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.height = 30,
    this.borderRadius = 9,
    this.horizontalPadding = 11,
    this.fontSize = 12,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double height;
  final double borderRadius;
  final double horizontalPadding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final fg = isPrimary ? lumenBrandInk : const Color(0xFF435B64);
    final gradient = isPrimary
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFFCFCFC),
              Color(0xFFF1F1F1),
            ],
            stops: [0.0, 0.52, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF5F5F5),
              Color(0xFFEBEBEB),
              Color(0xFFDFDFDF),
            ],
            stops: [0.0, 0.52, 1.0],
          );

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: Colors.black.withValues(alpha: isPrimary ? 0.14 : 0.10),
          width: 0.75,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0xCCFFFFFF),
            blurRadius: 1,
            offset: Offset(0, -1),
          ),
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          splashColor: Colors.black.withValues(alpha: 0.06),
          highlightColor: Colors.black.withValues(alpha: 0.03),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(
                            alpha: isPrimary ? 0.80 : 0.55,
                          ),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.55],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, size: 13.5, color: fg),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: fontSize,
                        height: 1.1,
                        fontWeight: isPrimary
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: fg,
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 4),
                      Icon(trailingIcon, size: 13.5, color: fg),
                    ],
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

class _CurvedArrowPointer extends StatelessWidget {
  const _CurvedArrowPointer({
    required this.width,
    required this.height,
    required this.tipX,
    required this.pointsUp,
  });

  final double width;
  final double height;
  final double tipX;
  final bool pointsUp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _CurvedArrowPainter(tipX: tipX, pointsUp: pointsUp),
      ),
    );
  }
}

class _CurvedArrowPainter extends CustomPainter {
  const _CurvedArrowPainter({required this.tipX, required this.pointsUp});

  final double tipX;
  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    // Gently offset startX toward card center for a natural curved arc.
    final delta = tipX - centerX;
    final startX = delta.abs() > 20
        ? (tipX - delta.sign * math.min(delta.abs() * 0.30, 24.0)).clamp(
            24.0,
            size.width - 24.0,
          )
        : (tipX - 14.0).clamp(24.0, size.width - 24.0);

    final dir = pointsUp ? -1.0 : 1.0;
    final start = Offset(startX, pointsUp ? size.height - 2.0 : 2.0);
    final tip = Offset(tipX, pointsUp ? 3.5 : size.height - 3.5);

    // Gentle quadratic curve from card edge to spotlight tip.
    final cp = Offset(
      start.dx + (tip.dx - start.dx) * 0.12,
      start.dy + (tip.dy - start.dy) * 0.62,
    );

    // Split the exact quadratic Bezier at t = 0.78 (de Casteljau) so the
    // shaft ends cleanly inside the dart's concave notch with zero overlap.
    const t = 0.78;
    final cpSub = Offset.lerp(start, cp, t)!;
    final p12 = Offset.lerp(cp, tip, t)!;
    final shaftEnd = Offset.lerp(cpSub, p12, t)!;

    final shaftPath = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(cpSub.dx, cpSub.dy, shaftEnd.dx, shaftEnd.dy);

    // Exact colinear unit tangent from shaftEnd -> tip.
    final dx = tip.dx - shaftEnd.dx;
    final dy = tip.dy - shaftEnd.dy;
    final segLen = math.sqrt(dx * dx + dy * dy);
    final ux = segLen > 0.001 ? dx / segLen : 0.0;
    final uy = segLen > 0.001 ? dy / segLen : dir;
    final px = -uy;
    final py = ux;

    const headLen = 10.5;
    const headHalfWidth = 5.0;
    final notch = shaftEnd;
    final baseCenter = Offset(tip.dx - ux * headLen, tip.dy - uy * headLen);
    final leftWing = Offset(
      baseCenter.dx + px * headHalfWidth,
      baseCenter.dy + py * headHalfWidth,
    );
    final rightWing = Offset(
      baseCenter.dx - px * headHalfWidth,
      baseCenter.dy - py * headHalfWidth,
    );

    final headPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(leftWing.dx, leftWing.dy)
      ..quadraticBezierTo(notch.dx, notch.dy, rightWing.dx, rightWing.dy)
      ..close();

    // Soft drop shadow for both shaft and dart head.
    final shadowStroke = Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8);
    final shadowFill = Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8);

    canvas.save();
    canvas.translate(0, 1.2);
    canvas.drawPath(shaftPath, shadowStroke);
    canvas.drawPath(headPath, shadowFill);
    canvas.restore();

    // Crisp pure-white vector shaft + filled dart arrowhead.
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawPath(shaftPath, strokePaint);
    canvas.drawPath(headPath, fillPaint);

    // Subtle anchor dot at the card edge.
    canvas.drawCircle(
      start,
      2.2,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedArrowPainter oldDelegate) {
    return oldDelegate.tipX != tipX || oldDelegate.pointsUp != pointsUp;
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({required this.target, required this.borderRadius});

  final Rect target;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    final cutout = Path()
      ..addRRect(
        RRect.fromRectAndRadius(target, Radius.circular(borderRadius)),
      );
    final path = Path.combine(PathOperation.difference, overlay, cutout);
    canvas.drawPath(path, Paint()..color = const Color(0xA6000000));

    final rrect = RRect.fromRectAndRadius(
      target,
      Radius.circular(borderRadius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.82),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
        ..color = Colors.white.withValues(alpha: 0.20),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.target != target ||
        oldDelegate.borderRadius != borderRadius;
  }
}
