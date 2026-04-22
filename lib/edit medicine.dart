import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EditMedicinePage extends StatefulWidget {
  final Map record;
  const EditMedicinePage({super.key, required this.record});

  @override
  State<EditMedicinePage> createState() => _EditMedicinePageState();
}

class _EditMedicinePageState extends State<EditMedicinePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController medicineName;
  late TextEditingController dosage;
  late TextEditingController instructions;
  late TextEditingController time;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    medicineName = TextEditingController(text: widget.record["medicine_name"] ?? '');
    dosage = TextEditingController(text: widget.record["dosage"] ?? '');
    instructions = TextEditingController(text: widget.record["instructions"] ?? '');
    time = TextEditingController(text: widget.record["time"] ?? '');
  }

  Future<void> selectTime() async {
    // Parse current time for initial selection if possible
    TimeOfDay initialTime;
    try {
      final parts = time.text.split(':');
      if (parts.length == 2) {
        initialTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      } else {
        initialTime = TimeOfDay.now();
      }
    } catch (_) {
      initialTime = TimeOfDay.now();
    }

    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: 'Select Administration Time',
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue.shade700, // Header background color
              onPrimary: Colors.white, // Header text color
              surface: Colors.white, // Dialog background color
              onSurface: Colors.black87, // Text color
            ),
            buttonTheme: const ButtonThemeData(
              textTheme: ButtonTextTheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime != null) {
      setState(() {
        final hour = pickedTime.hour.toString().padLeft(2, '0');
        final minute = pickedTime.minute.toString().padLeft(2, '0');
        time.text = "$hour:$minute";
      });
    }
  }

  Future<void> updateMedicine() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => isLoading = true);
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    if (baseUrl.isEmpty) {
      setState(() => isLoading = false);
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/update_medicine/");
      var response = await http.post(url, body: {
        "medicine_id": widget.record["id"].toString(),
        "medicine_name": medicineName.text.trim(),
        "dosage": dosage.text.trim(),
        "instructions": instructions.text.trim(),
        "time": time.text.trim(),
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Updated Successfully")));
          Navigator.pop(context, true); // Pop with 'true' to indicate success
        }
      } else {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Update Failed: ${data["message"] ?? 'Unknown error'}")));
        }
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Medicine"),
        backgroundColor: Colors.blue.shade700, // Blue theme
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Modify Medicine Details",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Medicine Name Field
                _buildValidatedTextField(
                  controller: medicineName,
                  label: "Medicine Name",
                  icon: Icons.medication,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Medicine name is required";
                    return null;
                  },
                ),

                // Dosage Field
                _buildValidatedTextField(
                  controller: dosage,
                  label: "Dosage (e.g., 1 tablet, 5mg)",
                  icon: Icons.local_hospital,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Dosage is required";
                    return null;
                  },
                ),

                // Instructions Field
                _buildValidatedTextField(
                  controller: instructions,
                  label: "Instructions (e.g., Before food, once daily)",
                  icon: Icons.notes,
                  maxLines: 3,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Instructions are required";
                    return null;
                  },
                ),

                // Time Picker Field
                _buildTimePickerField(
                  controller: time,
                  label: "Time of Administration",
                  icon: Icons.access_time,
                  onTap: selectTime,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Time is required";
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Update Button
                isLoading
                    ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                    : ElevatedButton.icon(
                  onPressed: updateMedicine,
                  icon: const Icon(Icons.update),
                  label: const Text("Update Medicine"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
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

  Widget _buildValidatedTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.blue.shade700),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
          ),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildTimePickerField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          hintText: "Tap to select time (HH:MM)",
          prefixIcon: Icon(icon, color: Colors.blue.shade700),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
          ),
        ),
        onTap: onTap,
        validator: validator,
      ),
    );
  }
}