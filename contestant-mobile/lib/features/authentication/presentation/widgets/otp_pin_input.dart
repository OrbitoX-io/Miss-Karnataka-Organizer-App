import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Accessible 6-digit numeric OTP input supporting individual cells, focus
/// progression, backspace navigation, and clipboard paste of full codes.
class OtpPinInput extends StatefulWidget {
  const OtpPinInput({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.enabled = true,
    this.hasError = false,
    this.length = 6,
    this.autofocus = false,
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final bool enabled;
  final bool hasError;
  final int length;
  final bool autofocus;

  @override
  State<OtpPinInput> createState() => OtpPinInputState();
}

class OtpPinInputState extends State<OtpPinInput> {
  late final List<TextEditingController> _controllers = List.generate(
    widget.length,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> _focusNodes = List.generate(
    widget.length,
    (_) => FocusNode(),
  );

  String get value => _controllers.map((c) => c.text).join();

  void clear() {
    for (final c in _controllers) {
      c.clear();
    }
    widget.onChanged('');
    if (_focusNodes.isNotEmpty) {
      _focusNodes.first.requestFocus();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _applyPasted(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    for (var i = 0; i < widget.length; i++) {
      _controllers[i].text = i < digits.length ? digits[i] : '';
    }
    final nextFocus = digits.length.clamp(0, widget.length - 1);
    _focusNodes[nextFocus].requestFocus();
    final combined = value;
    widget.onChanged(combined);
    if (combined.length == widget.length) {
      widget.onCompleted?.call(combined);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(widget.length, (index) {
        final ctrl = _controllers[index];
        final node = _focusNodes[index];
        final hasChar = ctrl.text.isNotEmpty;
        final borderColor = widget.hasError
            ? MkColors.error
            : node.hasFocus
                ? MkColors.royalViolet
                : hasChar
                    ? MkColors.softViolet
                    : MkColors.border;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : 4,
              right: index == widget.length - 1 ? 0 : 4,
            ),
            child: Focus(
              onFocusChange: (_) => setState(() {}),
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.backspace &&
                    ctrl.text.isEmpty &&
                    index > 0) {
                  _controllers[index - 1].clear();
                  _focusNodes[index - 1].requestFocus();
                  widget.onChanged(value);
                  setState(() {});
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: ctrl,
                focusNode: node,
                enabled: widget.enabled,
                autofocus: widget.autofocus && index == 0,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                textInputAction: index == widget.length - 1
                    ? TextInputAction.done
                    : TextInputAction.next,
                autofillHints: index == 0
                    ? const [AutofillHints.oneTimeCode]
                    : null,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                style: MkTypography.cardTitle.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: MkColors.primaryInk,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: MkColors.pureWhite.withValues(alpha: 0.9),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor, width: 1.4),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor, width: 1.4),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: borderColor, width: 1.9),
                  ),
                ),
                onChanged: (raw) {
                  if (raw.length > 1) {
                    _applyPasted(raw);
                    return;
                  }
                  if (raw.isNotEmpty && index < widget.length - 1) {
                    _focusNodes[index + 1].requestFocus();
                  }
                  final combined = value;
                  widget.onChanged(combined);
                  if (combined.length == widget.length) {
                    widget.onCompleted?.call(combined);
                  }
                  setState(() {});
                },
              ),
            ),
          ),
        );
      }),
    );
  }
}
