import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/transactions/domain/amount_calculator.dart';
import 'package:hishab/features/transactions/presentation/widgets/amount_text_formatter.dart';

/// The amount: a big field typed on the keyboard, with a button beside it
/// that switches to the calculator keypad. With the calculator the field only
/// shows what the keypad builds, and the result of a sum is shown below it.
class EntryAmountInput extends StatelessWidget {
  const EntryAmountInput({
    required this.controller,
    required this.focusNode,
    required this.color,
    required this.calculator,
    required this.keypadClosed,
    required this.keypadHere,
    required this.onTap,
    required this.autofocus,
    required this.onToggleCalculator,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Color color;
  final bool calculator;

  /// The calculator is on but its keypad is put away: show how to bring it
  /// back.
  final bool keypadClosed;

  /// The keypad is on screen and types here.
  final bool keypadHere;

  /// A tap on the amount, which opens the keypad again.
  final VoidCallback onTap;
  final bool autofocus;
  final VoidCallback onToggleCalculator;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  static final _operator = RegExp(r'[+\-×÷]');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineLarge?.tabular.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          // A ring says that this is where the keys type.
          ListenableBuilder(
            listenable: focusNode,
            builder: (context, child) => Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: Corners.card,
                border: Border.all(
                  width: 2,
                  color: keypadHere || (!calculator && focusNode.hasFocus)
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                ),
              ),
              padding: const EdgeInsets.only(left: 14, right: 2),
              child: child,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('amount-field'),
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    readOnly: calculator,
                    showCursor: !calculator,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: calculator
                        ? null
                        : [AmountTextFormatter()],
                    textInputAction: TextInputAction.done,
                    onTap: onTap,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    style: style,
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: style?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      prefixText: '৳ ',
                      prefixStyle: style,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (keypadClosed)
                  IconButton(
                    key: const ValueKey('amount-edit'),
                    tooltip: tr('Edit'),
                    onPressed: onTap,
                    icon: const Icon(Icons.dialpad),
                  ),
                IconButton(
                  key: const ValueKey('calculator-toggle'),
                  tooltip: calculator
                      ? tr('Type with the keyboard')
                      : tr('Use the calculator'),
                  isSelected: calculator,
                  icon: const Icon(Icons.calculate_outlined),
                  selectedIcon: const Icon(Icons.keyboard_alt_outlined),
                  onPressed: onToggleCalculator,
                ),
              ],
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final result = evaluateAmount(value.text);
              if (!_operator.hasMatch(value.text) || result == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '= ${formatPoisha(result)}',
                  key: const ValueKey('amount-result'),
                  style: theme.textTheme.titleMedium?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
