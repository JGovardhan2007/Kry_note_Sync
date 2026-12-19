bool isNotificationSupported() => false;

Future<bool> requestNotificationPermission() async => true;

void showSystemNotification(
  String title,
  String body, {
  void Function()? onTap,
}) {}
