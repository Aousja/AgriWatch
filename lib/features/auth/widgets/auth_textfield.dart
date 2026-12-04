import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/utils/pakistan_phone_formatter.dart';
import '../../../core/utils/phone_utils.dart';

class AuthTextField extends StatefulWidget {
  final TextEditingController controller;

  const AuthTextField({super.key, required this.controller});

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  void _handleFocusChange() => setState(() {});
  void _handleTextChange() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChange);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.isNotEmpty;
    final isValid = PhoneUtils.isValid(widget.controller.text);
    final isInvalid = hasText && !isValid;
    final borderColor = _focusNode.hasFocus
        ? AppColors.green
        : isInvalid
        ? AppColors.clay
        : AppColors.line;

    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: TextInputType.phone,
      maxLength: 11,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        PakistanPhoneFormatter(),
      ],
      decoration: InputDecoration(
        filled: true,
        constraints: const BoxConstraints(minHeight: 54, maxHeight: 54),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        fillColor: AppColors.surface.withValues(alpha: 0.72),
        counterText: '',
        hintText: '301 2345678',
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 14, right: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('+92', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(width: 10),
              SizedBox(
                height: 24,
                child: VerticalDivider(width: 1, color: AppColors.line),
              ),
            ],
          ),
        ),
        suffixIcon: isValid
            ? const Icon(Iconsax.tick_circle, color: AppColors.green)
            : isInvalid
            ? const Icon(Iconsax.close_circle, color: AppColors.clay)
            : null,
        helperText: isInvalid ? 'Enter a valid Pakistani mobile number' : null,
        helperStyle: const TextStyle(color: AppColors.clay, fontSize: 10),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    );
  }
}
