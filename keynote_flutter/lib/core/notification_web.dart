import 'dart:js_interop';

@JS('Notification.permission')
external JSString get _notificationPermission;

@JS('Notification.requestPermission')
external JSPromise<JSString> _requestNotificationPermission();

@JS('Notification')
extension type _JsNotification._(JSObject _) implements JSObject {
  external factory _JsNotification(
    JSString title, [
    _JsNotificationOptions options,
  ]);
  external set onclick(JSFunction? handler);
}

extension type _JsNotificationOptions._(JSObject _) implements JSObject {
  external factory _JsNotificationOptions({JSString? body});
}

@JS('window.Notification')
external JSAny? get _windowNotification;

bool isNotificationSupported() => _windowNotification != null;

Future<bool> requestNotificationPermission() async {
  if (!isNotificationSupported()) return false;
  try {
    final result = await _requestNotificationPermission().toDart;
    return result.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

void showSystemNotification(
  String title,
  String body, {
  void Function()? onTap,
}) {
  if (!isNotificationSupported()) return;
  try {
    if (_notificationPermission.toDart == 'granted') {
      final notification = _JsNotification(
        title.toJS,
        _JsNotificationOptions(body: body.toJS),
      );
      if (onTap != null) {
        notification.onclick = ((JSAny? _) {
          onTap();
        }).toJS;
      }
    }
  } catch (_) {}
}
