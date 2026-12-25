import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:hishab/core/theme/tokens.dart';

/// Wraps a screen's scaffold so its add button can step aside while the list
/// is read. Put [ScrollAwareFab] on the button itself.
///
/// Scrolling down hides the button, scrolling up brings it back, and it is
/// back at the top and at the bottom of the list. Without this the button sat
/// on top of the last amount on the right of a row (a transaction, a loan, an
/// account) for as long as that row was on the screen.
class ScrollAwareFabScope extends StatefulWidget {
  const ScrollAwareFabScope({required this.child, this.resetKey, super.key});

  final Widget child;

  /// When this changes the button comes back. The main tabs share one button,
  /// and a tab that was just opened has not been scrolled yet.
  final Object? resetKey;

  @override
  State<ScrollAwareFabScope> createState() => _ScrollAwareFabScopeState();
}

class _ScrollAwareFabScopeState extends State<ScrollAwareFabScope> {
  final _visible = ValueNotifier<bool>(true);

  @override
  void didUpdateWidget(ScrollAwareFabScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) _visible.value = true;
  }

  @override
  void dispose() {
    _visible.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    // A sideways strip (the accounts on Home, the filter chips) says nothing
    // about the list under it.
    if (metrics.axis != Axis.vertical) return false;
    if (notification is UserScrollNotification) {
      // This one is sent as the finger starts to move, before the list has:
      // the list is still at its end, so only the direction counts here.
      if (notification.direction == ScrollDirection.reverse) {
        _visible.value = false;
      } else if (notification.direction == ScrollDirection.forward) {
        _visible.value = true;
      }
    } else if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      // At either end there is room for the button: the lists keep space
      // under the last row for it.
      if (metrics.extentBefore == 0 || metrics.extentAfter == 0) {
        _visible.value = true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _FabVisibility(
      visible: _visible,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
    );
  }
}

class _FabVisibility extends InheritedWidget {
  const _FabVisibility({required this.visible, required super.child});

  final ValueNotifier<bool> visible;

  @override
  bool updateShouldNotify(_FabVisibility oldWidget) =>
      visible != oldWidget.visible;
}

/// An add button that is hidden while the list under it is scrolled down.
/// It stays as it is outside a [ScrollAwareFabScope].
class ScrollAwareFab extends StatelessWidget {
  const ScrollAwareFab({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .getInheritedWidgetOfExactType<_FabVisibility>()
        ?.visible;
    if (scope == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: scope,
      builder: (context, visible, child) => AnimatedScale(
        scale: visible ? 1 : 0,
        duration: Motion.quick,
        curve: Curves.easeOut,
        child: IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(excluding: !visible, child: child),
        ),
      ),
      child: child,
    );
  }
}
