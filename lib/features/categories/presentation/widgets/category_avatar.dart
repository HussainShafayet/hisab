import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';

/// A category's icon on a circle (or a rounded square) of its color. The icon
/// can be one of `categoryIcons`, an emoji, or a photo from the phone, which
/// fills the shape.
class CategoryAvatar extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final background = Color(color);
    final foreground =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black87;
    final photoId = imageOfIcon(icon);
    final photo = photoId == null
        ? null
        : ref.watch(categoryPhotoProvider(photoId)).value;
    final emoji = emojiOfIcon(icon);
    final Widget mark;
    if (photo != null) {
      final shape = square
          ? BorderRadius.circular(radius * 0.65)
          : BorderRadius.circular(radius);
      return ClipRRect(
        borderRadius: shape,
        child: Container(
          width: radius * 2,
          height: radius * 2,
          color: background,
          child: Image.memory(
            photo,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ),
      );
    } else if (emoji != null) {
      mark = Text(
        emoji,
        style: TextStyle(fontSize: radius * 1.05, height: 1.1),
        textAlign: TextAlign.center,
      );
    } else {
      mark = Icon(
        categoryIconFor(photoId == null ? icon : 'category'),
        color: foreground,
        size: radius * 1.1,
      );
    }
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
