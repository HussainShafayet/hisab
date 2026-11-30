import 'package:flutter/material.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';

/// A category's icon on a circle (or a rounded square) of its color.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    required this.icon,
    required this.color,
    this.radius = 20,
    this.square = false,
    super.key,
  });

  /// Icon key, see `categoryIcons`.
  final String icon;

  /// ARGB value.
  final int color;
  final double radius;

  /// A rounded square instead of a circle, as the lists draw it.
  final bool square;

  @override
  Widget build(BuildContext context) {
    final background = Color(color);
    final foreground =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black87;
    final mark = Icon(
      categoryIconFor(icon),
      color: foreground,
      size: radius * 1.1,
    );
    if (square) {
      return Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radius * 0.65),
        ),
        child: mark,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: mark,
    );
  }
}
