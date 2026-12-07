import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Centralized accessible form field styled via design tokens.
class MkTextField extends StatelessWidget {
  const MkTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MkTypography.label.copyWith(color: MkColors.ink),
        ),
        const SizedBox(height: MkSpacing.xs),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          readOnly: readOnly,
          enabled: enabled,
          maxLines: maxLines,
          maxLength: maxLength,
          onChanged: onChanged,
          onTap: onTap,
          validator: validator,
          style: MkTypography.bodyMedium.copyWith(color: MkColors.ink),
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            errorText: errorText,
            hintStyle: MkTypography.body.copyWith(color: MkColors.inkSubtle),
            helperStyle: MkTypography.caption,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 19, color: MkColors.inkMuted)
                : null,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: enabled ? MkColors.pearlWhite : MkColors.surfaceSubtle,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: MkSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: MkRadii.mdAll,
              borderSide: const BorderSide(color: MkColors.borderStrong),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: MkRadii.mdAll,
              borderSide: const BorderSide(color: MkColors.borderStrong),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: MkRadii.mdAll,
              borderSide: const BorderSide(color: MkColors.deepPlum, width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: MkRadii.mdAll,
              borderSide: const BorderSide(color: MkColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: MkRadii.mdAll,
              borderSide: const BorderSide(color: MkColors.error, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}
