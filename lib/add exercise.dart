import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:senoapp/view_exercise.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddExercisePage extends StatefulWidget {
  final String userId;
  const AddExercisePage({super.key, required this.userId});

  @override
  State<AddExercisePage> createState() => _AddExercisePageState();
}

class _AddExercisePageState extends State<AddExercisePage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController exerciseName = TextEditingController();
  TextEditingController duration = TextEditingController();
  TextEditingController notes = TextEditingController();
  bool loading = false;

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      // Ensure 24-hour format for easier backend processing, though you can adjust this.
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null) {
      // Format the TimeOfDay to a string "HH:MM" (e.g., "01:30")
      final String formattedTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        duration.text = formattedTime;
      });
    }
  }

  Future<void> addExercise() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      setState(() => loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Authentication or Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/add_exercise/");
      var response = await http.post(url, body: {
        "caretaker_id": caretakerId,
        "exercise_name": exerciseName.text.trim(),
        "duration": duration.text.trim(), // Send the HH:MM time string
        "notes": notes.text.trim(),
        'userid': widget.userId,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Exercise Added Successfully!")));
          // Use pushReplacement to replace the current route for a cleaner navigation flow
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (builder) =>  ViewExercisesPage(userId: widget.userId)));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Failed to Add: ${data["message"] ?? 'Unknown error'}")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Exercise"),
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
                  "Log New Exercise",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Exercise Name Field
                _buildValidatedTextField(
                  controller: exerciseName,
                  label: "Exercise Name",
                  icon: Icons.fitness_center,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Exercise name is required";
                    return null;
                  },
                ),

                // Duration Field (Time Picker)
                _buildValidatedTextField(
                  controller: duration,
                  label: "Duration (Hours:Minutes)",
                  icon: Icons.timer,
                  readOnly: true, // Prevent manual typing
                  onTap: () => _selectTime(context),
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Duration is required";
                    return null;
                  },
                ),

                // Notes Field
                _buildValidatedTextField(
                  controller: notes,
                  label: "Notes / Intensity",
                  icon: Icons.note_alt,
                  maxLines: 3,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Notes are required";
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Save Button
                loading
                    ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                    : ElevatedButton.icon(
                  onPressed: addExercise,
                  icon: const Icon(Icons.save),
                  label: const Text("Save Exercise"),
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
                const SizedBox(height: 15),

                // View Exercises Button
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) =>  ViewExercisesPage(userId: widget.userId)),
                    );
                  },
                  icon: Icon(Icons.list_alt, color: Colors.blue.shade700),
                  label: Text("View Exercises", style: TextStyle(color: Colors.blue.shade700)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: BorderSide(color: Colors.blue.shade700),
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

  Widget _buildValidatedTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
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
}