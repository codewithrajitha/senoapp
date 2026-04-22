import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'login.dart';

class CareTakerRegisterPage extends StatefulWidget {
  const CareTakerRegisterPage({super.key});

  @override
  State<CareTakerRegisterPage> createState() => _CareTakerRegisterPageState();
}

class _CareTakerRegisterPageState extends State<CareTakerRegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _age = TextEditingController();
  final _email = TextEditingController();
  final _place = TextEditingController();
  final _district = TextEditingController();
  final _state = TextEditingController();
  final _phone = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  String? _selectedGender; // State variable for dropdown

  bool _isLoading = false;
  bool _obscurePassword = true;
  final Color primaryColor = Colors.blue.shade700;
  final List<String> _genderOptions = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _email.dispose();
    _place.dispose();
    _district.dispose();
    _state.dispose();
    _phone.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGender == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select your Gender")),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final sh = await SharedPreferences.getInstance();
      String baseUrl = sh.getString("url") ?? "";

      if (baseUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Server URL not configured.")),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final response = await http.post(
        Uri.parse("$baseUrl/myapp/register_CareTaker/"),
        body: {
          "name": _name.text.trim(),
          "age": _age.text.trim(),
          "gender": _selectedGender!.trim(),
          "email": _email.text.trim(),
          "place": _place.text.trim(),
          "district": _district.text.trim(),
          "state": _state.text.trim(),
          "phone": _phone.text.trim(),
          "username": _username.text.trim(),
          "password": _password.text.trim(),
        },
      );

      final data = json.decode(response.body);

      if (data['status'] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Registration successful! You can now log in.")),
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Registration failed")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Network Error: $e")),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool isPassword = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: isPassword ? _obscurePassword : false,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: primaryColor),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 2),
          ),
          suffixIcon: isPassword
              ? IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off : Icons.visibility,
              color: primaryColor,
            ),
            onPressed: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
          )
              : null,
        ),
        validator: validator ??
                (v) =>
            v == null || v.isEmpty ? "Please enter $label" : null,
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: _selectedGender,
        decoration: InputDecoration(
          labelText: 'Gender',
          prefixIcon: Icon(Icons.people_alt, color: primaryColor),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 2),
          ),
        ),
        items: _genderOptions.map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: (String? newValue) {
          setState(() {
            _selectedGender = newValue;
          });
        },
        validator: (value) => value == null ? 'Please select your Gender' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Caregiver Registration"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Text(
                "Personal Details",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Divider(height: 20, thickness: 1),

              // Personal Fields
              _buildField(
                label: "Full Name",
                controller: _name,
                icon: Icons.person,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Full Name";
                  if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) return "Name can only contain letters and spaces";
                  return null;
                },
              ),
              _buildField(
                label: "Age",
                controller: _age,
                icon: Icons.cake,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Age";
                  if (int.tryParse(v) == null || int.parse(v) < 18 || int.parse(v) > 99) return "Enter valid age (18-99)";
                  return null;
                },
              ),
              _buildGenderDropdown(),

              _buildField(
                label: "Email",
                controller: _email,
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Email";
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) return "Enter a valid email address";
                  return null;
                },
              ),
              _buildField(
                label: "Phone Number",
                controller: _phone,
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Phone Number";
                  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(v)) return "Phone must be 10 digits and start with 6, 7, 8, or 9";
                  return null;
                },
              ),

              const SizedBox(height: 10),
              const Text(
                "Address Details",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Divider(height: 20, thickness: 1),

              _buildField(
                label: "Place",
                controller: _place,
                icon: Icons.location_on,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Place";
                  if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                    return "Place can contain only letters and spaces";
                  }
                  return null;
                },
              ),

              _buildField(
                label: "District",
                controller: _district,
                icon: Icons.location_city,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter District";
                  if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                    return "District can contain only letters and spaces";
                  }
                  return null;
                },
              ),

              _buildField(
                label: "State",
                controller: _state,
                icon: Icons.map,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter State";
                  if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v)) {
                    return "State can contain only letters and spaces";
                  }
                  return null;
                },
              ),


              const SizedBox(height: 10),
              const Text(
                "Account Credentials",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Divider(height: 20, thickness: 1),

              _buildField(
                label: "Username",
                controller: _username,
                icon: Icons.account_circle,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter Username";
                  if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(v)) return "Username can only contain letters and numbers";
                  return null;
                },
              ),
              _buildField(
                label: "Password",
                controller: _password,
                icon: Icons.lock,
                isPassword: true,
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter password";
                  if (v.length < 8) return "Password must be at least 8 characters";
                  if (!RegExp(r'^(?=.*[a-zA-Z])(?=.*\d)(?=.*[\W_]).{8,}$').hasMatch(v)) {
                    return "Password must include letters, numbers, and special characters";
                  }
                  return null;
                },
              ),

              const SizedBox(height: 30),

              ElevatedButton.icon(
                onPressed: _isLoading ? null : _register,
                icon: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                )
                    : const Icon(Icons.person_add),
                label: Text(_isLoading ? "Registering..." : "Register"),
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
    );
  }
}