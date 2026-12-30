import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'lumen_brand_chrome.dart';

const _formMuted = Color(0xFF6B858D);
const _formBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
  borderSide: BorderSide(color: Color(0xFFE3EAF0)),
);

/// Shared decoration for standard text fields and form pickers.
InputDecoration lumenFormDecoration({
  required String label,
  required IconData leadingIcon,
  String? hintText,
  String? errorText,
  Widget? suffixIcon,
  bool enabled = true,
}) => InputDecoration(
  labelText: label,
  labelStyle: const TextStyle(color: lumenBrandInk),
  floatingLabelBehavior: FloatingLabelBehavior.always,
  hintText: hintText,
  hintStyle: const TextStyle(color: _formMuted, fontSize: 14),
  errorText: errorText,
  errorMaxLines: 2,
  filled: true,
  fillColor: enabled ? Colors.white : const Color(0xFFF2F5F7),
  contentPadding: const EdgeInsets.all(14),
  border: _formBorder,
  enabledBorder: _formBorder,
  disabledBorder: _formBorder,
  focusedBorder: _formBorder.copyWith(
    borderSide: const BorderSide(color: lumenBrandInk, width: 2),
  ),
  prefixIcon: Icon(leadingIcon, size: 20, color: _formMuted),
  suffixIcon: suffixIcon,
);

/// The standard LumenPass form input. Compact controls such as search bars and
/// chip editors keep their own decoration instead of inheriting an outline.
class LumenTextField extends StatelessWidget {
  const LumenTextField({
    super.key,
    this.controller,
    required this.label,
    required this.leadingIcon,
    this.hintText,
    this.suffixIcon,
    this.errorText,
    this.focusNode,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.maxLines = 1,
    this.minLines,
  });

  final TextEditingController? controller;
  final String label;
  final IconData leadingIcon;
  final String? hintText;
  final Widget? suffixIcon;
  final String? errorText;
  final FocusNode? focusNode;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final int? maxLines;
  final int? minLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTap: onTap,
      maxLines: maxLines,
      minLines: minLines,
      style: const TextStyle(color: lumenBrandInk, fontSize: 15),
      decoration: lumenFormDecoration(
        label: label,
        leadingIcon: leadingIcon,
        hintText: hintText,
        errorText: errorText,
        suffixIcon: suffixIcon,
        enabled: enabled,
      ),
    );
  }
}
