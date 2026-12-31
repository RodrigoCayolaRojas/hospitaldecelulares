import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo de texto estandarizado. Reduce boilerplate entre pantallas.
/// Reutiliza el InputDecorationTheme definido en AppTheme.
class CampoTexto extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool obscure;
  final int maxLines;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;

  const CampoTexto({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.obscure = false,
    this.maxLines = 1,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    // Los campos multilínea con acción newline requieren keyboardType.multiline;
    // de lo contrario Flutter lanza una aserción en debug.
    final effectiveKeyboardType =
        maxLines > 1 && keyboardType == TextInputType.text
            ? TextInputType.multiline
            : keyboardType;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: effectiveKeyboardType,
        obscureText: obscure,
        maxLines: maxLines,
        validator: validator,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }
}
