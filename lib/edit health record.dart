import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EditHealthRecordPage extends StatefulWidget {
  final Map record;
  const EditHealthRecordPage({super.key, required this.record});

  @override
  State<EditHealthRecordPage> createState() => _EditHealthRecordPageState();
}

class _EditHealthRecordPageState extends State<EditHealthRecordPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController bpController;
  late TextEditingController sugarController;
  late TextEditingController weightController;
  late TextEditingController noteController;

  bool isLoading = false;
  final Color primaryColor = Colors.blue.shade700;

  @override
  void initState() {
    super.initState();

    // Initialize controllers with current record data, ensuring null safety
    bpController = TextEditingController(text: widget.record['bp']?.toString() ?? '');
    sugarController = TextEditingController(text: widget.record['sugar']?.toString() ?? '');
    weightController = TextEditingController(text: widget.record['weight']?.toString() ?? '');
    noteController = TextEditingController(text: widget.record['note']?.toString() ?? '');
  }

  Future<void> updateRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    if (baseUrl.isEmpty) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/edit_health_record/");
      var response = await http.post(url, body: {
        "record_id": widget.record['id']?.toString() ?? '',
        "bp": bpController.text.trim(),
        "sugar": sugarController.text.trim(),
        "weight": weightController.text.trim(),
        "note": noteController.text.trim(),
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Record Updated Successfully!")));
          // Pass 'true' back to indicate a successful update and trigger a refresh
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Update failed")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => isLoading = false);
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
    final numericRegex = RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$');
    if (!numericRegex.hasMatch(value.trim())) {
      return "$fieldName must be a valid number.";
    }
    return null;
  }

  // Validator for Blood Pressure (e.g., 120/80)
  String? _bpValidator(String? value) {
    if (value!.trim().isEmpty) return "Please enter Blood Pressure";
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
        title: const Text("Edit Health Record"),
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
                  "Update Vitals",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Blood Pressure Field
                _buildValidatedTextField(
                  controller: bpController,
                  label: "Blood Pressure (e.g., 120/80)",
                  icon: Icons.monitor_heart,
                  keyboardType: TextInputType.text,
                  validator: _bpValidator,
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

                // Update Button
                isLoading
                    ? Center(child: CircularProgressIndicator(color: primaryColor))
                    : ElevatedButton.icon(
                  onPressed: updateRecord,
                  icon: const Icon(Icons.update),
                  label: const Text("Update Record"),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}