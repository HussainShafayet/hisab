import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/motion.dart';

/// An amount of taka that rolls from [from] to [poisha] when it first shows,
/// and from the old to the new value each time it changes. It is quick, so it
/// keeps up with a person typing.
class RollingAmount extends StatelessWidget {
  const RollingAmount({
    required this.from,
    required this.poisha,
    this.style,
    this.textKey,
    super.key,
  });

  final int from;
  final int poisha;
  final TextStyle? style;

  /// The key of the `Text` that shows the amount, for tests.
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    Widget text(int amount) =>
        Text(formatPoisha(amount), key: textKey, maxLines: 1, style: style);
    if (motionOff(context)) return text(poisha);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from.toDouble(), end: poisha.toDouble()),
      duration: Motion.normal,
      curve: Curves.easeOutCubic,
      builder: (context, amount, _) => text(amount.round()),
    );
  }
}

/// What an amount is now and what the entry being written makes of it:
/// "৳2,770.00 → ৳2,270.00". Shrinks to fit the room it gets.
class AmountShift extends StatelessWidget {
  const AmountShift({
    required this.before,
    required this.after,
    required this.beforeStyle,
    required this.afterStyle,
    this.warning,
    this.beforeKey,
    this.afterKey,
    super.key,
  });

  final int before;
  final int after;
  final TextStyle? beforeStyle;
  final TextStyle? afterStyle;

  /// Shown before the new amount, for one that needs a look.
  final Widget? warning;
  final Key? beforeKey;
  final Key? afterKey;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatPoisha(before), key: beforeKey, style: beforeStyle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              Icons.arrow_forward,
              size: 16,
              color: beforeStyle?.color,
            ),
          ),
          if (warning != null) ...[warning!, const SizedBox(width: 4)],
          RollingAmount(
            from: before,
            poisha: after,
            textKey: afterKey,
            style: afterStyle,
          ),
        ],
      ),
    );
  }
}

/// What the entry being written adds or takes: "+৳250.00". The account and the
/// category each carry one, and both hop at every change of the amount, so it
/// is seen that two totals move.
class ChangePill extends StatelessWidget {
  const ChangePill({
    required this.change,
    required this.color,
    required this.ground,
    this.textKey,
    super.key,
  });

  /// In poisha; nothing shows when it is zero.
  final int change;
  final Color color;
  final Color ground;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    if (change == 0) return const SizedBox.shrink();
    final pill = DecoratedBox(
      decoration: BoxDecoration(color: ground, borderRadius: Corners.small),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${change > 0 ? '+' : ''}${formatPoisha(change)}',
            key: textKey,
            style: Theme.of(context).textTheme.labelLarge?.tabular
                .copyWith(color: color),
          ),
        ),
      ),
    );
    if (motionOff(context)) return pill;
    return TweenAnimationBuilder<double>(
      key: ValueKey(change),
      tween: Tween(begin: 1.15, end: 1),
      duration: Motion.normal,
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: pill,
    );
  }
}

/// A bar with what was there already ([before]) and, in [addedColor], what the
/// entry being written adds up to [after]. Both are parts of the whole, 0 to 1.
class ShiftBar extends StatelessWidget {
  const ShiftBar({
    required this.before,
    required this.after,
    required this.color,
    required this.addedColor,
    required this.trackColor,
    super.key,
  });

  final double before;
  final double after;
  final Color color;
  final Color addedColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final start = before.clamp(0.0, 1.0);
    final end = after.clamp(0.0, 1.0);
    Widget part(double width, Color color) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: width,
      child: ColoredBox(color: color),
    );
    Widget bar(double end) => ClipRRect(
      borderRadius: Corners.tiny,
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: trackColor),
            part(end, addedColor),
            part(start < end ? start : end, color),
          ],
        ),
      ),
    );
    if (motionOff(context)) return bar(end);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: start, end: end),
      duration: Motion.normal,
      curve: Curves.easeOutCubic,
      builder: (context, end, _) => bar(end),
    );
  }
}
