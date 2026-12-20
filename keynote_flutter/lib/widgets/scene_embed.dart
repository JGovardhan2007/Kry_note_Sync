import 'dart:convert';

import 'package:flutter/material.dart';

import 'scene_embed_mobile.dart'
    if (dart.library.js_interop) 'scene_embed_web.dart'
    as impl;

/// Builds a transparent `<model-viewer>` HTML page for `.glb` / `.gltf` URLs.
String buildModelViewerHtml(String modelUrl) {
  final escapedUrl = const HtmlEscape().convert(modelUrl.trim());
  return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <script type="module" src="https://ajax.googleapis.com/ajax/libs/model-viewer/3.5.0/model-viewer.min.js"></script>
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: transparent; overflow: hidden; }
    model-viewer { width: 100%; height: 100%; background-color: transparent; --poster-color: transparent; }
  </style>
</head>
<body>
  <model-viewer
    src="$escapedUrl"
    auto-rotate
    camera-controls
    shadow-intensity="1"
    exposure="1.05"
    interaction-prompt="none">
  </model-viewer>
</body>
</html>
''';
}

/// Renders either raw self-contained HTML/JS or an external URL inside a
/// sandboxed viewport that blends into SYNC glass cards.
class SandboxedSceneEmbed extends StatelessWidget {
  const SandboxedSceneEmbed({
    super.key,
    this.html,
    this.url,
    this.height = 280,
    this.borderRadius = 18,
  });

  final String? html;
  final String? url;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: impl.buildSandboxedEmbed(html: html, url: url),
      ),
    );
  }
}
