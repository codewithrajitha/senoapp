import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:senoapp/view_food.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddFoodPage extends StatefulWidget {
  final String userId;
  const AddFoodPage({super.key, required this.userId});

  @override
  State<AddFoodPage> createState() => _AddFoodPageState();
}

class _AddFoodPageState extends State<AddFoodPage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController breakfast = TextEditingController();
  TextEditingController lunch = TextEditingController();
  TextEditingController dinner = TextEditingController();
  bool loading = false;

  Future<void> addFood() async {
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
      var url = Uri.parse("$baseUrl/myapp/add_food_details/");
      var response = await http.post(url, body: {
        "caretaker_id": caretakerId,
        "breakfast": breakfast.text.trim(),
        "lunch": lunch.text.trim(),
        "dinner": dinner.text.trim(),
        'userid': widget.userId,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Food Details Added Successfully!")));
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (builder) => ViewFoodPage(userId: widget.userId)));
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
    // Regex to allow letters, spaces, and commas, and ensure at least one non-space character
    final foodInputRegex = RegExp(r'^[a-zA-Z\s,]+$');
    const validationMessage = "Please use only letters, spaces, and commas.";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Food Details"),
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
                  "Log Daily Meals",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),

                // Breakfast Field
                _buildValidatedTextField(
                  controller: breakfast,
                  label: "Breakfast",
                  icon: Icons.free_breakfast,
                  maxLines: 3,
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
                  maxLines: 3,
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
                  maxLines: 3,
                  validator: (v) {
                    if (v!.trim().isEmpty) return "Dinner details are required";
                    if (!foodInputRegex.hasMatch(v.trim())) return validationMessage;
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Add Button
                loading
                    ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                    : ElevatedButton.icon(
                  onPressed: addFood,
                  icon: const Icon(Icons.add),
                  label: const Text("Save Food Details"),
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

                // View Food Details Button
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) =>  ViewFoodPage(userId: widget.userId)),
                    );
                  },
                  icon: Icon(Icons.list_alt, color: Colors.blue.shade700),
                  label: Text("View Food Details", style: TextStyle(color: Colors.blue.shade700)),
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
}