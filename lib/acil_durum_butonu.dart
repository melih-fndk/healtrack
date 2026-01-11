import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class AcilDurumButonu extends StatelessWidget {
  const AcilDurumButonu({super.key, required Null Function() onPressed});

  Future<Position> getCurrentLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Konum izni kalıcı olarak reddedildi.');
      }
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<List<String>> getRelativeFcmTokens(String patientUid) async {
    final contactsSnapshot = await FirebaseDatabase.instance
        .ref("patients/$patientUid/contacts")
        .get();
    List<String> tokens = [];

    for (var contact in contactsSnapshot.children) {
      final relativeUid = contact.child("relativeUid").value;
      if (relativeUid != null && relativeUid.toString().isNotEmpty) {
        final tokenSnap = await FirebaseDatabase.instance
            .ref("relatives/$relativeUid/fcmToken")
            .get();
        if (tokenSnap.exists) tokens.add(tokenSnap.value.toString());
      }
    }
    return tokens;
  }

  Future<void> sendEmergencyData(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final patientUid = user.uid; // Hastanın UID'si
      final position = await getCurrentLocation(); // Mevcut konumu çekiyorsun

      // 1. Hastanın altındaki lastEmergency'yi güncelle
      await FirebaseDatabase.instance
          .ref("patients/$patientUid/lastEmergency")
          .set({
        "latitude": position.latitude,
        "longitude": position.longitude,
        "timestamp": DateTime.now().toIso8601String(),
      });

      // 2. Hasta kaydında, contacts altında tüm yakınlara bu güncellemeyi yap!
      final contactsSnap = await FirebaseDatabase.instance
          .ref("patients/$patientUid/contacts")
          .get();

      for (final contact in contactsSnap.children) {
        final yakinUid = contact.key;
        await FirebaseDatabase.instance
            .ref("yakins/$yakinUid/lastEmergency")
            .set({
          "latitude": position.latitude,
          "longitude": position.longitude,
          "timestamp": DateTime.now().toIso8601String(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🚨 Acil durum bildirimi gönderildi!")),
      );
      // Hasta için tanımlı yakına bildirim geçmişine yaz
      DatabaseEvent snapshot =
          await FirebaseDatabase.instance.ref("yakins").once();
      if (snapshot.snapshot.exists) {
        Map data = snapshot.snapshot.value as Map;
        data.forEach((yakinUid, detay) {
          if (detay["patientUid"] == patientUid) {
            FirebaseDatabase.instance
                .ref("yakins/$yakinUid/notification_history")
                .push()
                .set({
              "message": "Hasta acil durum bildirimi gönderdi.",
              "type": "emergency",
              "timestamp": DateTime.now().toIso8601String(),
            });
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hata: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => sendEmergencyData(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 10,
      ),
      icon: const Icon(Icons.emergency, size: 28),
      label: const Text(
        "🚨 Acil Durum",
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
