import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared light-surface brand tokens used across LumenPass headers and footers.
const Color lumenBrandHeaderTop = Color(0xFFFFFFFF);
const Color lumenBrandHeaderMid = Color(0xFFFFFFFF);
const Color lumenBrandHeaderBottom = Color(0xFFFAFAFA);
const Color lumenBrandInk = Color(0xFF0A3B48);
const Color lumenBrandMuted = Color(0xFF5D7680);
const Color lumenBrandBorder = Color(0xFFE6E6E6);
const Color lumenBrandPassAccent = Color(0xFF3882C2);
const double lumenBrandChromeRadius = 20.0;

const LinearGradient lumenBrandSurfaceGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [lumenBrandHeaderTop, lumenBrandHeaderMid, lumenBrandHeaderBottom],
);

/// Neutral top-to-bottom gradient used for section/card headers across screens.
const LinearGradient lumenCardHeaderGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [
    Color(0xFFFFFFFF),
    Color(0xFFF6F6F6),
    Color(0xFFECECEC),
  ],
  stops: [0.0, 0.55, 1.0],
);

const BoxDecoration lumenCardHeaderDecoration = BoxDecoration(
  gradient: lumenCardHeaderGradient,
  border: Border(
    bottom: BorderSide(color: Color(0xFFE0E0E0), width: 0.9),
  ),
);

const List<BoxShadow> lumenBrandHeaderShadows = <BoxShadow>[
  BoxShadow(
    color: Color(0x10000000),
    blurRadius: 18,
    spreadRadius: 0,
    offset: Offset(0, 6),
  ),
  BoxShadow(
    color: Color(0x08000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  ),
];

const List<BoxShadow> lumenBrandFooterShadows = <BoxShadow>[
  BoxShadow(
    color: Color(0x26000000),
    blurRadius: 22,
    spreadRadius: 1,
    offset: Offset(0, -6),
  ),
  BoxShadow(
    color: Color(0x14000000),
    blurRadius: 8,
    offset: Offset(0, -2),
  ),
];

SystemUiOverlayStyle get lumenBrandSystemOverlayStyle =>
    SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    );

/// Crisp white hero header container with subtle brand vector artwork, rounded
/// bottom corners, accent rim border, and soft elevation shadow.
class LumenBrandHeaderContainer extends StatelessWidget {
  const LumenBrandHeaderContainer({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = lumenBrandChromeRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(bottom: Radius.circular(borderRadius));
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: lumenBrandSurfaceGradient,
        borderRadius: radius,
        boxShadow: lumenBrandHeaderShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: LumenBrandVectorPainter(
                  isFooter: false,
                  borderRadius: borderRadius,
                ),
              ),
            ),
            if (padding != null)
              Padding(padding: padding!, child: child)
            else
              child,
          ],
        ),
      ),
    );
  }
}

/// White footer container mirroring [LumenBrandHeaderContainer].
class LumenBrandFooterContainer extends StatelessWidget {
  const LumenBrandFooterContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 13, 20, 13),
    this.borderRadius = lumenBrandChromeRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(top: Radius.circular(borderRadius));
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: lumenBrandSurfaceGradient,
        borderRadius: radius,
        boxShadow: lumenBrandFooterShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: LumenBrandVectorPainter(
                  isFooter: true,
                  borderRadius: borderRadius,
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(padding: padding, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft-tinted circular action button designed to sit on top of
/// [LumenBrandHeaderContainer].
class LumenBrandHeaderCircleButton extends StatelessWidget {
  const LumenBrandHeaderCircleButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.iconSize = 20,
    this.size = 38,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;
  final double iconSize;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: onTap != null,
        enabled: onTap != null,
        label: tooltip,
        child: Opacity(
          opacity: onTap != null ? 1 : 0.45,
          child: Container(
            width: size,
            height: size,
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
              border: Border.all(color: const Color(0xFFD2D2D2), width: 0.9),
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
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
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
          ),
        ),
      ),
    );
  }
}

