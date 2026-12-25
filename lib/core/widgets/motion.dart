import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// True when the phone asks for no animations (a setting for people who feel
/// ill from motion, or who want to save battery), or Fun mode is switched off
/// in Settings. Every animation in the app skips straight to its end then.
/// The setting is read when an animation starts, not followed while it runs.
bool motionOff(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return true;
  try {
    final container = ProviderScope.containerOf(context, listen: false);
    return !container.read(preferencesProvider).funMode;
  } on StateError {
    // Without the app's providers (a widget on its own) Fun mode is on.
    return false;
  }
}

/// How many cards or rows at the top of a screen arrive one by one.
const arrivingCount = 7;

/// [child] arrives with a fade and a slide when it is among the first
/// [arrivingCount] of its screen, and is plain below them, so scrolling back
/// up never replays an animation.
Widget arriving(int index, Widget child) =>
    index < arrivingCount ? FadeSlideIn(index: index, child: child) : child;

/// An amount of taka that counts up to its value when it first shows, and
/// counts from the old to the new value when it changes.
class AnimatedAmount extends StatelessWidget {
  const AnimatedAmount({
    required this.poisha,
    this.style,
    this.textKey,
    super.key,
  });

  final int poisha;
  final TextStyle? style;

  /// The key of the `Text` that shows the amount, for tests.
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    return AnimatedFraction(
      value: poisha.toDouble(),
      duration: Motion.grow,
      builder: (context, value) =>
          Text(formatPoisha(value.round()), key: textKey, style: style),
    );
  }
}

/// Fades its child in while it slides up a little, [index] steps after the
/// first one, so a column of cards arrives one by one.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({required this.child, this.index = 0, super.key});

  final Widget child;

  /// 0 for the first card; later ones start a little later (up to 8 steps).
  final int index;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  static const _step = 70;
  static const _length = 420;

  late final AnimationController _controller;
  late final Animation<double> _curve;
  var _started = false;

  @override
  void initState() {
    super.initState();
    final delay = widget.index.clamp(0, 8) * _step;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _length + delay),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay / (_length + delay), 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _curve.value) * 18),
          child: child,
        ),
      ),
    );
  }
}

/// Builds with a number that eases from 0 to [value] when it first shows (and
/// from the old to the new value when it changes), for rings, bars and charts.
///
/// When it comes into view because the list was scrolled it starts at [value],
/// so scrolling (down, or back up) never plays it.
class AnimatedFraction extends StatefulWidget {
  const AnimatedFraction({
    required this.value,
    required this.builder,
    this.duration = Motion.grow,
    super.key,
  });

  final double value;
  final Widget Function(BuildContext context, double value) builder;
  final Duration duration;

  @override
  State<AnimatedFraction> createState() => _AnimatedFractionState();
}

class _AnimatedFractionState extends State<AnimatedFraction> {
  /// Whether the list around it was already scrolled when it was built.
  late final bool _scrolledTo;

  @override
  void initState() {
    super.initState();
    final position = context
        .findAncestorStateOfType<ScrollableState>()
        ?.position;
    _scrolledTo = position != null && position.hasPixels && position.pixels > 0;
  }

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return widget.builder(context, widget.value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _scrolledTo ? widget.value : 0, end: widget.value),
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => widget.builder(context, animated),
    );
  }
}
