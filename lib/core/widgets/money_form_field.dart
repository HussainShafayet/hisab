import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/money.dart';

/// A text field for an amount in taka (or dollars, with [prefix]). Typed text
/// is read back with `parseTakaToPoisha`, which reads any amount with two
/// decimals.
class MoneyFormField extends StatelessWidget {
  const MoneyFormField({
    required this.controller,
    required this.label,
    this.allowNegative = false,
    this.isRequired = true,
    this.autofocus = false,
    this.onChanged,
    this.helperText,
    this.focusNode,
    this.prefix = '৳ ',
    this.suffixIcon,
    this.suffixIconConstraints,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool allowNegative;

  /// When false, an empty field is valid.
  final bool isRequired;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final String? helperText;
  final FocusNode? focusNode;

  /// Shown before the number: the taka sign, or `\$ ` for dollars.
  final String prefix;

  /// A button after the number, such as one that closes the field.
  final Widget? suffixIcon;

  /// How much room the [suffixIcon] takes; the default is a 48 dp square. A
  /// narrow field gives it less so the number keeps its room.
  final BoxConstraints? suffixIconConstraints;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      keyboardType: TextInputType.numberWithOptions(
        decimal: true,
        signed: allowNegative,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(allowNegative ? r'[0-9.,\-]' : r'[0-9.,]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        suffixIcon: suffixIcon,
        suffixIconConstraints: suffixIconConstraints,
        helperText: helperText,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return isRequired ? tr('Enter an amount') : null;
        if (parseTakaToPoisha(text) == null) {
          return tr('Enter a valid amount, like 1500 or 1500.50');
        }
        return null;
      },
    );
  }
}
