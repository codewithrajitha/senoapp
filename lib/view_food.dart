import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'edit food.dart';

class ViewFoodPage extends StatefulWidget {
  final String userId;
  const ViewFoodPage({super.key, required this.userId});

  @override
  State<ViewFoodPage> createState() => _ViewFoodPageState();
}

class _ViewFoodPageState extends State<ViewFoodPage> {
  List records = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchFood();
  }

  Future<void> fetchFood() async {
    setState(() => loading = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? caretakerId = prefs.getString("lid");
    String baseUrl = prefs.getString("url") ?? "";

    if (caretakerId == null || baseUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error or URL missing.")));
      }
      setState(() => loading = false);
      return;
    }

    try {
      var url = Uri.parse("$baseUrl/myapp/view_food_details/");
      var response = await http.post(url, body: {
        "userid": widget.userId

      });

      var data = jsonDecode(response.body);

      setState(() {
        records = data["status"] == "success" ? data["data"] : [];
      });
      if (data["status"] != "success" && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Failed to fetch food records.")));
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

  Future<void> deleteFood(String id) async {
    // Confirmation dialog before deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this food record?"),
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
      var url = Uri.parse("$baseUrl/myapp/delete_food_details/");
      var response = await http.post(url, body: {
        "record_id": id,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Deleted Successfully")));
        }
        fetchFood();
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

  Widget _buildMealEntry(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$title:",
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: Colors.blue.shade600,
            ),
          ),
          Text(
            content.isEmpty ? "No details recorded" : content,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Food Details"),
        backgroundColor: Colors.blue.shade700, // Blue theme applied
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : records.isEmpty
          ? Center(
        child: Text(
          "No Food Records Found",
          style: TextStyle(fontSize: 18, color: Colors.blue.shade600),
        ),
      )
          : RefreshIndicator(
        onRefresh: fetchFood,
        color: Colors.blue.shade700,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: records.length,
          itemBuilder: (context, i) {
            var r = records[i];
            return Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row / Title
                    Row(
                      children: [
                        Icon(Icons.restaurant_menu, color: Colors.blue.shade700, size: 28),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Food Log Entry #${i + 1}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.blue.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    // Meal details
                    _buildMealEntry(context, "Breakfast", r['breakfast'] ?? 'N/A'),
                    _buildMealEntry(context, "Lunch", r['lunch'] ?? 'N/A'),
                    _buildMealEntry(context, "Dinner", r['dinner'] ?? 'N/A'),

                    // Trailing Actions (Edit/Delete)
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          tooltip: 'Edit Record',
                          onPressed: () async {
                            // Use async/await and check return value to refresh data
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => EditFoodPage(record: r)),
                            );
                            if (result == true) fetchFood();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Delete Record',
                          onPressed: () => deleteFood(r["id"].toString()),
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