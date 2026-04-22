

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:senoapp/user_change_password.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// --- Original Imports ---
import 'package:senoapp/login.dart';
import 'package:senoapp/user%20view%20profile.dart';
import 'package:senoapp/user_view_exercise_details.dart';
import 'package:senoapp/user_view_food_details.dart';
import 'package:senoapp/user_view_medicine_details.dart';
import 'package:senoapp/user_view_my_health_record.dart';
import 'package:senoapp/view_medicine.dart';
import 'package:senoapp/view_my_caretaker.dart';

// --- SIMPLIFIED NOTIFICATION IMPORTS ---
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'caretaakerChangePassword.dart';

// Global instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

class GridItemData {
  final String title;
  final IconData icon;
  final Widget targetPage;
  final bool isViewAll;

  GridItemData(this.title, this.icon, this.targetPage, {this.isViewAll = false});
}

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  String _currentUserId = '';
  late final SimpleNotificationService _notificationService;
  List<Map<String, dynamic>> _medicines = [];
  bool _notificationsShown = false;
  Timer? _medicineCheckTimer;
  Timer? _timeUpdateTimer;
  String _currentTime = '';
  List<String> _upcomingMedicines = [];

  @override
  void initState() {
    super.initState();
    _notificationService = SimpleNotificationService();
    _initializeNotificationSetup();
    _startTimeUpdateTimer();
    _startMedicineCheckTimer();
  }

  @override
  void dispose() {
    _medicineCheckTimer?.cancel();
    _timeUpdateTimer?.cancel();
    super.dispose();
  }

  void _startTimeUpdateTimer() {
    // Update current time every second
    _updateCurrentTime();
    _timeUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateCurrentTime();
    });
  }

  void _updateCurrentTime() {
    final now = DateTime.now();
    setState(() {
      _currentTime = '${_formatTwoDigits(now.hour)}:${_formatTwoDigits(now.minute)}:${_formatTwoDigits(now.second)}';
    });
  }

  String _formatTwoDigits(int n) => n.toString().padLeft(2, '0');

  void _startMedicineCheckTimer() {
    // Check for medicines every 30 seconds for better accuracy
    _medicineCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_medicines.isNotEmpty) {
        _checkAndScheduleMedicineNotifications();
      }
    });
  }

  Future<void> _initializeNotificationSetup() async {
    try {
      await _notificationService.init();

      final sh = await SharedPreferences.getInstance();
      _currentUserId = sh.getString('lid') ?? '';

      if (_currentUserId.isNotEmpty) {
        await _fetchMedicineDataAndShowNotifications();
      } else {
        debugPrint("No user ID found in SharedPreferences");
      }
    } catch (e) {
      debugPrint("Error in notification setup: $e");
    }
  }

  Future<void> _fetchMedicineDataAndShowNotifications() async {
    try {
      _medicines = await _fetchMedicineDataFromAPI(_currentUserId);

      if (_medicines.isEmpty) {
        debugPrint("No medicine data found for user $_currentUserId");
        return;
      }

      debugPrint('Loaded ${_medicines.length} medicines from API');

      // AUTO-SHOW NOTIFICATIONS ON LOGIN
      if (!_notificationsShown) {
        await _showWelcomeAndMedicineNotifications();
        await _checkAndScheduleMedicineNotifications();
        _notificationsShown = true;
      }

    } catch (e) {
      debugPrint("Error fetching medicine data: $e");
    }
  }

  Future<void> _checkAndScheduleMedicineNotifications() async {
    final now = DateTime.now();
    List<String> upcoming = [];

    for (final medicine in _medicines) {
      final medicineTime = medicine['time'] as String;

      try {
        // Parse the time string from backend
        final scheduledTime = _parseTimeString(medicineTime);
        if (scheduledTime == null) continue;

        // Calculate notification time (5 minutes before medicine time)
        final notificationTime = scheduledTime.subtract(const Duration(minutes: 5));

        // Check if we should show notification now (within current minute)
        if (_shouldShowNotificationNow(now, notificationTime)) {
          await _notificationService.showMedicineReminderNotification(
            medicineName: medicine['medicine_name'] as String,
            dosage: medicine['dosage'] as String,
            time: medicineTime,
            instructions: medicine['instructions'] as String,
            scheduledTime: scheduledTime,
          );
          debugPrint('⏰ Scheduled reminder for ${medicine['medicine_name']} at $medicineTime');
        }

        // Add to upcoming medicines list for UI
        final timeUntilMedicine = scheduledTime.difference(now);
        if (timeUntilMedicine.inMinutes <= 60 && timeUntilMedicine.inMinutes > 0) {
          upcoming.add('${medicine['medicine_name']} at $medicineTime (in ${timeUntilMedicine.inMinutes} min)');
        }

      } catch (e) {
        debugPrint("Error scheduling notification for ${medicine['medicine_name']}: $e");
      }
    }

    // Update UI with upcoming medicines
    setState(() {
      _upcomingMedicines = upcoming;
    });
  }

  DateTime? _parseTimeString(String timeStr) {
    try {
      // Handle different time formats from backend
      timeStr = timeStr.trim().toUpperCase();

      // Remove AM/PM and extra spaces
      final cleanTimeStr = timeStr.replaceAll(RegExp(r'[AP]M'), '').trim();

      // Split by common separators
      final parts = cleanTimeStr.split(RegExp(r'[\s:\.-]+'));
      if (parts.length < 2) return null;

      int hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      // Handle 12-hour format with AM/PM
      if (timeStr.contains('PM') && hour < 12) {
        hour += 12;
      } else if (timeStr.contains('AM') && hour == 12) {
        hour = 0;
      }

      // Handle 24-hour format
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        debugPrint("Invalid time: $hour:$minute");
        return null;
      }

      // Create today's date with the specified time
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (e) {
      debugPrint("Error parsing time string: '$timeStr' - $e");
      return null;
    }
  }

  bool _shouldShowNotificationNow(DateTime now, DateTime notificationTime) {
    // Check if current time is exactly at notification time (within same minute)
    final nowRounded = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final notificationRounded = DateTime(notificationTime.year, notificationTime.month,
        notificationTime.day, notificationTime.hour, notificationTime.minute);

    return nowRounded.isAtSameMomentAs(notificationRounded);
  }

  // NEW: Automatically show notifications on login
  Future<void> _showWelcomeAndMedicineNotifications() async {
    // Show welcome notification first
    await _notificationService.showWelcomeNotification();

    // Wait a bit before showing medicine summary
    await Future.delayed(const Duration(seconds: 2));

    // Show medicine summary
    await _notificationService.showMedicineSummaryNotification(_medicines);

    debugPrint('🎉 Auto-displayed medicine notifications on login');
  }



  Future<List<Map<String, dynamic>>> _fetchMedicineDataFromAPI(String loginId) async {
    try {
      final sh = await SharedPreferences.getInstance();
      final baseurl = sh.getString('url');

      if (baseurl == null) {
        debugPrint("Base URL not found in SharedPreferences");
        return [];
      }

      final url = Uri.parse('$baseurl/myapp/view_my_medicines/');
      debugPrint("Making API call to: $url");
      debugPrint("With login_id: $loginId");

      final response = await http.post(
        url,
        body: {'login_id': loginId},
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      );

      debugPrint("Response status: ${response.statusCode}");
      debugPrint("Response body: ${response.body}");

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);

        if (jsonData['status'] == 'success') {
          final data = List<Map<String, dynamic>>.from(jsonData['data']);
          debugPrint("Fetched ${data.length} medicines from API");

          // Log all medicine times for debugging
          for (final medicine in data) {
            debugPrint("Medicine: ${medicine['medicine_name']} - Time: ${medicine['time']}");
          }

          return data;
        } else {
          debugPrint("API returned error status: ${jsonData['status']}");
          return [];
        }
      } else {
        debugPrint("HTTP Error: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      debugPrint("API Error: $e");
      return [];
    }
  }






  Widget _buildGridItem(GridItemData item) {
    final iconWidget = Icon(item.icon, color: Colors.blue.shade700, size: 36);

    final titleText = Text(
      item.title,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 12,
        color: Colors.black87,
      ),
    );

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => item.targetPage),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            iconWidget,
            const SizedBox(height: 8),
            titleText,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    const String bannerImagePath = "assets/banner.jpg";

    return Container(
      height: 320, // Increased height to accommodate time display
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(bannerImagePath),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.5),
            BlendMode.darken,
          ),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (builder) => LoginPage()));
                  },
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.person, color: Colors.white),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ViewProfilePage()),
                        );
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 15),
                  ],
                ),
              ],
            ),
          ),

          // CURRENT TIME DISPLAY
          Positioned(
            top: 100,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text(
                    "Current Time",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentTime,
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Container(
                //   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                //   decoration: BoxDecoration(
                //     color: Colors.blue,
                //     borderRadius: BorderRadius.circular(6),
                //   ),
                //   // child: const Text(
                //   //   "YOUR PERSONAL HEALTH ASSISTANT",
                //   //   style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                //   // ),
                // ),
                const SizedBox(height: 10),
                const Text(
                  "SEAMLESS SENIOR CARE",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(blurRadius: 5, color: Colors.black)],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Manage your health records, medicine schedules, diet plans, and connect with your caretaker all in one secure and easy-to-use platform.",
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingMedicines() {
    if (_upcomingMedicines.isEmpty) {
      return Container(); // Return empty container if no upcoming medicines
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.notifications_active, color: Colors.orange),
                  SizedBox(width: 8),
                  Text(
                    'Upcoming Medicines (Next Hour)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._upcomingMedicines.map((medicine) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Text(
                  '• $medicine',
                  style: const TextStyle(fontSize: 14),
                ),
              )).toList(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: ()async{
        Navigator.push(context, MaterialPageRoute(builder: (builder)=>LoginPage()));
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            "Patient Dashboard",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.blue.shade700,
          foregroundColor: Colors.white,
          elevation: 0,

          actions: [

            /// 🔐 Change Password Button
            IconButton(
              tooltip: "Change Password",
              icon: const Icon(Icons.lock),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UserChangePasswordScreen(),
                  ),
                );
              },
            ),



          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),

              // Upcoming Medicines Section
              _buildUpcomingMedicines(),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.all(20.0),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 15.0,
                    mainAxisSpacing: 15.0,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: _gridItems.length,
                  itemBuilder: (context, index) {
                    return _buildGridItem(_gridItems[index]);
                  },
                ),
              ),

              // Keep buttons for manual testing

            ],
          ),
        ),
      ),
    );
  }

  final List<GridItemData> _gridItems = [
    GridItemData("Health Record", Icons.monitor_heart_outlined, const MyHealthRecordsPage()),
    GridItemData("Medicine Details", Icons.medical_services_outlined, const MyMedicinesPage()),
    GridItemData("Food Details", Icons.restaurant_outlined, const MyFoodPage()),
    GridItemData("Exercise Details", Icons.run_circle_outlined, const MyExercisesPage()),
    GridItemData("My Caretaker", Icons.people_outline, const MyCaretakerPage()),
  ];
}

