import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'edit medicine.dart';

class ViewMedicinePage extends StatefulWidget {
  final String userId;
  const ViewMedicinePage({super.key, required this.userId});

  @override
  State<ViewMedicinePage> createState() => _ViewMedicinePageState();
}

class _ViewMedicinePageState extends State<ViewMedicinePage> {
  List medicines = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMedicines();
  }

  Future<void> fetchMedicines() async {
    setState(() => isLoading = true);
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error or URL missing.")));
      }
      setState(() => isLoading = false);
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/view_medicine/");
      var response = await http.post(url, body: {"userid": widget.userId
      });
      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        setState(() {
          medicines = data["data"];
        });
      } else {
        setState(() {
          medicines = [];
        });
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Failed to fetch medicines.")));
        }
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteMedicine(String id) async {
    // Confirmation dialog before deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this medicine record?"),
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

    try {
      var url = Uri.parse("$baseUrl/myapp/delete_medicine/");
      var response = await http.post(url, body: {"medicine_id": id});
      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Deleted Successfully")));
        }
        fetchMedicines();
      } else {
        if(mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Delete Failed")));
        }
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Delete error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("View Medicines"),
        backgroundColor: Colors.blue.shade700, // Blue theme applied
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : medicines.isEmpty
          ? Center(
        child: Text(
          "No Medicine Records Found",
          style: TextStyle(fontSize: 18, color: Colors.blue.shade600),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: medicines.length,
        itemBuilder: (context, index) {
          var m = medicines[index];
          return Card(
            elevation: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              // Leading Icon
              leading: CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                child: Icon(Icons.medical_services, color: Colors.blue.shade700),
              ),

              // Title: Medicine Name
              title: Text(
                m["medicine_name"],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.black87,
                ),
              ),

              // Subtitle: Dosage, Instructions, Time
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Dosage: ${m['dosage']}", style: const TextStyle(color: Colors.black54, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text("Instructions: ${m['instructions']}", style: const TextStyle(color: Colors.black54, fontSize: 14)),
                    const SizedBox(height: 8),
                    // Highlight the time
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 16, color: Colors.indigo.shade600),
                        const SizedBox(width: 4),
                        Text(
                          "Time: ${m['time']}",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.indigo.shade800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Trailing Actions
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Edit Button
                  IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      tooltip: 'Edit Record',
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (builder) => EditMedicinePage(record: m)));
                      }),

                  // Delete Button
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    tooltip: 'Delete Record',
                    onPressed: () => deleteMedicine(m["id"].toString()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}