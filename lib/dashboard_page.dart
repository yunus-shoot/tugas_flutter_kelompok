import 'package:flutter/material.dart';
import 'camera_page.dart';
import 'compass_page.dart';
import 'gps_page.dart';
import 'parking_info_page.dart';
import 'login_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Widget menuButton(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
    Color color,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        icon: Icon(icon),
        label: Text(title),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart Parking"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Icon(
              Icons.local_parking,
              size: 90,
              color: Colors.blue,
            ),
            const SizedBox(height: 15),
            const Text(
              "Selamat Datang",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            menuButton(
              context,
              "Kamera",
              Icons.camera_alt,
              const CameraPage(),
              Colors.green,
            ),
            const SizedBox(height: 15),
            menuButton(
              context,
              "GPS",
              Icons.location_on,
              const GpsPage(),
              Colors.orange,
            ),
            const SizedBox(height: 15),
            menuButton(
              context,
              "Kompas",
              Icons.explore,
              const CompassPage(),
              Colors.purple,
            ),
            const SizedBox(height: 15),
            menuButton(
              context,
              "Info Parkir",
              Icons.local_parking,
              const ParkingInfoPage(),
              Colors.teal,
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.logout),
                label: const Text("Logout"),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginPage(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
