import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/transactions/presentation/widgets/amount_calculator_sheet.dart';

/// A controller that starts with [text] all selected, for a field that has the
/// cursor from the start: the first digit typed replaces what was filled in.
TextEditingController filledIn(String text) =>
    TextEditingController.fromValue(allSelected(text));

/// [text] with all of it selected.
TextEditingValue allSelected(String text) => TextEditingValue(
  text: text,
  selection: TextSelection(baseOffset: 0, extentOffset: text.length),
);

/// A text field for an amount in taka (or dollars, with [prefix]). Typed text
/// is read back with `parseTakaToPoisha`, which reads any amount with two
/// decimals. A calculator button after the number adds things up, unless the
/// field has a button of its own there.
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

  /// A button after the number in the place of the calculator, such as one that
  /// closes the field.
  final Widget? suffixIcon;

  /// How much room the [suffixIcon] takes; the default is a 48 dp square. A
  /// narrow field gives it less so the number keeps its room.
  final BoxConstraints? suffixIconConstraints;

  /// Opens the calculator on what is in the field and puts the result back.
  Future<void> _calculate(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final typed = controller.text.trim();
    final result = await showAmountCalculator(
      context,
      // The keypad has no sign to start with.
      initial: typed.startsWith('-') ? '' : typed,
      prefix: prefix,
      allowNegative: allowNegative,
    );
    if (result == null || !context.mounted) return;
    controller.text = result;
    controller.selection = TextSelection.collapsed(offset: result.length);
    onChanged?.call(result);
  }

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
        suffixIcon:
            suffixIcon ??
            IconButton(
              tooltip: tr('Calculator'),
              icon: const Icon(Icons.calculate_outlined),
              onPressed: () => _calculate(context),
            ),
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
