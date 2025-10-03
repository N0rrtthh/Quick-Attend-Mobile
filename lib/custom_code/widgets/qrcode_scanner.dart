// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'index.dart'; // Imports other custom widgets
import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QrcodeScanner extends StatefulWidget {
  const QrcodeScanner({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<QrcodeScanner> createState() => _QrcodeScannerState();
}

class _QrcodeScannerState extends State<QrcodeScanner> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  bool isProcessing = false;
  String scannedSchedID = '';
  String scannedSubjName = '';
  Set<String> scannedIDs = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: QRView(
              key: qrKey,
              onQRViewCreated: _onQRViewCreated,
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: isProcessing
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text('Processing scan...'),
                      ],
                    )
                  : scannedSchedID.isNotEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Scanned SchedID: $scannedSchedID',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Subject Name: ${scannedSubjName.isNotEmpty ? scannedSubjName : 'Not Found'}',
                              style:
                                  TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Scan Date: ${_getFormattedDateTime()}',
                              style:
                                  TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                          ],
                        )
                      : const Text('Point your camera at a QR Code'),
            ),
          ),
        ],
      ),
    );
  }

  String _getFormattedDateTime() {
    DateTime now = DateTime.now();
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
  }

  void _onQRViewCreated(QRViewController controller) {
    setState(() {
      this.controller = controller;
    });

    controller.scannedDataStream.listen((scanData) async {
      if (isProcessing) return;
      setState(() {
        isProcessing = true;
      });

      try {
        final scannedText = scanData.code;
        if (scannedText == null) {
          _showError('Invalid QR Code: Data is null.');
          setState(() => isProcessing = false);
          return;
        }

        final result = _extractSchedData(scannedText);

        if (result['schedID'] == 'Unknown' ||
            result['subjname'] == 'Unknown' ||
            result['startdate'] == 'Unknown' ||
            result['enddate'] == 'Unknown') {
          _showError('Invalid QR Code: Required fields not found.');
        } else {
          final startDate =
              DateFormat('yyyy-MM-dd HH:mm:ss').parse(result['startdate']!);
          final endDate =
              DateFormat('yyyy-MM-dd HH:mm:ss').parse(result['enddate']!);
          final currentDate = DateTime.now();

          if (currentDate.isBefore(startDate)) {
            _showError('QR Code is not yet active.');
            await Future.delayed(Duration(seconds: 2));
          } else if (currentDate.isAfter(endDate)) {
            _showError('QR Code is expired.');
            await Future.delayed(Duration(seconds: 2));
          } else if (scannedIDs.contains(result['schedID'])) {
            _showError('QR Code has already been scanned.');
          } else {
            await _saveScanData(result['schedID']!, result['subjname']!);
            setState(() {
              scannedSchedID = result['schedID']!;
              scannedSubjName = result['subjname']!;
              scannedIDs.add(result['schedID']!);
            });

            await controller.pauseCamera();
          }
        }
      } catch (e) {
        _showError('An error occurred: $e');
      }

      setState(() {
        isProcessing = false;
      });
    });
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  Map<String, String?> _extractSchedData(String data) {
    final schedIDRegExp = RegExp(r"code:\s*([^\n]+)");
    final subjnameRegExp = RegExp(r"subject name:\s*([^\n]+)");
    final startDateRegExp = RegExp(r"startdate:\s*([^\n]+)");
    final endDateRegExp = RegExp(r"enddate:\s*([^\n]+)");

    final schedIDMatch = schedIDRegExp.firstMatch(data);
    final subjnameMatch = subjnameRegExp.firstMatch(data);
    final startDateMatch = startDateRegExp.firstMatch(data);
    final endDateMatch = endDateRegExp.firstMatch(data);

    return {
      'schedID': schedIDMatch?.group(1)?.trim() ?? 'Unknown',
      'subjname': subjnameMatch?.group(1)?.trim() ?? 'Unknown',
      'startdate': startDateMatch?.group(1)?.trim() ?? 'Unknown',
      'enddate': endDateMatch?.group(1)?.trim() ?? 'Unknown',
    };
  }

  Future<void> _saveScanData(String schedID, String subjname) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showError('User not authenticated.');
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        _showError('User document not found.');
        return;
      }

      final existingScan = await FirebaseFirestore.instance
          .collection('attendance')
          .where('schedID', isEqualTo: schedID)
          .where('userId', isEqualTo: user.uid)
          .get();

      if (existingScan.docs.isNotEmpty) {
        _showError('QR Code has already been scanned.');
        return;
      }

      final student_number = userDoc['student_number'] ?? 'N/A';
      final display_name = userDoc['display_name'] ?? 'Unknown';

      final scanDateTime =
          DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

      await FirebaseFirestore.instance.collection('attendance').add({
        'schedID': schedID,
        'subjname': subjname,
        'scanDateTime': scanDateTime,
        'userId': user.uid,
        'student_number': student_number,
        'display_name': display_name,
      });

      _showSuccess('Attendance marked successfully.');
    } catch (e) {
      _showError('Failed to save scan data: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: TextStyle(color: Colors.red))),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: TextStyle(color: Colors.green))),
    );
  }
}
