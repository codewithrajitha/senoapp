import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EditExercisePage extends StatefulWidget {
  final Map record;

  const EditExercisePage({super.key, required this.record});

  @override
  State<EditExercisePage> createState() => _EditExercisePageState();
}

class _EditExercisePageState extends State<EditExercisePage> {
  late TextEditingController exerciseName;
  late TextEditingController duration;
  late TextEditingController notes;

  @override
  void initState() {
    super.initState();
    exerciseName = TextEditingController(text: widget.record["exercise_name"]);
    duration = TextEditingController(text: widget.record["duration"]);
    notes = TextEditingController(text: widget.record["notes"]);
  }

  Future<void> updateExercise() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String baseUrl = prefs.getString("url") ?? "";

    var url = Uri.parse("$baseUrl/myapp/update_exercise/");

    var response = await http.post(url, body: {
      "record_id": widget.record["id"].toString(),
      "exercise_name": exerciseName.text,
      "duration": duration.text,
      "notes": notes.text,
    });

    var data = jsonDecode(response.body);

    if (data["status"] == "success") {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Updated")));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Exercise")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: exerciseName,
              decoration: const InputDecoration(labelText: "Exercise Name"),
            ),
            TextField(
              controller: duration,
              decoration: const InputDecoration(labelText: "Duration"),
            ),
            TextField(
              controller: notes,
              decoration: const InputDecoration(labelText: "Notes"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: updateExercise,
              child: const Text("Update"),
            )
          ],
        ),
      ),
    );
  }
}