/// Drop-in [PreferredSizeWidget] app bar for inner screens, sharing the
/// crisp white surface, vector artwork, rounded bottom edge, rim border, and
/// shadow of [LumenBrandHeaderContainer].
class LumenBrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LumenBrandAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showClose = false,
    this.onLeadingPressed,
    this.leading,
    this.actions = const <Widget>[],
    this.toolbarHeight = 64,
  });

  final String title;
  final String? subtitle;
  final bool showClose;
  final VoidCallback? onLeadingPressed;
  final Widget? leading;
  final List<Widget> actions;
  final double toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final canPop = Navigator.of(context).canPop();
    final effectiveLeading =
        leading ??
        (canPop
            ? LumenBrandHeaderCircleButton(
                tooltip: showClose
                    ? MaterialLocalizations.of(context).closeButtonTooltip
                    : MaterialLocalizations.of(context).backButtonTooltip,
                icon: showClose
                    ? Icons.close_rounded
                    : Icons.arrow_back_ios_new_rounded,
                iconSize: showClose ? 20 : 17,
                size: 36,
                onTap: onLeadingPressed ?? () => Navigator.of(context).maybePop(),
              )
            : null);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lumenBrandSystemOverlayStyle,
      child: LumenBrandHeaderContainer(
        padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 14),
        child: SizedBox(
          height: toolbarHeight - 24,
          child: Row(
            children: [
              if (effectiveLeading != null) ...[
                effectiveLeading,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: lumenBrandInk,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.15,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: lumenBrandMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconTheme(
                  data: const IconThemeData(color: lumenBrandInk),
                  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Resolution-independent monochrome vector artwork painted behind LumenPass
/// headers and footers: concentric vault-dial arcs, layered waves, subtle dot
/// grid, and a neutral rim border on a pure white surface.
class LumenBrandVectorPainter extends CustomPainter {
  const LumenBrandVectorPainter({
    required this.isFooter,
    this.borderRadius = lumenBrandChromeRadius,
    this.drawRimBorder = true,
  });

  final bool isFooter;
  final double borderRadius;
  final bool? drawRimBorder;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (!isFooter) {
      // Sculpted studio light-beam facets sweeping from top-right
      final beamA = Path()
        ..moveTo(size.width * 0.44, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.28, size.height)
        ..close();
      canvas.drawPath(
        beamA,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Colors.black.withValues(alpha: 0.032),
              Colors.black.withValues(alpha: 0.008),
              Colors.black.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );

      final beamB = Path()
        ..moveTo(size.width * 0.68, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.54, size.height)
        ..close();
      canvas.drawPath(
        beamB,
        Paint()..color = Colors.black.withValues(alpha: 0.022),
      );

      // Crisp hairline prism edges along the light beams
      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.black.withValues(alpha: 0.065);
      canvas.drawLine(
        Offset(size.width * 0.44, 0),
        Offset(size.width * 0.28, size.height),
        rayPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.68, 0),
        Offset(size.width * 0.54, size.height),
        rayPaint..color = Colors.black.withValues(alpha: 0.055),
      );

      // Subtle topographic vault-contour curves sweeping across right side
      final contour1 = Path()
        ..moveTo(size.width * 0.52, 0)
        ..quadraticBezierTo(
          size.width * 0.70,
          size.height * 0.68,
          size.width,
          size.height * 0.52,
        );
      canvas.drawPath(
        contour1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.95
          ..color = Colors.black.withValues(alpha: 0.065),
      );

      final contour2 = Path()
        ..moveTo(size.width * 0.66, 0)
        ..quadraticBezierTo(
          size.width * 0.80,
          size.height * 0.52,
          size.width,
          size.height * 0.36,
        );
      canvas.drawPath(
        contour2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..color = Colors.black.withValues(alpha: 0.045),
      );

      // Minimalist 4-point "lumen" light-spark accent near upper-right
      final sx = size.width * 0.77;
      final sy = size.height * 0.32;
      const sr = 6.5;
      final spark = Path()
        ..moveTo(sx, sy - sr)
        ..quadraticBezierTo(sx, sy, sx + sr, sy)
        ..quadraticBezierTo(sx, sy, sx, sy + sr)
        ..quadraticBezierTo(sx, sy, sx - sr, sy)
        ..quadraticBezierTo(sx, sy, sx, sy - sr)
        ..close();
      canvas.drawPath(
        spark,
        Paint()..color = Colors.black.withValues(alpha: 0.085),
      );
      canvas.drawCircle(
        Offset(sx + 13, sy - 7),
        1.4,
        Paint()..color = Colors.black.withValues(alpha: 0.075),
      );
      canvas.drawCircle(
        Offset(sx - 11, sy + 9),
        1.1,
        Paint()..color = Colors.black.withValues(alpha: 0.06),
      );

      // Crisp hairline border along the rounded bottom edge of the header
      final r = borderRadius.clamp(0.0, size.height / 2);
      const inset = 0.4;
      final bottomBorder = Path()
        ..moveTo(inset, size.height - r)
        ..arcToPoint(
          Offset(r, size.height - inset),
          radius: Radius.circular((r - inset).clamp(0.0, r)),
          clockwise: false,
        )
        ..lineTo(size.width - r, size.height - inset)
        ..arcToPoint(
          Offset(size.width - inset, size.height - r),
          radius: Radius.circular((r - inset).clamp(0.0, r)),
          clockwise: false,
        );
      canvas.drawPath(
        bottomBorder,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..shader = const LinearGradient(
            colors: [
              Color(0xFFD6D6D6),
              Color(0xFFC2C2C2),
              Color(0xFFD6D6D6),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );
      return;
    }

    // Footer vector artwork: architectural frosted corner facets + precision
    // bottom-edge vault ticks + soft top glass sheen (keeps text zone clean).
    final sheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.45);
    canvas.drawRect(
      sheenRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.85),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(sheenRect),
    );

    // Subtle geometric prism facet on the left flank
    final leftFacet = Path()
      ..moveTo(0, size.height * 0.58)
      ..lineTo(size.width * 0.16, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      leftFacet,
      Paint()..color = Colors.black.withValues(alpha: 0.028),
    );
    canvas.drawLine(
      Offset(0, size.height * 0.58),
      Offset(size.width * 0.16, size.height),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = Colors.black.withValues(alpha: 0.06),
    );

    // Overlapping architectural facets on the right flank
    final rightFacetOuter = Path()
      ..moveTo(size.width * 0.78, size.height)
      ..lineTo(size.width, size.height * 0.34)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      rightFacetOuter,
      Paint()..color = Colors.black.withValues(alpha: 0.024),
    );
    final rightFacetInner = Path()
      ..moveTo(size.width * 0.87, size.height)
      ..lineTo(size.width, size.height * 0.56)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      rightFacetInner,
      Paint()..color = Colors.black.withValues(alpha: 0.028),
    );
    canvas.drawLine(
      Offset(size.width * 0.78, size.height),
      Offset(size.width, size.height * 0.34),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = Colors.black.withValues(alpha: 0.055),
    );

    // Delicate tapered dot-matrix micro-accent along the lower-center edge
    const dotCols = 11;
    final startX = size.width * 0.34;
    final spanX = size.width * 0.32;
    for (var i = 0; i < dotCols; i++) {
      final t = i / (dotCols - 1);
      final centerBias = 1.0 - (t - 0.5).abs() * 2.0; // peaks in the middle
      final x = startX + spanX * t;
      final y = size.height - 9.0;
      canvas.drawCircle(
        Offset(x, y),
        0.95 + centerBias * 0.45,
        Paint()..color = Colors.black.withValues(alpha: 0.03 + centerBias * 0.055),
      );
    }

    // Crisp hairline border along the rounded top edge of the footer
    final r = borderRadius.clamp(0.0, size.height / 2);
    const inset = 0.4;
    final topBorder = Path()
      ..moveTo(inset, r)
      ..arcToPoint(
        Offset(r, inset),
        radius: Radius.circular((r - inset).clamp(0.0, r)),
        clockwise: true,
      )
      ..lineTo(size.width - r, inset)
      ..arcToPoint(
        Offset(size.width - inset, r),
        radius: Radius.circular((r - inset).clamp(0.0, r)),
        clockwise: true,
      );
    canvas.drawPath(
      topBorder,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFD8D8D8),
            Color(0xFFC6C6C6),
            Color(0xFFD8D8D8),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant LumenBrandVectorPainter oldDelegate) =>
      oldDelegate.isFooter != isFooter ||
      oldDelegate.borderRadius != borderRadius;
}

/// Airy liquid-glass orb & frosted rim vector artwork sized for floating pill
/// bars (such as the bottom navigation bar).
class LumenBrandPillVectorPainter extends CustomPainter {
  const LumenBrandPillVectorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Soft frosted orbs tucked along the outer capsule edges
    final leftOrbCenter = Offset(size.width * 0.08, size.height * 0.85);
    canvas.drawCircle(
      leftOrbCenter,
      size.height * 0.78,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.045),
            Colors.black.withValues(alpha: 0.015),
            Colors.black.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCircle(center: leftOrbCenter, radius: size.height * 0.78),
        ),
    );

    final rightOrbCenter = Offset(size.width * 0.90, size.height * 0.15);
    canvas.drawCircle(
      rightOrbCenter,
      size.height * 0.86,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.042),
            Colors.black.withValues(alpha: 0.012),
            Colors.black.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCircle(center: rightOrbCenter, radius: size.height * 0.86),
        ),
    );

    final midOrbCenter = Offset(size.width * 0.54, size.height * 1.15);
    canvas.drawCircle(
      midOrbCenter,
      size.height * 0.92,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.035),
            Colors.black.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: midOrbCenter, radius: size.height * 0.92),
        ),
    );

    // Subtle crisp glass orb outlines (minimal bokeh rings)
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.92),
      size.height * 0.56,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.055),
    );
    canvas.drawCircle(
      Offset(size.width * 0.87, size.height * 0.08),
      size.height * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.055),
    );

    // Liquid-glass top specular reflection band
    final topSheen = Rect.fromLTWH(0, 0, size.width, size.height * 0.44);
    canvas.drawRect(
      topSheen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.78),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(topSheen),
    );
  }

  @override
  bool shouldRepaint(covariant LumenBrandPillVectorPainter oldDelegate) =>
      false;
}

