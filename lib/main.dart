import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SenoCare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        primaryColor: Colors.blue.shade700,
        useMaterial3: true,
      ),
      home: const IpPage(),
    );
  }
}

class IpPage extends StatefulWidget {
  const IpPage({super.key});

  @override
  State<IpPage> createState() => _IpPageState();
}

class _IpPageState extends State<IpPage> {
  final TextEditingController _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isConnecting = false;
  String _status = '';
  final Color primaryColor = Colors.blue.shade700;

  @override
  void initState() {
    super.initState();
    _loadIp();
  }

  Future<void> _loadIp() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('url');

    if (saved != null && saved.isNotEmpty) {
      String cleanIp = saved
          .replaceFirst('http://', '')
          .replaceFirst('https://', '');

      setState(() {
        _controller.text = cleanIp;
        _status = 'Previous server connection found.';
      });
    } else {
      setState(() {
        _status = 'Enter your server address to connect.';
      });
    }
  }

  Future<void> _connect() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isConnecting = true;
      _status = 'Attempting connection...';
    });

    final prefs = await SharedPreferences.getInstance();
    String ip = _controller.text.trim();

    if (!ip.startsWith('http://') && !ip.startsWith('https://')) {
      ip = 'http://$ip';
    }


    await Future.delayed(const Duration(milliseconds: 500));

    await prefs.setString('url', ip);

    if (mounted) {
      setState(() {
        _isConnecting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server configured successfully!'),
          duration: Duration(seconds: 2),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async{
        Navigator.push(context, MaterialPageRoute(builder: (builder)=>IpPage()));
        return false;
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.settings_ethernet,
                      size: 80,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "SenoCare Server Setup",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 30),

                    // Server IP Input Field
                    TextFormField(
                      controller: _controller,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: "Server IP Address",
                        hintText: "e.g., 192.168.1.100:8000",
                        prefixIcon: Icon(Icons.dns, color: primaryColor),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: primaryColor, width: 2),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter the server IP address';
                        }
                        final ipRegex = RegExp(r'^[\w\d.-]+');
                        if (!ipRegex.hasMatch(value)) {
                          return 'Format must be IP:Port (e.g., 192.168.1.1)';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 15),

                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        _status,
                        style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: primaryColor),
                      ),
                    ),

                    const SizedBox(height: 30),

                    ElevatedButton.icon(
                      onPressed: _isConnecting ? null : _connect,
                      icon: _isConnecting
                          ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                      )
                          : const Icon(Icons.arrow_forward),
                      label: Text(_isConnecting ? "Connecting..." : "Connect and Proceed"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}