import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Phone input with country dial-code selector (default: India +91) supporting
/// international numbers and E.164 normalization.
class PhoneCountryInput extends StatelessWidget {
  const PhoneCountryInput({
    super.key,
    required this.controller,
    required this.selectedCountry,
    required this.onCountryChanged,
    this.label = 'Mobile Number',
    this.hint = '98765 43210',
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final CountryDialCode selectedCountry;
  final ValueChanged<CountryDialCode> onCountryChanged;
  final String label;
  final String hint;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  void _pickCountry(BuildContext context) {
    if (!enabled) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text('Select Country Code', style: MkTypography.cardTitle),
            ),
            const Divider(height: 1, color: MkColors.border),
            for (final c in CountryDialCode.supported)
              ListTile(
                leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                title: Text(c.name, style: MkTypography.bodyMedium),
                trailing: Text(
                  c.dialCode,
                  style: MkTypography.label.copyWith(
                    color: c.isoCode == selectedCountry.isoCode
                        ? MkColors.royalViolet
                        : MkColors.secondaryInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  onCountryChanged(c);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            label.toUpperCase(),
            style: MkTypography.label.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: MkColors.secondaryInk,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: enabled ? () => _pickCountry(context) : null,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: errorText != null ? MkColors.error : MkColors.border,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedCountry.flag,
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      selectedCountry.dialCode,
                      style: MkTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: MkColors.secondaryInk,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: MkSpacing.xs + 2),
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                keyboardType: TextInputType.phone,
                textInputAction: textInputAction,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d+\s-]')),
                ],
                onSubmitted: (_) => onSubmitted?.call(),
                style: MkTypography.bodyMedium.copyWith(
                  color: MkColors.primaryInk,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: MkTypography.body.copyWith(
                    color: MkColors.secondaryInk.withValues(alpha: 0.55),
                  ),
                  filled: true,
                  fillColor: MkColors.pureWhite.withValues(alpha: 0.9),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color:
                          errorText != null ? MkColors.error : MkColors.border,
                      width: 1.2,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color:
                          errorText != null ? MkColors.error : MkColors.border,
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: errorText != null
                          ? MkColors.error
                          : MkColors.royalViolet,
                      width: 1.6,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText!,
              style: MkTypography.caption.copyWith(
                color: MkColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              helperText!,
              style: MkTypography.caption.copyWith(
                color: MkColors.secondaryInk,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
