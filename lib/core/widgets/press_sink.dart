import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// [child] sinks a little under the finger and comes back when it lifts, so a
/// card feels pressed. It only watches: the tap still belongs to the child. A
/// finger that starts to scroll lets go of the card. With animations off
/// nothing moves.
class PressSink extends StatefulWidget {
  const PressSink({required this.child, this.enabled = true, super.key});

  final Widget child;

  /// False for a card that does nothing when tapped.
  final bool enabled;

  @override
  State<PressSink> createState() => _PressSinkState();
}

class _PressSinkState extends State<PressSink> {
  Offset? _downAt;

  void _release() {
    if (_downAt != null) setState(() => _downAt = null);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        if (!widget.enabled || motionOff(context)) return;
        setState(() => _downAt = event.position);
      },
      onPointerMove: (event) {
        final from = _downAt;
        if (from != null && (event.position - from).distance > kTouchSlop) {
          _release();
        }
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _downAt == null ? 1 : 0.96,
        duration: Motion.quick,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
