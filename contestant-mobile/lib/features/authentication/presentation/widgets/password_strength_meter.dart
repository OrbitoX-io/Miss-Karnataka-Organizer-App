import 'package:flutter/material.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Displays live password strength bar & policy checklist aligned with the
/// backend rule (minimum 8 characters; optional guidance for stronger passwords).
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final result = PasswordPolicyResult.evaluate(password);
    final score = result.strengthScore;
    final barColor = switch (score) {
      0 => MkColors.border,
      1 => MkColors.warning,
      2 => MkColors.champagne,
      3 => MkColors.softViolet,
      _ => MkColors.success,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 4; i++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i == 4 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: i <= score ? barColor : MkColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            Text(
              password.isEmpty ? 'Min 8 chars' : result.strengthLabel,
              style: MkTypography.caption.copyWith(
                color: score == 0 ? MkColors.secondaryInk : barColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _RequirementRow(
          label: 'At least 8 characters (required)',
          met: result.hasMinLength,
          requiredItem: true,
        ),
        const SizedBox(height: 4),
        _RequirementRow(
          label: 'Mix of letters and numbers (recommended)',
          met: result.hasLetterAndDigit,
        ),
        const SizedBox(height: 4),
        _RequirementRow(
          label: '12+ characters or a symbol (strongest)',
          met: result.isLong || result.hasMixedCaseOrSymbol,
        ),
      ],
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({
    required this.label,
    required this.met,
    this.requiredItem = false,
  });

  final String label;
  final bool met;
  final bool requiredItem;

  @override
  Widget build(BuildContext context) {
    final color = met
        ? MkColors.success
        : requiredItem
            ? MkColors.secondaryInk
            : MkColors.secondaryInk.withValues(alpha: 0.72);
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: MkTypography.caption.copyWith(
              color: color,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
