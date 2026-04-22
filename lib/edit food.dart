import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EditFoodPage extends StatefulWidget {
  final Map record;

  const EditFoodPage({super.key, required this.record});

  @override
  State<EditFoodPage> createState() => _EditFoodPageState();
}

class _EditFoodPageState extends State<EditFoodPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController breakfast;
  late TextEditingController lunch;
  late TextEditingController dinner;

  bool loading = false;

  // Regex to allow letters, spaces, and commas
  final foodInputRegex = RegExp(r'^[a-zA-Z\s,]+$');
  final validationMessage = "Please use only letters, spaces, and commas.";


  @override
  void initState() {
    super.initState();
    // Initialize controllers with existing data, defaulting to empty string if null
    breakfast = TextEditingController(text: widget.record["breakfast"] ?? '');
    lunch = TextEditingController(text: widget.record["lunch"] ?? '');
    dinner = TextEditingController(text: widget.record["dinner"] ?? '');
  }

  Future<void> updateFood() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    if (baseUrl.isEmpty) {
      setState(() => loading = false);
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/update_food_details/");
      var response = await http.post(url, body: {
        "record_id": widget.record["id"].toString(),
        "breakfast": breakfast.text.trim(),
        "lunch": lunch.text.trim(),
        "dinner": dinner.text.trim(),
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Updated Successfully")));
          Navigator.pop(context, true); // Pop with 'true' to indicate success and trigger refresh
        }
      } else {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Update Failed")));
        }
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Food Details"),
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
                  "Modify Meal Details",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Breakfast Field
                _buildValidatedTextField(
                  controller: breakfast,
                  label: "Breakfast",
                  icon: Icons.free_breakfast,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Breakfast details are required";
                    if (!foodInputRegex.hasMatch(v.trim())) return validationMessage;
                    return null;
                  },
                ),

                // Lunch Field
                _buildValidatedTextField(
                  controller: lunch,
                  label: "Lunch",
                  icon: Icons.local_dining,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Lunch details are required";
                    if (!foodInputRegex.hasMatch(v.trim())) return validationMessage;
                    return null;
                  },
                ),

                // Dinner Field
                _buildValidatedTextField(
                  controller: dinner,
                  label: "Dinner",
                  icon: Icons.dinner_dining,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Dinner details are required";
                    if (!foodInputRegex.hasMatch(v.trim())) return validationMessage;
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Update Button
                loading
                    ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                    : ElevatedButton.icon(
                  onPressed: updateFood,
                  icon: const Icon(Icons.update),
                  label: const Text("Update Food Details"),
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
    int maxLines = 3, // Set maxLines to 3 for food descriptions
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: TextInputType.multiline,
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