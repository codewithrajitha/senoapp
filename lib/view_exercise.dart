import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'edit excercise.dart';

class ViewExercisesPage extends StatefulWidget {
  final String userId;
  const ViewExercisesPage({super.key, required this.userId});

  @override
  State<ViewExercisesPage> createState() => _ViewExercisesPageState();
}

class _ViewExercisesPageState extends State<ViewExercisesPage> {
  List exercises = [];
  bool isLoading = true;
  final Color primaryColor = Colors.blue.shade700;
  final Color secondaryColor = Colors.blue.shade600;

  @override
  void initState() {
    super.initState();
    fetchExercises();
  }

  Future<void> fetchExercises() async {
    setState(() => isLoading = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error or URL missing.")));
      }
      setState(() => isLoading = false);
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/view_exercises/");
      var response = await http.post(url, body: {
        "caretaker_id": caretakerId,
      });

      var data = jsonDecode(response.body);

      setState(() {
        exercises = data["status"] == "success" ? data["data"] : [];
      });

      if (data["status"] != "success" && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Failed to fetch exercise records.")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Network Error: $e")));
      }
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteExercise(String id) async {
    // Confirmation dialog before deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this exercise record?"),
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
      var url = Uri.parse("$baseUrl/myapp/delete_exercise/");
      var response = await http.post(url, body: {"record_id": id});

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Exercise Deleted Successfully")));
        }
        fetchExercises();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(data["message"] ?? "Delete failed")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Delete error: $e")));
      }
    }
  }

  Widget _buildDetailRow(String label, String content, IconData icon) {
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
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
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
        title: const Text("Exercise Details"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : exercises.isEmpty
          ? Center(
        child: Text(
          "No Exercise Records Found",
          style: TextStyle(fontSize: 18, color: secondaryColor),
        ),
      )
          : RefreshIndicator(
        onRefresh: fetchExercises,
        color: primaryColor,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: exercises.length,
          itemBuilder: (context, index) {
            final e = exercises[index];

            return Card(
              elevation: 4,
              margin: const EdgeInsets.only(bottom: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e['exercise_name'] ?? 'Untitled Exercise',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const Divider(height: 20),

                    _buildDetailRow("Duration", e['duration'] ?? 'N/A', Icons.schedule),
                    _buildDetailRow("Notes", e['notes'] ?? 'No notes', Icons.sticky_note_2_outlined),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: secondaryColor),
                          tooltip: 'Edit Record',
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditExercisePage(record: e),
                              ),
                            );
                            if (result == true) fetchExercises();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Delete Record',
                          onPressed: () => deleteExercise(e['id'].toString()),
                        )
                      ],
                    )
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