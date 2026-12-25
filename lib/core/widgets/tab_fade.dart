import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// The five tabs' screens, only the one at [index] showing. Every tab stays
/// built (its scroll place and back stack are kept, as with an
/// `IndexedStack`), and the tab you switch to fades in and rises a little,
/// instead of jumping in. With animations off it simply appears.
class TabFade extends StatefulWidget {
  const TabFade({required this.index, required this.children, super.key});

  /// Which of [children] shows.
  final int index;
  final List<Widget> children;

  @override
  State<TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<TabFade> with SingleTickerProviderStateMixin {
  // Short, so the tab is ready to use almost at once.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.normal,
    value: 1,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _rise = Tween(
    begin: const Offset(0, 0.02),
    end: Offset.zero,
  ).animate(_curve);

  @override
  void didUpdateWidget(TabFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (motionOff(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: _rise,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              // A tab out of sight is not drawn, tapped or ticking, but it is
              // kept, so it comes back as you left it.
              Offstage(
                offstage: i != widget.index,
                child: TickerMode(
                  enabled: i == widget.index,
                  child: widget.children[i],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
