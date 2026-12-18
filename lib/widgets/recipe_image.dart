import 'package:flutter/material.dart';
import 'recipe_image_stub.dart'
    if (dart.library.js_interop) 'recipe_image_web.dart';

class RecipeImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const RecipeImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: const Color(0xFFFFF3E6),
      child: const Center(
        child: Icon(
          Icons.restaurant_menu_rounded,
          size: 36,
          color: Color(0xFFE07A38),
        ),
      ),
    );

    final child = url.trim().isEmpty
        ? fallback
        : SizedBox(
            width: width,
            height: height,
            child: buildPlatformImage(
              url: url,
              fit: fit,
              fallback: fallback,
            ),
          );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }
}
