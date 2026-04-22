import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ForgotPasswordPage extends StatefulWidget {
  @override
  _ForgotPasswordPageState createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {

  final TextEditingController emailController = TextEditingController();

  Future<void> forgotPassword() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    if (baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Server URL not found")),
      );
      return;
    }

    String url = "$baseUrl/myapp/forgot_password/";

    try {

      var response = await http.post(
        Uri.parse(url),
        body: {
          "email": emailController.text.trim(),
        },
      );

      print("STATUS CODE: ${response.statusCode}");
      print("BODY: ${response.body}");

      if (response.statusCode == 200) {

        var data = json.decode(response.body);

        if (data["status"] == "ok") {

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Temporary password sent to email")),
          );

        } else if (data["status"] == "no") {

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Email not found")),
          );

        } else {

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Invalid request")),
          );

        }

      } else {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Server error")),
        );

      }

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Connection error")),
      );

    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Forgot Password")),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [

            TextField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: "Enter Email",
                border: OutlineInputBorder(),
              ),
            ),

            SizedBox(height: 20),

            ElevatedButton(
              onPressed: forgotPassword,
              child: Text("Reset Password"),
            ),

          ],
        ),
      ),
    );
  }
}