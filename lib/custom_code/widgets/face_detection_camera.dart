// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:flutter/foundation.dart';
import 'face_detection_camera_stub.dart'
    if (dart.library.io) 'face_detection_camera_native.dart';

class FaceDetectionCamera extends StatefulWidget {
  const FaceDetectionCamera({
    super.key,
    this.width,
    this.height,
    required this.userId,
    this.onSuccess,
    this.onFailed,
  });

  final double? width;
  final double? height;
  final String userId;
  final Future Function()? onSuccess;
  final Future Function()? onFailed;

  @override
  State<FaceDetectionCamera> createState() => _FaceDetectionCameraState();
}

class _FaceDetectionCameraState extends State<FaceDetectionCamera> {
  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: const Center(
          child: Text(
            'Face detection is not supported on web.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return buildNativeFaceDetection(context, widget);
  }
}
