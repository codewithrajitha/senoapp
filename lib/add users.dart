import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AddUserPage extends StatefulWidget {
  const AddUserPage({super.key});

  @override
  State<AddUserPage> createState() => _AddUserPageState();
}

class _AddUserPageState extends State<AddUserPage> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final age = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final place = TextEditingController();
  final district = TextEditingController();
  final state = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();

  bool loading = false;

  // State for Gender dropdown
  String? selectedGender;
  final List<String> genders = ['Male', 'Female', 'Other'];

  Future<void> addUser() async {
    if (!_formKey.currentState!.validate()) return;

    // Check if gender is selected
    if (selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a gender.")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final sh = await SharedPreferences.getInstance();
      String baseUrl = sh.getString("url") ?? "";
      String uid = sh.getString("lid") ?? "";

      final response = await http.post(
        Uri.parse("$baseUrl/myapp/add_user/"),
        body: {
          "name": name.text.trim(),
          "age": age.text.trim(),
          "gender": selectedGender, // Use selectedGender
          "phone": phone.text.trim(),
          "email": email.text.trim(),
          "place": place.text.trim(),
          "district": district.text.trim(),
          "state": state.text.trim(),
          "username": username.text.trim(),
          "password": password.text.trim(),
          'login_id': uid,
        },
      );

      var data = json.decode(response.body);

      if (data['status'] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User added successfully!")),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Failed to add user.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("An error occurred: $e")),
      );
    }

    setState(() => loading = false);
  }

  // Common input field widget with enhanced styling and validation
  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool isPassword = false,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        // Use the provided validator if available, otherwise use a default empty check
        validator: validator ?? (v) => v!.isEmpty ? "Please enter the $label" : null,
      ),
    );
  }

  // Widget for Gender dropdown
  Widget buildGenderDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(
          labelText: 'Gender',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        value: selectedGender,
        hint: const Text("Select Gender"),
        items: genders.map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: (String? newValue) {
          setState(() {
            selectedGender = newValue;
          });
        },
        validator: (v) => v == null ? "Please select a gender" : null,
      ),
    );
  }

  // Section Header for better organization
  Widget buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 15, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue.shade800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Regex for Full Name: letters and spaces only
    final nameRegex = RegExp(r'^[a-zA-Z\s]+$');
    // Regex for Phone Number: 10 digits starting with 6, 7, 8, or 9
    final phoneRegex = RegExp(r'^[6-9]\d{9}$');
    // Regex for Username: letters and numbers only
    final usernameRegex = RegExp(r'^[a-zA-Z0-9]+$');
    // Regex for Password: minimum 8 characters, includes letters, numbers, and special characters
    final passwordRegex = RegExp(r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[@$!%*#?&])[A-Za-z\d@$!%*#?&]{8,}$');


    return Scaffold(
      appBar: AppBar(
        title: const Text("Add New User"),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Personal Information Section
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildSectionHeader("Personal Information"),
                      const Divider(color: Colors.grey),

                      buildTextField(
                        controller: name,
                        label: "Full Name",
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the full name";
                          if (!nameRegex.hasMatch(v)) return "Full Name must contain only letters and spaces";
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: age,
                        label: "Age",
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the age";
                          final ageValue = int.tryParse(v);
                          if (ageValue == null || ageValue <= 0 || ageValue > 120) {
                            return "Enter a valid age (1-120)";
                          }
                          return null;
                        },
                      ),

                      buildGenderDropdown(),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 2. Contact Information Section
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildSectionHeader("Contact & Address"),
                      const Divider(color: Colors.grey),

                      buildTextField(
                        controller: phone,
                        label: "Phone Number",
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the phone number";
                          if (!phoneRegex.hasMatch(v)) {
                            return "Enter a valid 10-digit phone number (starts with 6-9)";
                          }
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: email,
                        label: "Email Address",
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the email";
                          // Improved email validation check
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                            return "Enter a valid email address";
                          }
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: place,
                        label: "Place/City",
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the place";
                          if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                            return "Place can contain only letters and spaces";
                          }
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: district,
                        label: "District",
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the district";
                          if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                            return "District can contain only letters and spaces";
                          }
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: state,
                        label: "State",
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter the state";
                          if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                            return "State can contain only letters and spaces";
                          }
                          return null;
                        },
                      ),

                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 3. Account Credentials Section
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildSectionHeader("Account Credentials"),
                      const Divider(color: Colors.grey),

                      buildTextField(
                        controller: username,
                        label: "Username",
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter a username";
                          if (!usernameRegex.hasMatch(v)) return "Username must contain only letters and numbers";
                          return null;
                        },
                      ),

                      buildTextField(
                        controller: password,
                        label: "Password",
                        isPassword: true,
                        validator: (v) {
                          if (v!.isEmpty) return "Please enter a password";
                          if (!passwordRegex.hasMatch(v)) {
                            return "Must be at least 8 characters and include letters, numbers, and special characters";
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: loading ? null : addUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 5,
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Add User Account",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}