/// Distinct subtle monochrome vector motifs for [LumenCardHeader], giving
/// stacked cards visual variety without repeating the main header's wave.
enum LumenCardHeaderPattern {
  /// Crisp diagonal architectural facets and hairline rays on the right.
  prism,

  /// Tapered micro-dot blueprint grid fading softly from right to center.
  mesh,

  /// Precision vault-dial tick marks and delicate partial ring on the right.
  rings,
}

class LumenCardHeaderVectorPainter extends CustomPainter {
  const LumenCardHeaderVectorPainter({
    this.pattern = LumenCardHeaderPattern.prism,
  });

  final LumenCardHeaderPattern? pattern;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final effective = pattern ?? LumenCardHeaderPattern.prism;

    switch (effective) {
      case LumenCardHeaderPattern.prism:
        // Overlapping crisp diagonal facets on the right third
        final facetA = Path()
          ..moveTo(size.width * 0.64, size.height)
          ..lineTo(size.width * 0.78, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(
          facetA,
          Paint()..color = Colors.black.withValues(alpha: 0.022),
        );

        final facetB = Path()
          ..moveTo(size.width * 0.79, size.height)
          ..lineTo(size.width * 0.90, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(
          facetB,
          Paint()..color = Colors.black.withValues(alpha: 0.026),
        );

        // Two crisp diagonal hairline rays
        final rayPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = Colors.black.withValues(alpha: 0.075);
        canvas.drawLine(
          Offset(size.width * 0.64, size.height),
          Offset(size.width * 0.78, 0),
          rayPaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.79, size.height),
          Offset(size.width * 0.90, 0),
          rayPaint..color = Colors.black.withValues(alpha: 0.055),
        );

        // Subtle tilted diamond accent near top-right
        final cx = size.width * 0.91;
        final cy = size.height * 0.50;
        const d = 5.0;
        final diamond = Path()
          ..moveTo(cx, cy - d)
          ..lineTo(cx + d, cy)
          ..lineTo(cx, cy + d)
          ..lineTo(cx - d, cy)
          ..close();
        canvas.drawPath(
          diamond,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = Colors.black.withValues(alpha: 0.09),
        );
        return;

      case LumenCardHeaderPattern.mesh:
        // Soft right-side horizontal band wash
        final washRect = Rect.fromLTWH(
          size.width * 0.50,
          0,
          size.width * 0.50,
          size.height,
        );
        canvas.drawRect(
          washRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.black.withValues(alpha: 0.0),
                Colors.black.withValues(alpha: 0.025),
              ],
            ).createShader(washRect),
        );

