import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:flutter/services.dart';

class FlutterFaceApiWebPlugin {
  static void registerWith(Registrar registrar) {
    final channel = MethodChannel(
      'flutter_face_api',
      const StandardMethodCodec(),
      registrar,
    );
    channel.setMethodCallHandler((call) async {
      throw PlatformException(
        code: 'UNSUPPORTED',
        message: 'flutter_face_api is not supported on web.',
      );
    });
  }
}
