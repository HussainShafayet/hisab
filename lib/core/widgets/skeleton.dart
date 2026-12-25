import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// The shape of a page while its data loads: a big card and some rows, with a
/// soft light passing over them. It waits a moment before it shows, so a page
/// that loads at once does not flicker, and stands still with animations off.
class PageSkeleton extends StatefulWidget {
  const PageSkeleton({super.key});

  @override
  State<PageSkeleton> createState() => _PageSkeletonState();
}

class _PageSkeletonState extends State<PageSkeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.scene,
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!motionOff(context)) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = colors.surfaceContainerHighest;
    final light = Color.lerp(base, colors.surface, 0.6)!;

    Widget block(double height, {double? width, BorderRadius? corners}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: base,
            borderRadius: corners ?? Corners.tiny,
          ),
        );

    final page = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          block(148, corners: Corners.hero),
          for (var i = 0; i < 6; i++)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Row(
                children: [
                  block(40, width: 40, corners: Corners.small),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: i.isEven ? 0.7 : 0.5,
                          child: block(12),
                        ),
                        const SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: i.isEven ? 0.4 : 0.3,
                          child: block(8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  block(12, width: 56),
                ],
              ),
            ),
        ],
      ),
    );

    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: motionOff(context) ? 1 : 0, end: 1),
        duration: Motion.normal,
        curve: const Interval(0.5, 1),
        builder: (context, shown, child) =>
            Opacity(opacity: shown, child: child),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final at = _controller.value * 3 - 1.5;
              return LinearGradient(
                begin: Alignment(at - 0.6, -0.2),
                end: Alignment(at + 0.6, 0.2),
                colors: [base, light, base],
              ).createShader(bounds);
            },
            child: child,
          ),
          // As much of it as fits; it never scrolls or overflows.
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: page,
          ),
        ),
      ),
    );
  }
}
