import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:senoapp/view_health_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddHealthRecordPage extends StatefulWidget {
  final String userId;
  const AddHealthRecordPage({super.key, required this.userId});

  @override
  State<AddHealthRecordPage> createState() => _AddHealthRecordPageState();
}

class _AddHealthRecordPageState extends State<AddHealthRecordPage> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController bpController = TextEditingController();
  TextEditingController sugarController = TextEditingController();
  TextEditingController weightController = TextEditingController();
  TextEditingController noteController = TextEditingController();

  bool isLoading = false;
  final Color primaryColor = Colors.blue.shade700;

  Future<void> addHealthRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
    });

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Authentication or Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/add_health_record/");

      var response = await http.post(url, body: {
        "caretaker_id": caretakerId,
        "bp": bpController.text.trim(),
        "sugar": sugarController.text.trim(),
        "weight": weightController.text.trim(),
        "note": noteController.text.trim(),
        'userid': widget.userId,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Health Record Added Successfully")));
          // Use pushReplacement to replace the current route
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (builder) => ViewHealthRecordsPage(userId: widget.userId)));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Failed to Add Record")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Helper widget for consistent text field styling and validation
  Widget _buildValidatedTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: primaryColor),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 2),
          ),
        ),
        validator: validator,
      ),
    );
  }

  // Validator for ensuring input is a valid number (integer or decimal)
  String? _numericValidator(String? value, String fieldName) {
    if (value!.trim().isEmpty) return "Please enter $fieldName";
    // Check if the input is a valid number (integer or decimal)
    final numericRegex = RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$');
    if (!numericRegex.hasMatch(value.trim())) {
      return "$fieldName must be a valid number.";
    }
    return null;
  }

  // New validator for Blood Pressure (e.g., 120/80)
  String? _bpValidator(String? value) {
    if (value!.trim().isEmpty) return "Please enter Blood Pressure";
    // Regex to allow digits and a single forward slash (e.g., 120/80, 135/95)
    final bpRegex = RegExp(r'^\d{1,3}/\d{1,3}$');
    if (!bpRegex.hasMatch(value.trim())) {
      return "Format must be like '120/80'.";
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Health Record"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Input Vital Signs",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Blood Pressure Field - UPDATED VALIDATOR
                _buildValidatedTextField(
                  controller: bpController,
                  label: "Blood Pressure (e.g., 120/80)",
                  icon: Icons.monitor_heart,
                  keyboardType: TextInputType.text, // Allowing slash
                  validator: _bpValidator, // Use the new specialized validator
                ),

                // Sugar Level Field
                _buildValidatedTextField(
                  controller: sugarController,
                  label: "Sugar Level (mg/dL)",
                  icon: Icons.opacity,
                  keyboardType: TextInputType.number,
                  validator: (value) => _numericValidator(value, "Sugar Level"),
                ),

                // Weight Field
                _buildValidatedTextField(
                  controller: weightController,
                  label: "Weight (kg)",
                  icon: Icons.scale,
                  keyboardType: TextInputType.number,
                  validator: (value) => _numericValidator(value, "Weight"),
                ),

                // Note Field
                _buildValidatedTextField(
                  controller: noteController,
                  label: "Note (Observations/Mood)",
                  icon: Icons.edit_note,
                  keyboardType: TextInputType.multiline,
                  validator: (value) => value!.isEmpty ? "Enter Note" : null,
                ),

                const SizedBox(height: 30),

                // Add Record Button
                isLoading
                    ? Center(child: CircularProgressIndicator(color: primaryColor))
                    : ElevatedButton.icon(
                  onPressed: addHealthRecord,
                  icon: const Icon(Icons.add_chart),
                  label: const Text("Add Record"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 15),

                // View Record Button
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (builder) => ViewHealthRecordsPage(userId: widget.userId)));
                  },
                  icon: Icon(Icons.history, color: primaryColor),
                  label: Text("View Records", style: TextStyle(color: primaryColor)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: BorderSide(color: primaryColor),
                    textStyle: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}