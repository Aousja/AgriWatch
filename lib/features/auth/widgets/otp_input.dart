import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/app_design.dart';
import 'otp_box.dart';

class OTPInput extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final bool hasError;

  const OTPInput({
    super.key,
    required this.onChanged,
    this.hasError = false,
  });

  @override
  State<OTPInput> createState() => _OTPInputState();
}

class _OTPInputState extends State<OTPInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String code = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 250), () {
        if (mounted) _focusNode.requestFocus();
      });
    });
  }

  void _handleChange() {
    final digits = _controller.text.replaceAll(RegExp(r'\D'), '');
    final value = digits.length > 6 ? digits.substring(0, 6) : digits;
    if (value == code) return;
    setState(() => code = value);
    widget.onChanged(value);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppCopy.text('Six digit verification code', 'چھ ہندسوں کا تصدیقی کوڈ'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focusNode.requestFocus(),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gap = constraints.maxWidth < 350 ? 6.0 : 7.0;
                  final width = (constraints.maxWidth - gap * 5) / 6;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      final value = index < code.length ? code[index] : '';
                      return SizedBox(
                        width: width,
                        child: OTPBox(
                          value: value,
                          active: !widget.hasError && index == code.length,
                          filled: value.isNotEmpty,
                          hasError: widget.hasError,
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
