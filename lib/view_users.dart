import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'add exercise.dart';
import 'add food.dart';
import 'add medicine.dart';
import 'add_healthrecord.dart';
import 'chat_caretaker_with_user.dart';

class ViewUsersPage extends StatefulWidget {
  const ViewUsersPage({super.key});

  @override
  State<ViewUsersPage> createState() => _ViewUsersPageState();
}

class _ViewUsersPageState extends State<ViewUsersPage> {
  List users = [];
  bool loading = true;
  final List<String> genders = ['Male', 'Female', 'Other'];

  // Regex definitions for validation consistency
  final nameRegex = RegExp(r'^[a-zA-Z\s]+$');
  final phoneRegex = RegExp(r'^[6-9]\d{9}$');
  final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    setState(() => loading = true);
    final sh = await SharedPreferences.getInstance();
    String baseUrl = sh.getString("url") ?? "";
    String loginId = sh.getString("lid") ?? "";

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/myapp/view_users/"),
        body: {'login_id': loginId},
      );

      var data = json.decode(response.body);

      if (data['status'] == 'success') {
        setState(() {
          users = data['data'];
          loading = false;
        });
      } else {
        setState(() => loading = false);
        // Handle case where status is not success but no exception was thrown
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Failed to fetch users.")),
        );
      }
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Network Error: $e")),
      );
    }
  }

  Future<void> deleteUser(String id) async {
    final sh = await SharedPreferences.getInstance();
    String baseUrl = sh.getString("url") ?? "";

    // Show confirmation dialog before deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this user? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/myapp/delete_user/"),
        body: {'id': id},
      );

      var data = json.decode(response.body);

      if (data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User deleted successfully")),
        );
        fetchUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Deletion failed.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Delete error: $e")),
      );
    }
  }

  // Common Text Field for Dialog
  Widget _buildDialogTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        validator: validator,
      ),
    );
  }


  void openEditDialog(Map user) {
    final _dialogFormKey = GlobalKey<FormState>();

    // Initialize controllers with current user data
    TextEditingController name = TextEditingController(text: user['name'] ?? '');
    TextEditingController age = TextEditingController(text: user['age']?.toString() ?? '');
    TextEditingController email = TextEditingController(text: user['email'] ?? '');
    TextEditingController phone = TextEditingController(text: user['phone'] ?? '');
    TextEditingController place = TextEditingController(text: user['place'] ?? '');
    TextEditingController district = TextEditingController(text: user['district'] ?? '');
    TextEditingController state = TextEditingController(text: user['state'] ?? '');

    // Initial gender value from user map, or null if not present
    String? currentGender = user['gender'] != null && genders.contains(user['gender'])
        ? user['gender'] : null;

    showDialog(
      context: context,
      builder: (context) {
        // Use StatefulBuilder to manage the gender dropdown state within the dialog
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Edit User Information", style: TextStyle(fontWeight: FontWeight.bold)),
              contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              content: SingleChildScrollView(
                child: Form(
                  key: _dialogFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name Field with Validation
                      _buildDialogTextField(
                        controller: name,
                        label: "Name",
                        validator: (v) {
                          if (v!.isEmpty) return "Name is required";
                          if (!nameRegex.hasMatch(v)) return "Name must contain only letters and spaces";
                          return null;
                        },
                      ),

                      // Age Field with Validation
                      _buildDialogTextField(
                        controller: age,
                        label: "Age",
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v!.isEmpty) return "Age is required";
                          final ageValue = int.tryParse(v);
                          if (ageValue == null || ageValue <= 0 || ageValue > 120) return "Enter a valid age (1-120)";
                          return null;
                        },
                      ),

                      // Gender Dropdown with Validation
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            labelText: 'Gender',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          value: currentGender,
                          hint: const Text("Select Gender"),
                          items: genders.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              currentGender = newValue;
                            });
                          },
                          validator: (v) => v == null ? "Gender is required" : null,
                        ),
                      ),

                      // Email Field with Validation
                      _buildDialogTextField(
                        controller: email,
                        label: "Email",
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v!.isEmpty) return "Email is required";
                          if (!emailRegex.hasMatch(v)) return "Enter a valid email address";
                          return null;
                        },
                      ),

                      // Phone Field with Validation
                      _buildDialogTextField(
                        controller: phone,
                        label: "Phone",
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v!.isEmpty) return "Phone number is required";
                          if (!phoneRegex.hasMatch(v)) return "Enter a valid 10-digit phone number (starts with 6-9)";
                          return null;
                        },
                      ),

                      // Address Fields (no strict validation required for these, but they are present)
                      _buildDialogTextField(controller: place, label: "Place"),
                      _buildDialogTextField(controller: district, label: "District"),
                      _buildDialogTextField(controller: state, label: "State"),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text("Cancel"),
                  onPressed: () => Navigator.pop(context),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text("Update"),
                  onPressed: () async {
                    if (_dialogFormKey.currentState!.validate()) {
                      Navigator.pop(context); // Dismiss dialog first
                      await updateUser(
                        user['id'].toString(),
                        name.text,
                        age.text,
                        currentGender ?? user['gender'] ?? '', // Use selected gender
                        email.text,
                        phone.text,
                        place.text,
                        district.text,
                        state.text,
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> updateUser(
      String id,
      String name,
      String age,
      String gender,
      String email,
      String phone,
      String place,
      String district,
      String state,
      ) async {
    final sh = await SharedPreferences.getInstance();
    String baseUrl = sh.getString("url") ?? "";

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/myapp/update_user/"),
        body: {
          'id': id,
          'name': name,
          'age': age,
          'gender': gender,
          'email': email,
          'phone': phone,
          'place': place,
          'district': district,
          'state': state,
        },
      );

      var data = json.decode(response.body);

      if (data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User details updated successfully!")),
        );
        fetchUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Update failed.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Update error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Managed Users"),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : users.isEmpty
          ? const Center(child: Text("No users found."))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Summary (Top Section)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: const Icon(Icons.person, color: Colors.blue),
                    ),
                    title: Text(
                      user['name'],
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                    subtitle: Text(
                      "Email: ${user['email']}",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                  const Divider(height: 20),

                  // Detailed Info
                  Wrap(
                    spacing: 15,
                    runSpacing: 8,
                    children: [
                      _buildInfoChip(Icons.phone, user['phone']),
                      _buildInfoChip(Icons.cake, "${user['age']} yrs"),
                      _buildInfoChip(Icons.tag_faces, user['gender']),
                      _buildInfoChip(Icons.location_city, user['place']),
                      _buildInfoChip(Icons.location_on, "${user['district']}, ${user['state']}"),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // Actions Group 1: Record Management
                  const Text("Record Management:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildActionButton(context, "Medicine", Icons.medical_services, Colors.purple, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => AddMedicinePage(userId: user['id'].toString())));
                        }),
                        _buildActionButton(context, "Food", Icons.restaurant, Colors.orange, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => AddFoodPage(userId: user['id'].toString())));
                        }),
                        _buildActionButton(context, "Exercise", Icons.fitness_center, Colors.green, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => AddExercisePage(userId: user['id'].toString())));
                        }),
                        _buildActionButton(context, "Health", Icons.monitor_heart, Colors.red, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => AddHealthRecordPage(userId: user['id'].toString())));
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Actions Group 2: Account & Communication
                  const Text("Account & Communication:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.edit, size: 18),
                        label: const Text("Edit"),
                        onPressed: () => openEditDialog(user),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.chat, size: 18),
                        label: const Text("Chat"),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => CaretakerChatPage(userId: user['login_id'].toString())));
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete_forever, size: 18, color: Colors.red),
                        label: const Text("Delete", style: TextStyle(color: Colors.red)),
                        onPressed: () => deleteUser(user['id'].toString()),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Chip(
      avatar: Icon(icon, size: 18, color: Colors.blue.shade800),
      label: Text(text, style: const TextStyle(fontSize: 14)),
      backgroundColor: Colors.blue.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
    );
  }

  Widget _buildActionButton(BuildContext context, String label, IconData icon, Color color, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 18),
        label: Text(label),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.85),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          elevation: 3,
        ),
      ),
    );
  }
}