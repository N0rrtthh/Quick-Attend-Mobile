import 'dart:io';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_face_api/flutter_face_api.dart';
import 'package:logger/logger.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'face_detection_camera.dart';

Widget buildNativeFaceDetection(
    BuildContext context, FaceDetectionCamera widget) {
  return _NativeFaceDetectionCamera(
    width: widget.width,
    height: widget.height,
    userId: widget.userId,
    onSuccess: widget.onSuccess,
    onFailed: widget.onFailed,
  );
}

class _NativeFaceDetectionCamera extends StatefulWidget {
  const _NativeFaceDetectionCamera({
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
  State<_NativeFaceDetectionCamera> createState() =>
      _NativeFaceDetectionCameraState();
}

class _NativeFaceDetectionCameraState
    extends State<_NativeFaceDetectionCamera> {
  CameraController? _controller;
  bool _isProcessing = false;
  String? _errorMessage;
  bool _isBackNavigationDisabled = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      _showError('Camera initialization error: $e');
    }
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _verifyFace() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      _showError('Camera not initialized');
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final image = await _controller!.takePicture();

      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('Upload')
          .select('photo_url')
          .eq('user_name', widget.userId)
          .single();

      final storedPhotoUrl = response['photo_url'] as String;

      final isMatch = await _compareFaces(image.path, storedPhotoUrl);

      if (isMatch) {
        await widget.onSuccess?.call();
        setState(() {
          _isBackNavigationDisabled = true;
        });
      } else {
        _showError('Face verification failed - Please try again');
        await widget.onFailed?.call();
      }
    } catch (e) {
      _showError('Error: $e');
      await widget.onFailed?.call();
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<bool> _compareFaces(
      String sourceImagePath, String targetImageUrl) async {
    try {
      final sourceImage = await File(sourceImagePath).readAsBytes();
      final targetResponse = await http.get(Uri.parse(targetImageUrl));
      if (targetResponse.statusCode != 200) {
        throw Exception('Failed to fetch target image');
      }
      final targetImage = targetResponse.bodyBytes;

      final sourceFace = MatchFacesImage(sourceImage, ImageType.PRINTED);
      final targetFace = MatchFacesImage(targetImage, ImageType.PRINTED);

      final request = MatchFacesRequest([sourceFace, targetFace]);
      final response = await FaceSDK.instance.matchFaces(request);
      final split =
          await FaceSDK.instance.splitComparedFaces(response.results, 0.75);
      final match = split.matchedFaces;

      if (match.isNotEmpty) {
        final similarity = match[0].similarity * 100;
        return similarity >= 80.0;
      } else {
        return false;
      }
    } catch (e) {
      _showError('Face comparison error: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !_isBackNavigationDisabled,
      child: Column(
        children: [
          Expanded(
            child: _controller?.value.isInitialized == true
                ? Stack(
                    children: [
                      CameraPreview(_controller!),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    ],
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Colors.red),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _verifyFace,
              child: Text(_isProcessing ? 'Verifying...' : 'Verify Face'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
