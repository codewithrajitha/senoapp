import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'edit health record.dart';

class ViewHealthRecordsPage extends StatefulWidget {
  final String userId;
  const ViewHealthRecordsPage({super.key, required this.userId});

  @override
  State<ViewHealthRecordsPage> createState() => _ViewHealthRecordsPageState();
}

class _ViewHealthRecordsPageState extends State<ViewHealthRecordsPage> {
  List records = [];
  bool isLoading = true;
  final Color primaryColor = Colors.blue.shade700;
  final Color secondaryColor = Colors.blue.shade600;

  @override
  void initState() {
    super.initState();
    fetchRecords();
  }

  Future<void> fetchRecords() async {
    setState(() {
      isLoading = true;
    });

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error or URL missing.")));
      }
      setState(() {
        isLoading = false;
        records = [];
      });
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/view_health_records/");

      var response = await http.post(url, body: {
        "userid": widget.userId,

      });
      var data = jsonDecode(response.body);

      setState(() {
        records = data["status"] == "success" ? data["data"] : [];
      });

      if (data["status"] != "success" && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(data["message"] ?? "Failed to load records")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> deleteRecord(String id) async {
    // Confirmation dialog before deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this health record?"),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    if (baseUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error: Base URL missing.")));
      }
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/delete_health_record/");
      var response = await http.post(url, body: {
        "record_id": id,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Record Deleted Successfully")),
          );
        }
        fetchRecords();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Failed to delete record")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Delete error: $e")));
      }
    }
  }

  Widget _buildDetailRow(String label, String content, IconData icon, {TextStyle? contentStyle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: secondaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: "$label: ",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                      fontSize: 15,
                    ),
                  ),
                  TextSpan(
                    text: content,
                    style: contentStyle ?? const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Health Records"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : records.isEmpty
          ? Center(
        child: Text(
          "No Health Records Found",
          style: TextStyle(fontSize: 18, color: secondaryColor),
        ),
      )
          : RefreshIndicator(
        onRefresh: fetchRecords,
        color: primaryColor,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: records.length,
          itemBuilder: (context, index) {
            final r = records[index];

            // Format date for better display, handling potential null/empty values gracefully
            String formattedDate = r['date'] ?? 'N/A';
            if (formattedDate.contains('T')) {
              // Assuming the date field might contain a full ISO timestamp
              formattedDate = formattedDate.split('T')[0];
            }


            return Card(
              elevation: 4,
              margin: const EdgeInsets.only(bottom: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header (Date)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Record Date: $formattedDate",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        // Display ID for troubleshooting/reference (optional)
                        // Text("ID: ${r['id']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    const Divider(height: 20),

                    // Health Metrics
                    _buildDetailRow("BP", r['bp'] ?? 'N/A', Icons.monitor_heart),
                    _buildDetailRow("Sugar", "${r['sugar'] ?? 'N/A'} mg/dL", Icons.opacity),
                    _buildDetailRow("Weight", "${r['weight'] ?? 'N/A'} kg", Icons.scale),

                    const SizedBox(height: 10),

                    // Note
                    _buildDetailRow(
                      "Note",
                      r['note'] ?? 'No notes recorded.',
                      Icons.sticky_note_2_outlined,
                      contentStyle: const TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Edit Button
                        IconButton(
                          icon: Icon(Icons.edit, color: secondaryColor),
                          tooltip: 'Edit Record',
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditHealthRecordPage(record: r),
                              ),
                            );
                            if (result == true) fetchRecords(); // Refresh if edit was successful
                          },
                        ),
                        // Delete Button
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Delete Record',
                          onPressed: () {
                            deleteRecord(r['id'].toString());
                          },
                        ),
                      ],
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