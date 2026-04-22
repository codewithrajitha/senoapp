import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MyComplaintsPage extends StatefulWidget {
  const MyComplaintsPage({super.key});

  @override
  State<MyComplaintsPage> createState() => _MyComplaintsPageState();
}

class _MyComplaintsPageState extends State<MyComplaintsPage> {
  List complaints = [];
  bool loading = true;
  final Color primaryColor = Colors.blue.shade700;
  final Color secondaryColor = Colors.blue.shade500;

  @override
  void initState() {
    super.initState();
    fetchMyComplaints();
  }

  Future<void> fetchMyComplaints() async {
    setState(() => loading = true);

    final sh = await SharedPreferences.getInstance();
    String baseUrl = sh.getString("url") ?? "";
    String userId = sh.getString("lid") ?? "";

    if (baseUrl.isEmpty || userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error: Base URL or Caretaker ID missing.")),
        );
      }
      setState(() => loading = false);
      return;
    }

    try {
      final res = await http.post(
        Uri.parse("$baseUrl/myapp/view_my_complaints/"),
        body: {
          'userid': userId,
        },
      );

      var data = json.decode(res.body);

      // Assuming the API returns a status key which can be a boolean or a string "success"
      bool statusSuccess = false;
      if (data["status"] is bool) {
        statusSuccess = data["status"];
      } else if (data["status"] is String) {
        statusSuccess = data["status"] == "success";
      }

      if (statusSuccess) {
        setState(() {
          complaints = data["data"] ?? [];
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Failed to load complaints")),
          );
        }
        setState(() {
          complaints = [];
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Network Error: $e")),
        );
      }
      setState(() {
        complaints = [];
      });
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Complaints"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: RefreshIndicator(
        onRefresh: fetchMyComplaints,
        color: primaryColor,
        child: loading
            ? Center(child: CircularProgressIndicator(color: primaryColor))
            : complaints.isEmpty
            ? Center(
          child: Text(
            "No Complaints Found",
            style: TextStyle(fontSize: 18, color: secondaryColor),
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: complaints.length,
          itemBuilder: (context, index) {
            final c = complaints[index];
            final complaintText = c["complaint"] ?? "N/A";
            final dateText = c['date'] ?? "N/A";
            final replyText = c['reply'] ?? "Awaiting Reply";

            return Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Complaint Title/Text
                    Text(
                      complaintText,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: primaryColor,
                      ),
                    ),
                    const Divider(height: 15),

                    // Date Submitted
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          "Submitted: $dateText",
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Reply Status
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: "Reply Status: ",
                            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                          ),
                          TextSpan(
                            text: replyText == "Awaiting Reply" ? "Pending" : "Replied",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: replyText == "Awaiting Reply" ? Colors.orange.shade800 : Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Reply Content
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: replyText == "Awaiting Reply" ? Colors.grey.shade100 : Colors.lightGreen.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.reply, size: 18, color: replyText == "Awaiting Reply" ? Colors.grey : Colors.green.shade700),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              replyText,
                              style: TextStyle(
                                fontStyle: replyText == "Awaiting Reply" ? FontStyle.italic : FontStyle.normal,
                                color: replyText == "Awaiting Reply" ? Colors.grey.shade600 : Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}