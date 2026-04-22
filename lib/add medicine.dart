// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:senoapp/view_medicine.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// class AddMedicinePage extends StatefulWidget {
//   final String userId;
//   const AddMedicinePage({super.key, required this.userId});
//
//   @override
//   State<AddMedicinePage> createState() => _AddMedicinePageState();
// }
//
// class _AddMedicinePageState extends State<AddMedicinePage> {
//   final _formKey = GlobalKey<FormState>();
//   TextEditingController medicineName = TextEditingController();
//   TextEditingController dosage = TextEditingController();
//   TextEditingController instructions = TextEditingController();
//   TextEditingController time = TextEditingController();
//
//   Future<void> selectTime() async {
//     TimeOfDay? pickedTime = await showTimePicker(
//       context: context,
//       initialTime: TimeOfDay.now(),
//       helpText: 'Select Administration Time',
//       builder: (context, child) {
//         return Theme(
//           data: ThemeData.light().copyWith(
//             colorScheme: ColorScheme.light(
//               primary: Colors.blue.shade700, // Header background color
//               onPrimary: Colors.white, // Header text color
//               surface: Colors.white, // Dialog background color
//               onSurface: Colors.black87, // Text color
//             ),
//             buttonTheme: const ButtonThemeData(
//               textTheme: ButtonTextTheme.primary,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//
//     if (pickedTime != null) {
//       setState(() {
//         final hour = pickedTime.hour.toString().padLeft(2, '0');
//         final minute = pickedTime.minute.toString().padLeft(2, '0');
//         time.text = "$hour:$minute";
//       });
//     }
//   }
//
//   Future<void> addMedicine() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }
//
//     SharedPreferences prefs = await SharedPreferences.getInstance();
//     String? caretakerId = prefs.getString("lid");
//     String baseUrl = prefs.getString("url") ?? "";
//
//     if (caretakerId == null || baseUrl.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Authentication error or URL missing.")));
//       return;
//     }
//
//     try {
//       var url = Uri.parse("$baseUrl/myapp/add_medicine/");
//       var response = await http.post(url, body: {
//         "caretaker_id": caretakerId,
//         "medicine_name": medicineName.text.trim(),
//         "dosage": dosage.text.trim(),
//         "instructions": instructions.text.trim(),
//         "time": time.text.trim(),
//         'userid': widget.userId,
//       });
//
//       var data = jsonDecode(response.body);
//
//       if (data["status"] == "success") {
//         ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text("Medicine Added Successfully!")));
//         // Navigate to View Medicine page after success
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(
//             builder: (builder) => ViewMedicinePage(userId: widget.userId),
//           ),
//         );
//
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text("Failed to Add: ${data["message"] ?? 'Unknown error'}")));
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("Network Error: $e")));
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Add New Medicine"),
//         backgroundColor: Colors.blue,
//         foregroundColor: Colors.white,
//         elevation: 0,
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Form(
//           key: _formKey,
//           child: SingleChildScrollView(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 const Text(
//                   "Enter Medicine Details",
//                   style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
//                   textAlign: TextAlign.center,
//                 ),
//                 const SizedBox(height: 25),
//
//                 // Medicine Name Field
//                 _buildValidatedTextField(
//                   controller: medicineName,
//                   label: "Medicine Name",
//                   icon: Icons.medication,
//                   validator: (v) {
//                     if (v!.trim().isEmpty) return "Medicine name is required";
//                     return null;
//                   },
//                 ),
//
//                 // Dosage Field
//                 _buildValidatedTextField(
//                   controller: dosage,
//                   label: "Dosage (e.g., 1 tablet, 5mg)",
//                   icon: Icons.local_hospital,
//                   validator: (v) {
//                     if (v!.trim().isEmpty) return "Dosage is required";
//                     return null;
//                   },
//                 ),
//
//                 // Instructions Field
//                 _buildValidatedTextField(
//                   controller: instructions,
//                   label: "Instructions (e.g., Before food, once daily)",
//                   icon: Icons.notes,
//                   maxLines: 3,
//                   validator: (v) {
//                     if (v!.trim().isEmpty) return "Instructions are required";
//                     return null;
//                   },
//                 ),
//
//                 // Time Picker Field
//                 _buildTimePickerField(
//                   controller: time,
//                   label: "Medicine Taking Time",
//                   icon: Icons.access_time,
//                   onTap: selectTime,
//                   validator: (v) {
//                     if (v!.trim().isEmpty) return "Time is required";
//                     return null;
//                   },
//                 ),
//
//                 const SizedBox(height: 30),
//
//                 // Save Button
//                 ElevatedButton.icon(
//                   onPressed: addMedicine,
//                   icon: const Icon(Icons.save),
//                   label: const Text("Save Medicine"),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.blue,
//                     foregroundColor: Colors.white,
//                     padding: const EdgeInsets.symmetric(vertical: 15),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//
//                 // View Medicines Button
//                 OutlinedButton.icon(
//                   onPressed: () {
//                     // Navigate to View Medicine page
//                     Navigator.pushReplacement(
//                       context,
//                       MaterialPageRoute(
//                         builder: (builder) => ViewMedicinePage(userId: widget.userId),
//                       ),
//                     );
//
//                   },
//                   icon: const Icon(Icons.list_alt, color: Colors.blue),
//                   label: const Text("View All Medicines", style: TextStyle(color: Colors.blue)),
//                   style: OutlinedButton.styleFrom(
//                     padding: const EdgeInsets.symmetric(vertical: 15),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     side: const BorderSide(color: Colors.blue),
//                     textStyle: const TextStyle(fontSize: 16),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildValidatedTextField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     int maxLines = 1,
//     String? Function(String?)? validator,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 20),
//       child: TextFormField(
//         controller: controller,
//         maxLines: maxLines,
//         decoration: InputDecoration(
//           labelText: label,
//           prefixIcon: Icon(icon, color: Colors.blue),
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: const BorderSide(color: Colors.blue, width: 2),
//           ),
//         ),
//         validator: validator,
//       ),
//     );
//   }
//
//   Widget _buildTimePickerField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     required VoidCallback onTap,
//     String? Function(String?)? validator,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 20),
//       child: TextFormField(
//         controller: controller,
//         readOnly: true,
//         decoration: InputDecoration(
//           labelText: label,
//           hintText: "Tap to select time (HH:MM)",
//           prefixIcon: Icon(icon, color: Colors.blue),
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: const BorderSide(color: Colors.blue
//                 , width: 2),
//           ),
//         ),
//         onTap: onTap,
//         validator: validator,
//       ),
//     );
//   }
// }




import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:senoapp/prescription_review_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'view_medicine.dart'; // your existing view page

class AddMedicinePage extends StatefulWidget {
  final String userId;
  const AddMedicinePage({super.key, required this.userId});

  @override
  State<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends State<AddMedicinePage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController medicineName = TextEditingController();
  TextEditingController dosage = TextEditingController();
  TextEditingController instructions = TextEditingController();
  TextEditingController time = TextEditingController();

  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();
  final Dio _dio = Dio();

  // ────────────────────────────────────────────────
  // Existing time picker (unchanged)
  // ────────────────────────────────────────────────
  Future<void> selectTime() async {
    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select Administration Time',
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue.shade700,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
            buttonTheme: const ButtonThemeData(textTheme: ButtonTextTheme.primary),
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

  // ────────────────────────────────────────────────
  // NEW: Upload prescription & auto-fill
  // ────────────────────────────────────────────────
  Future<void> _uploadPrescriptionAndAutoAdd() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() => _isUploading = true);

      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? caretakerId = prefs.getString("lid");
      String baseUrl = prefs.getString("url") ?? "";

      if (caretakerId == null || baseUrl.isEmpty) {
        Fluttertoast.showToast(msg: "Authentication or URL missing");
        return;
      }

      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(
          picked.path,
          filename: path.basename(picked.path),
        ),
        'patient_id': widget.userId,
      });

      final response = await _dio.post(
        '$baseUrl/myapp/upload_prescription/',  // ← your existing endpoint
        data: formData,
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final List<dynamic> medicinesJson = data['medicines'] ?? [];

        if (medicinesJson.isNotEmpty) {
          // Navigate to review page
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PrescriptionReviewScreen(
                patientId: widget.userId,
                initialMedicines: medicinesJson.cast<Map<String, dynamic>>(),
                imageUrl: data['image_url'] ?? '',
                baseUrl: baseUrl,
              ),
            ),
          );
        } else {
          Fluttertoast.showToast(msg: "No medicines detected in prescription");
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

  // ────────────────────────────────────────────────
  // Existing manual add medicine (unchanged)
  // ────────────────────────────────────────────────
  Future<void> addMedicine() async {
    if (!_formKey.currentState!.validate()) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Authentication error or URL missing.")),
      );
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/add_medicine/");
      var response = await http.post(url, body: {
        "caretaker_id": caretakerId,
        "medicine_name": medicineName.text.trim(),
        "dosage": dosage.text.trim(),
        "instructions": instructions.text.trim(),
        "time": time.text.trim(),
        'userid': widget.userId,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Medicine Added Successfully!")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ViewMedicinePage(userId: widget.userId),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed: ${data["message"] ?? 'Unknown error'}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Network Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add New Medicine"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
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
                  "Enter Medicine Details",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // ─── Manual entry fields (unchanged) ───
                _buildValidatedTextField(
                  controller: medicineName,
                  label: "Medicine Name",
                  icon: Icons.medication,
                  validator: (v) => v!.trim().isEmpty ? "Medicine name is required" : null,
                ),

                _buildValidatedTextField(
                  controller: dosage,
                  label: "Dosage (e.g., 1 tablet, 5mg)",
                  icon: Icons.local_hospital,
                  validator: (v) => v!.trim().isEmpty ? "Dosage is required" : null,
                ),

                _buildValidatedTextField(
                  controller: instructions,
                  label: "Instructions (e.g., Before food, once daily)",
                  icon: Icons.notes,
                  maxLines: 3,
                  validator: (v) => v!.trim().isEmpty ? "Instructions are required" : null,
                ),

                _buildTimePickerField(
                  controller: time,
                  label: "Medicine Taking Time",
                  icon: Icons.access_time,
                  onTap: selectTime,
                  validator: (v) => v!.trim().isEmpty ? "Time is required" : null,
                ),

                const SizedBox(height: 30),

                // Save manual entry
                ElevatedButton.icon(
                  onPressed: addMedicine,
                  icon: const Icon(Icons.save),
                  label: const Text("Save Medicine"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),

                const SizedBox(height: 20),

                // ─── NEW: Upload Prescription Button ───
                OutlinedButton.icon(
                  onPressed: _isUploading ? null : _uploadPrescriptionAndAutoAdd,
                  icon: _isUploading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                      : const Icon(Icons.upload_file, color: Colors.deepPurple),
                  label: Text(
                    _isUploading ? "Processing..." : "Upload Prescription (Auto Add)",
                    style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.deepPurple, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),

                const SizedBox(height: 20),

                // View medicines button (unchanged)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ViewMedicinePage(userId: widget.userId),
                      ),
                    );
                  },
                  icon: const Icon(Icons.list_alt, color: Colors.blue),
                  label: const Text("View All Medicines", style: TextStyle(color: Colors.blue)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    side: const BorderSide(color: Colors.blue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Your existing helper methods (unchanged) ───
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
          prefixIcon: Icon(icon, color: Colors.blue),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.blue, width: 2),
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
          prefixIcon: Icon(icon, color: Colors.blue),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.blue, width: 2),
          ),
        ),
        onTap: onTap,
        validator: validator,
      ),
    );
  }
}