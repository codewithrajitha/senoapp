import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatPage extends StatefulWidget {
  final String toUserId;

  const ChatPage({super.key, required this.toUserId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  List messages = [];
  bool isLoading = true;
  TextEditingController messageController = TextEditingController();
  late int fromUserId;
  String baseUrl = "";

  @override
  void initState() {
    super.initState();
    initUser();
  }

  Future<void> initUser() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    fromUserId = int.parse(prefs.getString("lid")!); // logged-in user
    baseUrl = prefs.getString("url") ?? "";
    fetchMessages();
  }

  Future<void> fetchMessages() async {
    setState(() => isLoading = true);

    var url = Uri.parse("$baseUrl/myapp/get_messages/");
    var response = await http.post(url, body: {
      "from_id": fromUserId.toString(),
      "to_id": widget.toUserId.toString(),
    });

    var data = jsonDecode(response.body);

    if (data["status"] == "success") {
      messages = data["data"];
    } else {
      messages = [];
    }

    setState(() => isLoading = false);
  }

  Future<void> sendMessage() async {
    if (messageController.text.trim().isEmpty) return;

    var url = Uri.parse("$baseUrl/myapp/send_message/");
    var response = await http.post(url, body: {
      "from_id": fromUserId.toString(),
      "to_id": widget.toUserId.toString(),
      "message": messageController.text.trim(),
    });

    var data = jsonDecode(response.body);

    if (data["status"] == "success") {
      messageController.clear();
      fetchMessages(); // refresh messages
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to send message")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chat")),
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
                bool isMe = msg["from"] == fromUserId;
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
                      style: TextStyle(color: isMe ? Colors.white : Colors.black),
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
