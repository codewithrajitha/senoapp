import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:senoapp/Userhome.dart';
import 'package:senoapp/caretakerhome.dart';
import 'package:senoapp/register.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import 'forgotpassword.dart';
import 'main.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  final Color primaryColor = Colors.blue.shade700;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final sh = await SharedPreferences.getInstance();
      String baseUrl = sh.getString("url") ?? "";

      if (baseUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Server URL not configured. Please set it on the initial page.")),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final response = await http.post(
        Uri.parse("$baseUrl/myapp/userslogin/"),
        body: {
          "username": _usernameController.text.trim(),
          "password": _passwordController.text.trim(),
        },
      );

      final data = json.decode(response.body);

      if (data['status'] == "success") {
        await sh.setString("lid", data['login_id']?.toString() ?? '');
        await sh.setString("usertype", data['usertype']?.toString() ?? '');

        if (mounted) {
          if (data['usertype'] == "Users") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const UserHomePage()),
            );
          } else if (data['usertype'] == "Caretaker") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const CareTakerHomePage()),
            );
          } else {
            // Handle unexpected user type gracefully
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Login successful, but user type is unrecognized.")),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? "Login failed. Check credentials.")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Connection failed. Check network or server status: $e")),
        );
      }
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Navigate back to the IP configuration page
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => IpPage()));
        return false; // Prevent default back navigation
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.people_alt,
                      size: 80,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Welcome Back",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 30),

                    // Username Field
                    TextFormField(
                      controller: _usernameController,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        labelText: "Username",
                        prefixIcon: Icon(Icons.person, color: primaryColor),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: primaryColor, width: 2),
                        ),
                      ),
                      validator: (value) =>
                      value == null || value.isEmpty ? "Please enter your username" : null,
                    ),

                    const SizedBox(height: 15),

                    // Password Field
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: "Password",
                        prefixIcon: Icon(Icons.lock, color: primaryColor),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: primaryColor, width: 2),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off : Icons.visibility,
                            color: primaryColor,
                          ),
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                      validator: (value) =>
                      value == null || value.isEmpty ? "Please enter your password" : null,
                    ),

                    const SizedBox(height: 30),

                    // Login Button
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _login,
                      icon: _isLoading
                          ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                      )
                          : const Icon(Icons.login),
                      label: Text(_isLoading ? "Logging In..." : "Login"),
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

                    const SizedBox(height: 20),

                    // Register Button
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                        Navigator.push(context, MaterialPageRoute(builder: (builder)=>ForgotPasswordPage()));
                      },
                      child: Text(
                        "Forgot Password",
                        style: TextStyle(color: primaryColor, fontSize: 16),
                      ),
                    ), TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                        Navigator.push(context, MaterialPageRoute(builder: (builder)=>CareTakerRegisterPage()));
                      },
                      child: Text(
                        "Register as Caretaker",
                        style: TextStyle(color: primaryColor, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}