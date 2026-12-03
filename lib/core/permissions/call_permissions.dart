import 'package:permission_handler/permission_handler.dart';

class CallPermissions {
  static Future<bool> request() async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();

    final cameraGranted = statuses[Permission.camera]?.isGranted ?? false;

    final microphoneGranted =
        statuses[Permission.microphone]?.isGranted ?? false;

    return cameraGranted && microphoneGranted;
  }
}
