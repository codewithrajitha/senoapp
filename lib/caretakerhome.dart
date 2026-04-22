




import 'package:flutter/material.dart';
import 'package:senoapp/login.dart';

import 'package:senoapp/send%20complaints.dart';
import 'package:senoapp/view_users.dart';
import 'package:senoapp/add%20users.dart';

import 'caretaakerChangePassword.dart';


class CareTakerHomePage extends StatefulWidget {
  const CareTakerHomePage({super.key});

  @override
  State<CareTakerHomePage> createState() => _CareTakerHomePageState();
}

class _CareTakerHomePageState extends State<CareTakerHomePage> {
  int _selectedIndex = 0;

  final Widget _homeBody = const CaretakerHomeBody();

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AddUserPage()));
    } else if (index == 2) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ViewUsersPage()));
    } else if (index == 3) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SendcomplaintPage()));
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Care Taker Dashboard",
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
                  builder: (_) => ChangePasswordScreen(),
                ),
              );
            },
          ),

          IconButton(
            tooltip: "Logout",
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const LoginPage(),
                ),
              );
            },
          ),
        ],
      ),      // The body only shows the Home content, as other tabs navigate away immediately.
      body: _homeBody,
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_add),
            label: 'Add Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'View Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.announcement),
            label: 'Complaints',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue.shade700,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
      ),
    );
  }
}

class CaretakerHomeBody extends StatelessWidget {
  const CaretakerHomeBody({super.key});

  Widget _buildHeader(BuildContext context) {
    const String bannerImagePath = "assets/banner2.jpg";

    final double appBarHeight = AppBar().preferredSize.height;
    final double bottomNavHeight = kBottomNavigationBarHeight;
    final double screenHeight = MediaQuery.of(context).size.height;
    final double calculatedHeight = screenHeight - appBarHeight - bottomNavHeight;


    return Container(
      height: calculatedHeight,
      constraints: const BoxConstraints(minHeight: 400),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage(bannerImagePath),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.55),
            BlendMode.darken,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.red.shade700,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                "PRIMARY CARETAKER DASHBOARD",
                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),

            const Text(
              "Care Taker Home Page",
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                shadows: [Shadow(blurRadius: 5, color: Colors.black)],
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              "Efficiently manage all associated users, track their health progress, and address their needs promptly. Your centralized control panel is ready.",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),


          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: _buildHeader(context),
    );
  }
}