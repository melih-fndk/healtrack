import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:healtrack/doktor_giris.dart';
import 'package:healtrack/hasta_giris.dart';
import 'package:healtrack/patient_dashboard.dart';
import 'package:healtrack/doctor_dashboard.dart';
import 'package:healtrack/yakin_paneli.dart';

//import 'package:firebase_database/firebase_database.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyARXHzP4apRHslbVKWYoY2r9AJmF1iKk54',
      appId: '1:227645430234:web:07c20b4ce04dd4b36bc8e3',
      messagingSenderId: '227645430234',
      projectId: "healt-db",
      databaseURL:
          "https://healt-db-default-rtdb.firebaseio.com", // ✅ DOĞRU Realtime Database URL'si
      storageBucket: "healt_db.appspot.com",
    ),
  );
  runApp(const HealTrackApp());
}

class HealTrackApp extends StatelessWidget {
  const HealTrackApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HealTrack',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
      ),
      home: const WelcomeScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/doctor_dashboard': (context) => const DoctorDashboardPage(),
        '/patient_dashboard': (context) => const PatientDashboardPage(),
        '/yakin_paneli': (context) => const YakinPaneli(),
      },
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade300, Colors.teal.shade800],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.favorite,
                      size: 70,
                      color: Colors.teal.shade900,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Uygulama Başlığı
                  const Text(
                    'HealTrack',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Uygulama Açıklaması
                  const Text(
                    'Sağlığınızı takip etmenin en kolay yolu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 60),

                  // Hasta Girişi Butonu
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const PatientLoginPage()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.teal.shade700,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 50, vertical: 15),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person, color: Colors.teal.shade700),
                        const SizedBox(width: 10),
                        const Text('Hasta Girişi'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Doktor Girişi Butonu
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const DoctorLoginPage()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.teal.shade800,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 50, vertical: 15),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.medical_services),
                        SizedBox(width: 10),
                        Text('Doktor/Yakın Girişi'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 50),

                  // Uygulama Özellikleri
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Column(
                      children: [
                        FeatureItem(
                          icon: Icons.medication_outlined,
                          text: 'İlaç Takibi ve Hatırlatma',
                        ),
                        SizedBox(height: 15),
                        FeatureItem(
                          icon: Icons.calendar_today,
                          text: 'Doktor Randevu Planlama',
                        ),
                        SizedBox(height: 15),
                        FeatureItem(
                          icon: Icons.emergency,
                          text: 'Acil Durum Desteği',
                        ),
                        SizedBox(height: 15),
                        FeatureItem(
                          icon: Icons.history,
                          text: 'Sağlık Geçmişi Takibi',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Özellik öğesi widgeti
class FeatureItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const FeatureItem({
    super.key,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }
}