        // Staggered micro-dot matrix tapering in opacity from right to center
        const cols = 10;
        const rows = 3;
        final startX = size.width * 0.56;
        final stepX = (size.width - startX - 10) / (cols - 1);
        final stepY = size.height / (rows + 1);
        for (var r = 0; r < rows; r++) {
          final rowOffset = r.isOdd ? stepX * 0.5 : 0.0;
          for (var c = 0; c < cols; c++) {
            final t = c / (cols - 1);
            final x = startX + c * stepX + rowOffset;
            if (x > size.width - 6) continue;
            final y = stepY * (r + 1);
            canvas.drawCircle(
              Offset(x, y),
              1.05,
              Paint()..color = Colors.black.withValues(alpha: 0.015 + 0.08 * t),
            );
          }
        }
        return;

      case LumenCardHeaderPattern.rings:
        // Precision vault-dial partial rings + tick marks anchored right
        final center = Offset(size.width - 18, size.height * 0.50);
        for (final entry in [(20.0, 0.075), (34.0, 0.05), (50.0, 0.032)]) {
          canvas.drawCircle(
            center,
            entry.$1,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.9
              ..color = Colors.black.withValues(alpha: entry.$2),
          );
        }
        // Subtle horizontal precision rule lines extending left from dial
        final rulePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..color = Colors.black.withValues(alpha: 0.06);
        canvas.drawLine(
          Offset(size.width - 88, size.height * 0.50),
          Offset(size.width - 54, size.height * 0.50),
          rulePaint,
        );
        canvas.drawCircle(
          Offset(size.width - 92, size.height * 0.50),
          1.4,
          Paint()..color = Colors.black.withValues(alpha: 0.085),
        );
        return;
    }
  }

  @override
  bool shouldRepaint(covariant LumenCardHeaderVectorPainter oldDelegate) =>
      oldDelegate.pattern != pattern;
}

