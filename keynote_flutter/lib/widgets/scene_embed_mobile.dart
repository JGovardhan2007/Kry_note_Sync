import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget buildSandboxedEmbed({String? html, String? url}) {
  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!isMobile) {
    return Container(
      color: Colors.black26,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Text(
        url != null && url.isNotEmpty
            ? 'Interactive embed ready ($url)'
            : 'Interactive HTML5 widget ready',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
      ),
    );
  }
  return _MobileWebViewEmbed(html: html, url: url);
}

class _MobileWebViewEmbed extends StatefulWidget {
  const _MobileWebViewEmbed({this.html, this.url});

  final String? html;
  final String? url;

  @override
  State<_MobileWebViewEmbed> createState() => _MobileWebViewEmbedState();
}

class _MobileWebViewEmbedState extends State<_MobileWebViewEmbed> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent);
    _loadContent();
  }

  @override
  void didUpdateWidget(covariant _MobileWebViewEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html || oldWidget.url != widget.url) {
      _loadContent();
    }
  }

  void _loadContent() {
    if (widget.html != null && widget.html!.trim().isNotEmpty) {
      _controller.loadHtmlString(widget.html!);
    } else if (widget.url != null && widget.url!.trim().isNotEmpty) {
      final parsed = Uri.tryParse(widget.url!.trim());
      if (parsed != null) {
        _controller.loadRequest(parsed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
