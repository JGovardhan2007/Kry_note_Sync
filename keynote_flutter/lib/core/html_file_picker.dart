import 'html_file_picker_stub.dart'
    if (dart.library.js_interop) 'html_file_picker_web.dart'
    as impl;

typedef PickedHtmlFile = ({String fileName, String content});

/// Opens the native file picker for `.html` / `.htm` files and returns
/// the file name and UTF-8 text content, or `null` if cancelled/unsupported.
Future<PickedHtmlFile?> pickHtmlFile() => impl.pickHtmlFileImpl();