/// Polished card/box header strip with white-to-light-gray gradient, distinct
/// monochrome geometric vector artwork, crisp top specular highlight, and thin
/// bottom divider.
class LumenCardHeader extends StatelessWidget {
  const LumenCardHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.borderRadius,
    this.showTopBorder = false,
    this.showBottomBorder = true,
    this.pattern = LumenCardHeaderPattern.prism,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final bool showTopBorder;
  final bool showBottomBorder;
  final LumenCardHeaderPattern? pattern;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.zero;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: lumenCardHeaderGradient,
        borderRadius: borderRadius,
        border: Border(
          top: showTopBorder
              ? const BorderSide(color: Color(0xFFE0E0E0), width: 0.9)
              : BorderSide.none,
          bottom: showBottomBorder
              ? const BorderSide(color: Color(0xFFE0E0E0), width: 0.9)
              : BorderSide.none,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: LumenCardHeaderVectorPainter(
                  pattern: pattern ?? LumenCardHeaderPattern.prism,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.90),
                        width: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Polished 3D glass-mirror gradient button shared across LumenPass.
///
/// - [LumenGlassButton.primary]: crisp white glass gradient with dark ink label.
/// - [LumenGlassButton.secondary]: silky gray glass gradient with slate ink label.
class LumenGlassButton extends StatelessWidget {
  const LumenGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = true,
    this.expanded = false,
    this.compact = false,
    this.isLoading = false,
    this.height,
    this.borderRadius,
    this.foregroundColor,
  });

  const LumenGlassButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = false,
    this.compact = false,
    this.isLoading = false,
    this.height,
    this.borderRadius,
    this.foregroundColor,
  }) : isPrimary = true;

  const LumenGlassButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = false,
    this.compact = false,
    this.isLoading = false,
    this.height,
    this.borderRadius,
    this.foregroundColor,
  }) : isPrimary = false;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isPrimary;
  final bool expanded;
  final bool compact;
  final bool isLoading;
  final double? height;
  final double? borderRadius;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(
      borderRadius ?? (compact ? 8.0 : 11.0),
    );
    final effectiveFg =
        foregroundColor ??
        (isPrimary ? lumenBrandInk : const Color(0xFF435B64));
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
              Color(0xFFF6F6F6),
              Color(0xFFEFEFEF),
              Color(0xFFE4E4E4),
            ],
            stops: [0.0, 0.52, 1.0],
          );
    final shadows = (enabled || isLoading)
        ? (isPrimary
              ? const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 8,
                    offset: Offset(0, 2.5),
                  ),
                  BoxShadow(
                    color: Color(0x0E000000),
                    blurRadius: 1.5,
                    offset: Offset(0, 0.75),
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0E000000),
                    blurRadius: 4,
                    offset: Offset(0, 1.5),
                  ),
                ])
        : const <BoxShadow>[];

    final effectiveHeight = height ?? (compact ? null : 46.0);
    final horizontalPad = compact ? (isPrimary ? 11.0 : 10.0) : 16.0;
    final verticalPad = compact ? 6.0 : 0.0;
    final fontSize = compact ? 11.5 : 14.0;
    final iconSize = compact ? 13.5 : 16.5;

    final innerContent = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox.square(
            dimension: compact ? 14 : 17,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: effectiveFg,
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: effectiveFg),
            SizedBox(width: compact ? 5 : 7),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: compact ? -0.1 : 0,
                color: effectiveFg,
              ),
            ),
          ),
        ],
      ],
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: isLoading ? 0.78 : (enabled ? 1.0 : 0.48),
      child: Container(
        width: expanded ? double.infinity : null,
        height: effectiveHeight,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: radius,
          border: Border.all(
            color: Colors.black.withValues(alpha: isPrimary ? 0.13 : 0.09),
            width: 0.75,
          ),
          boxShadow: shadows,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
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
                Container(
                  width: expanded ? double.infinity : null,
                  height: effectiveHeight,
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
                    horizontal: horizontalPad,
                    vertical: verticalPad,
                  ),
                  alignment: effectiveHeight != null ? Alignment.center : null,
                  child: innerContent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