// ENHANCED Notification Service with medicine reminders
class SimpleNotificationService {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    try {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'senocare_medicine_channel',
        'Medicine Reminders',
        description: 'Reminder to take medicine',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsIOS =
      DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await flutterLocalNotificationsPlugin.initialize(initializationSettings);

      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);

      debugPrint("✅ Notification service initialized successfully");
    } catch (e) {
      debugPrint("❌ Error initializing notification service: $e");
    }
  }

  // NEW: Medicine reminder notification (5 minutes before)
  Future<void> showMedicineReminderNotification({
    required String medicineName,
    required String dosage,
    required String time,
    required String instructions,
    required DateTime scheduledTime,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'senocare_medicine_channel',
      'Medicine Reminders',
      channelDescription: 'Medicine information and reminders',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Medicine Reminder',
      autoCancel: true,
      enableLights: true,
      color: Color(0xFF667EEA),
      playSound: true,
      enableVibration: true,
      timeoutAfter: 300000, // 5 minutes timeout
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails =
    NotificationDetails(android: androidDetails, iOS: iosDetails);

    // Generate unique ID based on medicine name and time
    final notificationId = medicineName.hashCode + time.hashCode;

    await flutterLocalNotificationsPlugin.show(
      notificationId,
      '⏰ Medicine Reminder: $medicineName',
      'Time to take your medicine in 5 minutes!\n💊 Dosage: $dosage\n📝 $instructions',
      platformDetails,
    );

    debugPrint('⏰ Reminder notification shown for $medicineName at $time');
  }

  // NEW: Welcome notification
  Future<void> showWelcomeNotification() async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'senocare_medicine_channel',
      'Medicine Reminders',
      channelDescription: 'Medicine information and reminders',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Welcome to Senocare',
      autoCancel: true,
      enableLights: true,
      color: Color(0xFF667EEA),
      playSound: true,
      enableVibration: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails =
    NotificationDetails(android: androidDetails, iOS: iosDetails);

    await flutterLocalNotificationsPlugin.show(
      1000,
      '👋 Welcome to Senocare!',
      'Your health assistant is ready to help you manage your medicines and health records.',
      platformDetails,
    );

    debugPrint('👋 Welcome notification shown');
  }

  Future<void> showMedicineDetailsNotification({
    required int id,
    required String medicineName,
    required String dosage,
    required String time,
    required String instructions,
    required String caretakerName,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'senocare_medicine_channel',
      'Medicine Reminders',
      channelDescription: 'Medicine information and reminders',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Medicine Details',
      autoCancel: true,
      enableLights: true,
      color: Color(0xFF667EEA),
      playSound: true,
      enableVibration: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails =
    NotificationDetails(android: androidDetails, iOS: iosDetails);

    await flutterLocalNotificationsPlugin.show(
      id,
      '💊 $medicineName',
      '🕐 Time: $time\n💊 Dosage: $dosage\n📝 Instructions: $instructions\n👤 Caretaker: $caretakerName',
      platformDetails,
    );

    debugPrint('📱 Medicine details notification shown for $medicineName');
  }

  Future<void> showMedicineSummaryNotification(List<Map<String, dynamic>> medicines) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'senocare_medicine_channel',
      'Medicine Reminders',
      channelDescription: 'Medicine information and reminders',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Medicine Summary',
      autoCancel: true,
      enableLights: true,
      color: Color(0xFF667EEA),
      playSound: true,
      enableVibration: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails =
    NotificationDetails(android: androidDetails, iOS: iosDetails);

    String medicineList = '';
    for (final medicine in medicines) {
      medicineList += '• ${medicine['medicine_name']} - ${medicine['time']}\n';
    }

    await flutterLocalNotificationsPlugin.show(
      3000,
      '📋 Your Medicine Schedule',
      'You have ${medicines.length} medicines:\n$medicineList',
      platformDetails,
    );

    debugPrint('📋 Medicine summary notification shown for ${medicines.length} medicines');
  }



}