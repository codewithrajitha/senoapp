import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CaretakerChatPage extends StatefulWidget {
  final String userId;

  const CaretakerChatPage({super.key, required this.userId});

  @override
  State<CaretakerChatPage> createState() => _CaretakerChatPageState();
}

class _CaretakerChatPageState extends State<CaretakerChatPage> {
  List messages = [];
  bool isLoading = true;
  TextEditingController messageController = TextEditingController();
  late String caretakerId;
  String baseUrl = "";

  @override
  void initState() {
    super.initState();
    initCaretaker();
  }

  Future<void> initCaretaker() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    caretakerId =await prefs.getString("lid") ?? "";
    baseUrl =await prefs.getString("url") ?? "";
    fetchMessages();
  }

  Future<void> fetchMessages() async {
    setState(() => isLoading = true);

    try {
      var url = Uri.parse("$baseUrl/myapp/caretaker_get_messages/");
      var response = await http.post(url, body: {
        "from_id": caretakerId,
        "to_id": widget.userId,
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        messages = data["data"];
      } else {
        messages = [];
      }
    } catch (e) {
      messages = [];
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error fetching messages: $e")));
    }

    setState(() => isLoading = false);
  }

  Future<void> sendMessage() async {
    if (messageController.text.trim().isEmpty) return;

    try {
      var url = Uri.parse("$baseUrl/myapp/caretaker_send_message/");
      var response = await http.post(url, body: {
        "from_id": caretakerId,
        "to_id": widget.userId,
        "message": messageController.text.trim(),
      });

      var data = jsonDecode(response.body);

      if (data["status"] == "success") {
        messageController.clear();
        fetchMessages(); // refresh messages
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Failed to send message")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Send message error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chat with User")),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                ? const Center(child: Text("No messages yet"))
                : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                var msg = messages[index];
                bool isMe = msg["from"].toString() == caretakerId;
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.blue : Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      msg["message"],
                      style: TextStyle(
                          color: isMe ? Colors.white : Colors.black),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: const InputDecoration(
                      hintText: "Type a message...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
