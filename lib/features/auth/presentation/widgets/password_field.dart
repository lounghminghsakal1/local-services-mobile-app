import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Label above a field, as in the designs.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, required this.child});
  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.validator,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.showIcon = true,
  });

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final String? errorText;
  final String? helperText;
  final bool showIcon;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      decoration: InputDecoration(
        errorText: widget.errorText,
        helperText: widget.helperText,
        prefixIcon: widget.showIcon ? const Icon(Icons.lock_outline_rounded) : null,
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Show password' : 'Hide password',
          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

/// Three-segment strength meter under the signup password.
class PasswordStrength extends StatelessWidget {
  const PasswordStrength(this.password, {super.key});
  final String password;

  @override
  Widget build(BuildContext context) {
    final p = password;
    var score = 0;
    if (p.length >= 8) score++;
    if (p.length >= 10 || RegExp(r'\d').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p)) score++;
    if (p.length < 8) score = p.isEmpty ? 0 : 1;
    final ok = p.length >= 8;
    final color = ok ? AppColors.mint : AppColors.coral;
    final label = p.isEmpty
        ? 'At least 8 characters'
        : !ok
        ? 'Too short · ${8 - p.length} more'
        : score >= 3
        ? 'Strong'
        : 'Good · 8+ characters';
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i < score ? color : AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: p.isEmpty ? AppColors.muted : (ok ? AppColors.mintText : AppColors.coralText),
          ),
        ),
      ],
    );
  }
}
