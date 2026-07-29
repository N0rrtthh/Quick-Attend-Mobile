// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'index.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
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
  final MobileScannerController scannerController = MobileScannerController();

  bool isProcessing = false;
  String scannedSchedID = '';
  String scannedSubjName = '';
  final Set<String> scannedIDs = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: MobileScanner(
              controller: scannerController,
              onDetect: (BarcodeCapture capture) {
                if (isProcessing) return;
                if (capture.barcodes.isEmpty) return;

                final String? scannedText = capture.barcodes.first.rawValue;

                if (scannedText == null || scannedText.isEmpty) {
                  _showError('Invalid QR Code');
                  return;
                }

                _handleScannedText(scannedText);
              },
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: isProcessing
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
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
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Subject Name: $scannedSubjName',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Scan Date: ${_getFormattedDateTime()}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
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

  Future<void> _handleScannedText(String scannedText) async {
    setState(() => isProcessing = true);

    try {
      final result = _extractSchedData(scannedText);

      if (result.values.any((v) => v == 'Unknown')) {
        _showError('Invalid QR Code: Required fields not found.');
        return;
      }

      final startDate =
          DateFormat('yyyy-MM-dd HH:mm:ss').parse(result['startdate']!);
      final endDate =
          DateFormat('yyyy-MM-dd HH:mm:ss').parse(result['enddate']!);
      final now = DateTime.now();

      if (now.isBefore(startDate)) {
        _showError('QR Code is not yet active.');
      } else if (now.isAfter(endDate)) {
        _showError('QR Code is expired.');
      } else if (scannedIDs.contains(result['schedID'])) {
        _showError('QR Code has already been scanned.');
      } else {
        await _saveScanData(result['schedID']!, result['subjname']!);

        setState(() {
          scannedSchedID = result['schedID']!;
          scannedSubjName = result['subjname']!;
          scannedIDs.add(result['schedID']!);
        });

        await scannerController.stop();
      }
    } catch (e) {
      _showError('An error occurred: $e');
    }

    setState(() => isProcessing = false);
  }

  String _getFormattedDateTime() {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
  }

  Map<String, String?> _extractSchedData(String data) {
    final schedIDRegExp = RegExp(r"code:\s*([^\n]+)");
    final subjnameRegExp = RegExp(r"subject name:\s*([^\n]+)");
    final startDateRegExp = RegExp(r"startdate:\s*([^\n]+)");
    final endDateRegExp = RegExp(r"enddate:\s*([^\n]+)");

    return {
      'schedID': schedIDRegExp.firstMatch(data)?.group(1)?.trim() ?? 'Unknown',
      'subjname':
          subjnameRegExp.firstMatch(data)?.group(1)?.trim() ?? 'Unknown',
      'startdate':
          startDateRegExp.firstMatch(data)?.group(1)?.trim() ?? 'Unknown',
      'enddate': endDateRegExp.firstMatch(data)?.group(1)?.trim() ?? 'Unknown',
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

      await FirebaseFirestore.instance.collection('attendance').add({
        'schedID': schedID,
        'subjname': subjname,
        'scanDateTime':
            DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
        'userId': user.uid,
        'student_number': userDoc['student_number'] ?? 'N/A',
        'display_name': userDoc['display_name'] ?? 'Unknown',
      });

      _showSuccess('Attendance marked successfully.');
    } catch (e) {
      _showError('Failed to save scan data: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }
}
