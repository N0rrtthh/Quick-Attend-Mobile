import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'create_face_widget.dart' show CreateFaceWidget;
import 'package:flutter/material.dart';

class CreateFaceModel extends FlutterFlowModel<CreateFaceWidget> {
  ///  Local state fields for this page.

  String? tempPhoto;

  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  bool isDataUploading_uploadDataZ8p = false;
  FFUploadedFile uploadedLocalFile_uploadDataZ8p =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');

  bool isDataUploading_uploadDataNej = false;
  FFUploadedFile uploadedLocalFile_uploadDataNej =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');
  String uploadedFileUrl_uploadDataNej = '';

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
