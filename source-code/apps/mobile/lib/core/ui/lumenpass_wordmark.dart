import 'package:flutter/material.dart';

/// Brand ink used by the two-tone LumenPass wordmark on light surfaces.
///
/// Mirrors the desktop token `DcColors.sidebarText` used by the desktop
/// vault-panel header.
const Color lumenPassInk = Color(0xFF263340);

/// Brand accent used for the `Pass` half of the wordmark and brand tiles.
///
/// Mirrors the desktop token `DcColors.selection`.
const Color lumenPassBlue = Color(0xFF3882C2);

/// Two-tone `Lumen`+`Pass` brand wordmark.
///
/// Mobile counterpart of the desktop `LumenPassWordmark` widget so both
/// platforms render the same brand lockup in their vault headers.
class LumenPassWordmark extends StatelessWidget {
  const LumenPassWordmark({
    super.key,
    this.fontSize = 18,
    this.lumenColor = lumenPassInk,
    this.passColor = lumenPassBlue,
    this.suffix,
    this.suffixColor,
    this.maxLines = 1,
    this.overflow = TextOverflow.clip,
    this.height = 1.1,
  });

  final double fontSize;
  final Color lumenColor;
  final Color passColor;
  final String? suffix;
  final Color? suffixColor;
  final int maxLines;
  final TextOverflow overflow;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: 'Lumen',
            style: TextStyle(color: lumenColor),
          ),
          TextSpan(
            text: 'Pass',
            style: TextStyle(color: passColor),
          ),
          if (suffix != null)
            TextSpan(
              text: suffix,
              style: TextStyle(color: suffixColor ?? lumenColor),
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        height: height,
        letterSpacing: 0,
      ),
    );
  }
}
