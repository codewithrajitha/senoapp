import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

import 'prescription_review_screen.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final int patientId;
  final String apiBaseUrl;

  const PrescriptionUploadScreen({
    super.key,
    required this.patientId,
    this.apiBaseUrl = 'http://your-server-ip-or-domain:8000',
  });

  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();
  final Dio _dio = Dio();

  Future<void> _pickImageAndUpload() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() => _isUploading = true);

      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(
          picked.path,
          filename: path.basename(picked.path),
        ),
        'patient_id': widget.patientId.toString(),
      });

      final response = await _dio.post(
        '${widget.apiBaseUrl}/api/upload-prescription/',
        data: formData,
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final List<dynamic> medicinesJson = data['medicines'] ?? [];
        final String? imageUrl = data['image_url'];

        if (medicinesJson.isNotEmpty && mounted) {
          // Navigator.push(
          //   context,
          //   MaterialPageRoute(
          //     builder: (_) => PrescriptionReviewScreen(
          //       patientId: widget.patientId,
          //       initialMedicines: medicinesJson.cast<Map<String, dynamic>>(),
          //       imageUrl: imageUrl ?? '',
          //       apiBaseUrl: widget.apiBaseUrl,
          //     ),
          //   ),
          // );
        } else {
          Fluttertoast.showToast(msg: "No medicines were detected");
        }
      } else {
        Fluttertoast.showToast(msg: "Upload failed • ${response.statusCode}");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e", toastLength: Toast.LENGTH_LONG);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Prescription')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 100, color: Colors.blueGrey),
              const SizedBox(height: 32),
              const Text(
                "Upload Patient's Prescription",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                "Select a clear photo from gallery.\nWe'll try to read the medicines automatically.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 48),
              FilledButton.icon(
                onPressed: _isUploading ? null : _pickImageAndUpload,
                icon: _isUploading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white),
                )
                    : const Icon(Icons.upload_file),
                label: Text(_isUploading ? 'Uploading...' : 'Choose Image'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}