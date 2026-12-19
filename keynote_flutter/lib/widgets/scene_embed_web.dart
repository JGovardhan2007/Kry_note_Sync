import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

int _nextViewId = 0;

Widget buildSandboxedEmbed({String? html, String? url}) {
  final viewType = 'sync-embed-${_nextViewId++}';
  ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
    final iframe = web.HTMLIFrameElement()
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.backgroundColor = 'transparent';
    iframe.setAttribute('sandbox', 'allow-scripts allow-same-origin');
    if (html != null && html.trim().isNotEmpty) {
      iframe.srcdoc = html as dynamic;
    } else if (url != null && url.trim().isNotEmpty) {
      iframe.src = url.trim();
    }
    return iframe;
  });
  return HtmlElementView(viewType: viewType);
}
