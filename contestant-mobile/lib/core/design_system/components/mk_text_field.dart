import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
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
            style: MkTypography.label.copyWith(
              color: MkColors.primaryInk.withValues(alpha: 0.65),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: enabled ? MkColors.pureWhite : MkColors.softSurface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: MkShadows.pastelSoft,
            ),
            child: TextFormField(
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
                hintStyle: MkTypography.body.copyWith(
                  color: MkColors.primaryInk.withValues(alpha: 0.35),
                ),
                helperStyle: MkTypography.caption,
                prefixIcon: prefixIcon != null
                    ? Icon(prefixIcon, size: 19, color: MkColors.softViolet)
                    : null,
                suffixIcon: suffixIcon,
                filled: false,
                contentPadding: const EdgeInsets.all(18),
                border: InputBorder.none,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: MkColors.softViolet.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: MkColors.liveCoral),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: MkColors.liveCoral, width: 1.5),
                ),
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
          style: MkTypography.label.copyWith(
            color: MkColors.primaryInk.withValues(alpha: 0.65),
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color:
                onChanged != null ? MkColors.pureWhite : MkColors.softSurface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: MkShadows.pastelSoft,
          ),
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            dropdownColor: MkColors.pureWhite,
            borderRadius: BorderRadius.circular(18),
            elevation: 6,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: MkColors.softViolet,
              size: 22,
            ),
            style: MkTypography.bodyMedium.copyWith(color: MkColors.primaryInk),
            hint: hintText != null
                ? Text(
                    hintText!,
                    style: MkTypography.body.copyWith(
                      color: MkColors.primaryInk.withValues(alpha: 0.35),
                    ),
                  )
                : null,
            decoration: InputDecoration(
              filled: false,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, size: 19, color: MkColors.softViolet)
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: MkSpacing.md,
                vertical: 16,
              ),
              border: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: MkColors.softViolet.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MkColors.liveCoral),
              ),
            ),
            items: items,
            onChanged: onChanged,
            validator: validator,
          ),
        ),
      ],
    );
  }
}

/// Floating Pastel Couture glass text field with soft violet focus ring.
class MkGlassTextField extends StatelessWidget {
  const MkGlassTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hintText,
    this.prefixIcon,
    this.prefixText,
    this.helperText,
    this.errorText,
    this.suffixIcon,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.onChanged,
    this.onTap,
    this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hintText;
  final IconData? prefixIcon;
  final String? prefixText;
  final String? helperText;
  final String? errorText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: MkTypography.label.copyWith(
              color: MkColors.primaryInk.withValues(alpha: 0.65),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          decoration: BoxDecoration(
            color: enabled ? MkColors.pureWhite : MkColors.softSurface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: MkShadows.pastelSoft,
          ),
          child: TextFormField(
            controller: controller,
            initialValue: controller == null ? initialValue : null,
            keyboardType: keyboardType,
            obscureText: obscureText,
            readOnly: readOnly,
            enabled: enabled,
            maxLines: maxLines,
            onChanged: onChanged,
            onTap: onTap,
            validator: validator,
            style: MkTypography.bodyMedium.copyWith(color: MkColors.primaryInk),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: MkTypography.body.copyWith(
                color: MkColors.primaryInk.withValues(alpha: 0.35),
              ),
              prefixText: prefixText,
              helperText: helperText,
              helperMaxLines: 2,
              errorText: errorText,
              errorMaxLines: 2,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: MkColors.softViolet, size: 20)
                  : null,
              suffixIcon: suffixIcon,
              contentPadding: const EdgeInsets.all(18),
              border: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: MkColors.softViolet.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MkColors.error),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MkColors.error, width: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Interactive Pastel Couture consent / declaration tile replacing legacy CheckboxListTile.
class MkPastelCheckTile extends StatelessWidget {
  const MkPastelCheckTile({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.subtitle,
  });

  final bool value;
  final String label;
  final String? subtitle;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Semantics(
      checked: value,
      enabled: enabled,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: value
                ? MkColors.mist
                : MkColors.pureWhite.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: value
                  ? MkColors.softViolet.withValues(alpha: 0.55)
                  : MkColors.border,
              width: value ? 1.4 : 1.0,
            ),
            boxShadow: value ? MkShadows.pastelSoft : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: value ? MkColors.softViolet : MkColors.pureWhite,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: value
                        ? MkColors.softViolet
                        : MkColors.secondaryInk.withValues(alpha: 0.35),
                    width: 1.6,
                  ),
                ),
                child: value
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: MkColors.pureWhite,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: MkTypography.body.copyWith(
                        fontSize: 13,
                        height: 1.42,
                        color: enabled
                            ? MkColors.primaryInk
                            : MkColors.secondaryInk,
                        fontWeight: value ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: MkTypography.caption.copyWith(fontSize: 11.5),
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
  }
}
