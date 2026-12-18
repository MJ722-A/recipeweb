import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredViewTypes = <String>{};

Widget buildPlatformImage({
  required String url,
  required BoxFit fit,
  required Widget fallback,
}) {
  final fitCss = fit == BoxFit.contain ? 'contain' : 'cover';
  final viewType = 'recipe-img-${url.hashCode}-$fitCss';

  if (!_registeredViewTypes.contains(viewType)) {
    _registeredViewTypes.add(viewType);
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final img = web.HTMLImageElement()
        ..src = url
        ..alt = '레시피 이미지'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = fitCss
        ..style.display = 'block'
        ..style.pointerEvents = 'none';

      img.onerror = ((web.Event event) {
        img.style.display = 'none';
      }).toJS;

      return img;
    });
  }

  return Stack(
    fit: StackFit.expand,
    children: [
      fallback,
      HtmlElementView(viewType: viewType),
    ],
  );
}
