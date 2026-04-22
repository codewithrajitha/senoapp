// lib/prescription_review_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'view_medicine.dart';

class PrescriptionReviewScreen extends StatefulWidget {
  final String patientId;
  final List<Map<String, dynamic>> initialMedicines;
  final String imageUrl;
  final String baseUrl;

  const PrescriptionReviewScreen({
    super.key,
    required this.patientId,
    required this.initialMedicines,
    required this.imageUrl,
    required this.baseUrl,
  });

  @override
  State<PrescriptionReviewScreen> createState() => _PrescriptionReviewScreenState();
}

class _PrescriptionReviewScreenState extends State<PrescriptionReviewScreen> {
  late List<Map<String, dynamic>> _medicines;
  bool _isSaving = false;
  final Dio _dio = Dio();

  @override
  void initState() {
    super.initState();
    _medicines = widget.initialMedicines.map((m) => Map<String, dynamic>.from(m)).toList();
  }

  // Time picker helper
  Future<void> _pickTime(int index) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select Medicine Time',
    );

    if (picked != null && mounted) {
      setState(() {
        final hour = picked.hour.toString().padLeft(2, '0');
        final minute = picked.minute.toString().padLeft(2, '0');
        _medicines[index]['time'] = '$hour:$minute';
      });
    }
  }

  Future<void> _saveAll() async {
    setState(() => _isSaving = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? caretakerId = prefs.getString("lid");

      final response = await _dio.post(
        '${widget.baseUrl}/myapp/save_medicines/',
        data: {
          'patient_id': widget.patientId,
          'caretaker_id': caretakerId,
          'medicines': _medicines,
        },
      );

      if (response.statusCode == 200) {
        Fluttertoast.showToast(msg: "Medicines saved successfully!");
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => ViewMedicinePage(userId: widget.patientId)),
          );
        }
      } else {
        Fluttertoast.showToast(msg: "Save failed: ${response.data['message'] ?? 'Unknown error'}");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error saving: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Review Extracted Medicines"),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [


          Expanded(
            child: _medicines.isEmpty
                ? const Center(child: Text("No medicines were extracted"))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _medicines.length,
              itemBuilder: (context, index) {
                final med = _medicines[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Medicine ${index + 1}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 12),

                        // Medicine Name
                        TextFormField(
                          initialValue: med['medicine_name']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: "Medicine Name",
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) => med['medicine_name'] = v,
                        ),
                        const SizedBox(height: 12),

                        // Dosage
                        TextFormField(
                          initialValue: med['dosage']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: "Dosage",
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) => med['dosage'] = v,
                        ),
                        const SizedBox(height: 12),

                        // Instructions
                        TextFormField(
                          initialValue: med['instructions']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: "Instructions",
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                          onChanged: (v) => med['instructions'] = v,
                        ),
                        const SizedBox(height: 12),

                        // Time with Picker
                        TextFormField(
                          controller: TextEditingController(
                            text: med['time']?.toString() ?? '',
                          ),
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: "Time",
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.access_time),
                              onPressed: () => _pickTime(index),
                            ),
                          ),
                          onTap: () => _pickTime(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _isSaving || _medicines.isEmpty ? null : _saveAll,
              icon: _isSaving
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? "Saving..." : "Confirm & Save All"),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: Colors.blue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}