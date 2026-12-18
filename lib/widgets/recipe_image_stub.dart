import 'package:flutter/material.dart';

Widget buildPlatformImage({
  required String url,
  required BoxFit fit,
  required Widget fallback,
}) {
  return Image.network(
    url,
    fit: fit,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (_, _, _) => fallback,
  );
}
