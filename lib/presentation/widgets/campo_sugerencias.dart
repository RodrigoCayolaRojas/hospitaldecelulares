import 'package:flutter/material.dart';

/// Campo de texto libre y editable con sugerencias desplegables.
/// El usuario puede escribir cualquier valor o elegir uno de la lista.
class CampoSugerencias extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final List<String> sugerencias;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;

  const CampoSugerencias({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.sugerencias = const [],
    this.validator,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.words,
  });

  void _seleccionar(BuildContext context, String valor) {
    controller.value = TextEditingValue(
      text: valor,
      selection: TextSelection.collapsed(offset: valor.length),
    );
    onChanged?.call(valor);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: sugerencias.isEmpty
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Ver sugerencias',
                icon: const Icon(Icons.arrow_drop_down),
                onSelected: (valor) => _seleccionar(context, valor),
                itemBuilder: (_) => sugerencias
                    .map(
                      (s) => PopupMenuItem<String>(
                        value: s,
                        child: Text(s),
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}
