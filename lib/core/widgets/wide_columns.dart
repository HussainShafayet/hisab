import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/readable_width.dart';

/// The widest the two columns grow together.
const wideColumnsWidth = 1200.0;

/// One list on a phone: [lead], [body], then [tail]. On a wide screen two
/// columns that scroll on their own, [lead] and [tail] on the left and [body]
/// on the right.
class WideColumns extends StatelessWidget {
  const WideColumns({
    required this.body,
    this.lead = const [],
    this.tail = const [],
    super.key,
  });

  final List<Widget> lead;
  final List<Widget> body;
  final List<Widget> tail;

  /// Room below the last row so the add button never covers it.
  static const _padding = EdgeInsets.only(bottom: 96);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth <= wideScreen) {
          return ListView(
            padding: _padding,
            children: [...lead, ...body, ...tail],
          );
        }
        final width = math.min(box.maxWidth, wideColumnsWidth);
        final media = MediaQuery.of(context);
        Widget column(String key, List<Widget> children) => Expanded(
          // Cards measure themselves by their column.
          child: MediaQuery(
            data: media.copyWith(size: Size(width / 2, media.size.height)),
            child: ListView(
              key: ValueKey(key),
              primary: false,
              padding: _padding,
              children: children,
            ),
          ),
        );
        return Center(
          child: SizedBox(
            width: width,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                column('wide-left', [...lead, ...tail]),
                column('wide-right', body),
              ],
            ),
          ),
        );
      },
    );
  }
}
