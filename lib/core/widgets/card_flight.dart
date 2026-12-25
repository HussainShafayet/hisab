import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/motion.dart';

/// A card that flies to its place on the next page, and back. The card in the
/// list and the one on the page it opens have the same [tag], for example
/// `account-3`; only one of a tag may be on a page. With animations off the
/// page simply opens.
///
/// The page must have the card in its very first frame, so it starts from what
/// the list already knows and does not wait for its own data.
class CardFlight extends StatelessWidget {
  const CardFlight({required this.tag, required this.child, super.key});

  final String tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return HeroMode(
      enabled: !motionOff(context),
      child: Hero(
        tag: tag,
        flightShuttleBuilder: (context, animation, direction, from, to) {
          final box = to.findRenderObject()! as RenderBox;
          // Laid out at its final size and scaled on the way, so nothing in
          // the card wraps or overflows while it flies.
          return FittedBox(
            key: ValueKey('flying-$tag'),
            fit: BoxFit.fill,
            child: SizedBox.fromSize(
              size: box.size,
              child: Material(
                type: MaterialType.transparency,
                child: (to.widget as Hero).child,
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }
}
