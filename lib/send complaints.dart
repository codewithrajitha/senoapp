import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:senoapp/view%20complaints.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SendcomplaintPage extends StatefulWidget {
  const SendcomplaintPage({super.key});

  @override
  State<SendcomplaintPage> createState() => _SendcomplaintPageState();
}

class _SendcomplaintPageState extends State<SendcomplaintPage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController complaintCtrl = TextEditingController();
  bool loading = false;
  final Color primaryColor = Colors.blue.shade700;

  Future<void> sendComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    final sh = await SharedPreferences.getInstance();
    String baseUrl = sh.getString("url") ?? "";
    String userId = sh.getString("lid") ?? "";

    if (baseUrl.isEmpty || userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error: Base URL or Caretaker ID missing.")),
        );
      }
      return;
    }

    setState(() => loading = true);

    try {
      final res = await http.post(
        Uri.parse("$baseUrl/myapp/send_complaint/"),
        body: {
          'caretaker_id': userId,
          'complaint': complaintCtrl.text.trim(),
        },
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        var data = jsonDecode(res.body);
        if (data["status"] == "success") {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Complaint submitted successfully!")),
            );
            complaintCtrl.clear();
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(data["message"] ?? "Failed to submit complaint")),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Server error: Status ${res.statusCode}")),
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
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Complaint'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: complaintCtrl,
                decoration: InputDecoration(
                  labelText: "Write your complaint or issue",
                  hintText: "E.g., The app crashed when viewing records...",
                  prefixIcon: Icon(Icons.feedback_outlined, color: primaryColor),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: primaryColor, width: 2),
                  ),
                ),
                maxLines: 6,
                validator: (value) => value!.isEmpty ? "Complaint cannot be empty" : null,
              ),
              const SizedBox(height: 30),

              ElevatedButton.icon(
                onPressed: loading ? null : sendComplaint,
                icon: loading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                )
                    : const Icon(Icons.send),
                label: Text(loading ? "Submitting..." : "Submit Complaint"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 15),

              OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () {
                  Navigator.push(context, MaterialPageRoute(builder: (builder) => const MyComplaintsPage()));
                },
                icon: Icon(Icons.list_alt, color: primaryColor),
                label: Text("View Submitted Complaints", style: TextStyle(color: primaryColor)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  side: BorderSide(color: primaryColor),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}