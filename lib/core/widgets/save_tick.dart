import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';

/// A short tick in the middle of the screen with a light vibration: what was
/// written is saved. It stays a moment even when the screen that saved has
/// closed, and takes no taps. With animations off on the phone, only the
/// vibration.
void showSaveTick(BuildContext context) {
  // Not waited for: saving must not hang on the phone's vibration.
  unawaited(HapticFeedback.lightImpact());
  if (MediaQuery.disableAnimationsOf(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => SaveTick(onDone: () => entry.remove()));
  overlay.insert(entry);
}

/// The tick itself: it grows in, rests and fades, then calls [onDone].
class SaveTick extends StatefulWidget {
  const SaveTick({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<SaveTick> createState() => _SaveTickState();
}

class _SaveTickState extends State<SaveTick>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.grow,
  );
  late final _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 20),
    TweenSequenceItem(tween: ConstantTween(1), weight: 55),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 25),
  ]).animate(_controller);
  late final _scale = Tween<double>(begin: 0.6, end: 1).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeOutBack),
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: tr('Saved'),
        child: Center(
          child: FadeTransition(
            opacity: _opacity,
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check, size: 56, color: colors.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
