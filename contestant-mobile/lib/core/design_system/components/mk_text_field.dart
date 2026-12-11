import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Editorial text form field styled consistently with the Material 3 theme.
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
    this.prefixText,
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
  final String? prefixText;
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
          style: MkTypography.label.copyWith(color: MkColors.primaryInk),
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
          style: MkTypography.bodyMedium.copyWith(color: MkColors.primaryInk),
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            helperMaxLines: 2,
            errorText: errorText,
            prefixText: prefixText,
            prefixStyle: MkTypography.bodyMedium.copyWith(
              color: MkColors.primaryInk,
              fontWeight: FontWeight.w600,
            ),
            hintStyle: MkTypography.body.copyWith(color: MkColors.inkSubtle),
            helperStyle: MkTypography.caption,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 19, color: MkColors.secondaryInk)
                : null,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: enabled ? MkColors.surface : MkColors.softSurface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: MkSpacing.md,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide:
                  const BorderSide(color: MkColors.primaryPlum, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.error, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

/// Editorial dropdown selector aligned to [MkTextField] borders and proportions.
class MkDropdownField<T> extends StatelessWidget {
  const MkDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hintText,
    this.prefixIcon,
    this.validator,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hintText;
  final IconData? prefixIcon;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MkTypography.label.copyWith(color: MkColors.primaryInk),
        ),
        const SizedBox(height: MkSpacing.xs),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          hint: hintText != null ? Text(hintText!) : null,
          decoration: InputDecoration(
            filled: true,
            fillColor:
                onChanged != null ? MkColors.surface : MkColors.softSurface,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 19, color: MkColors.secondaryInk)
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: MkSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide: const BorderSide(color: MkColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: MkRadii.lgAll,
              borderSide:
                  const BorderSide(color: MkColors.primaryPlum, width: 1.4),
            ),
          ),
          items: items,
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }
}
