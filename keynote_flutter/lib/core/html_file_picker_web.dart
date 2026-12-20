import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'html_file_picker.dart';

Future<PickedHtmlFile?> pickHtmlFileImpl() async {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = '.html,.htm,text/html';

  final completer = Completer<PickedHtmlFile?>();

  void finish(PickedHtmlFile? result) {
    if (!completer.isCompleted) {
      completer.complete(result);
    }
  }

  input.onChange.first.then((_) async {
    final files = input.files;
    if (files == null || files.length == 0) {
      finish(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      finish(null);
      return;
    }
    try {
      final jsText = await file.text().toDart;
      finish((fileName: file.name, content: jsText.toDart));
    } catch (_) {
      finish(null);
    }
  });

  // Handle cancel in browsers that fire focus back on window without onChange.
  web.EventStreamProviders.focusEvent.forTarget(web.window).first.then((_) {
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      final files = input.files;
      if (files == null || files.length == 0) {
        finish(null);
      }
    });
  });

  input.click();
  return completer.future;
}
