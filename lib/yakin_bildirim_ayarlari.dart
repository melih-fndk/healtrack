import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class YakinBildirimAyarPage extends StatefulWidget {
  final String relativeUid;
  const YakinBildirimAyarPage({super.key, required this.relativeUid});

  @override
  State<YakinBildirimAyarPage> createState() => _YakinBildirimAyarPageState();
}

class _YakinBildirimAyarPageState extends State<YakinBildirimAyarPage> {
  late final DatabaseReference _settingsRef;
  bool emergencySms = true;
  bool shareLocation = true;
  bool appointmentReminder = false;
  bool medicationReminder = false;
  double? latitude;
  double? longitude;

  @override
  void initState() {
    super.initState();
    _settingsRef = FirebaseDatabase.instance
        .ref("yakins/${widget.relativeUid}/notification_settings");
    _fetchSettings();
    _fetchEmergencyLocation();
  }

  Future<void> _fetchSettings() async {
    DatabaseEvent snapshot = await _settingsRef.once();
    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      setState(() {
        emergencySms = data['emergency_sms'] ?? true;
        shareLocation = data['share_location'] ?? true;
        appointmentReminder = data['appointment_reminder'] ?? false;
        medicationReminder = data['medication_reminder'] ?? false;
      });
    }
  }

  Future<void> _fetchEmergencyLocation() async {
    DatabaseEvent snapshot = await FirebaseDatabase.instance
        .ref("patients/${widget.relativeUid}/lastEmergency")
        .once();

    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      setState(() {
        latitude = data['latitude'];
        longitude = data['longitude'];
      });
    }
  }

  void _saveSettings() {
    _settingsRef.set({
      'emergency_sms': emergencySms,
      'share_location': shareLocation,
      'appointment_reminder': appointmentReminder,
      'medication_reminder': medicationReminder,
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text("Bildirim ayarları başarıyla güncellendi!"),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yakın Bildirim Ayarları")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text("🚨 Acil Durum SMS Bildirimi"),
                value: emergencySms,
                onChanged: (val) => setState(() => emergencySms = val),
              ),
              SwitchListTile(
                title: const Text("📍 Konum Paylaşımı"),
                value: shareLocation,
                onChanged: (val) => setState(() => shareLocation = val),
              ),
              SwitchListTile(
                title: const Text("📆 Randevu Hatırlatmaları"),
                value: appointmentReminder,
                onChanged: (val) => setState(() => appointmentReminder = val),
              ),
              SwitchListTile(
                title: const Text("💊 İlaç Hatırlatmaları"),
                value: medicationReminder,
                onChanged: (val) => setState(() => medicationReminder = val),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saveSettings,
                child: const Text("Ayarları Kaydet"),
              ),
              const SizedBox(height: 30),
              if (latitude != null && longitude != null)
                SizedBox(
                  height: 300,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(latitude!, longitude!),
                      zoom: 15,
                    ),
                    markers: {
                      Marker(
                        markerId: MarkerId('emergency'),
                        position: LatLng(latitude!, longitude!),
                        infoWindow: InfoWindow(title: "Acil Durum Konumu"),
                      ),
                    },
                  ),
                )
              else
                const Text("Acil durum konumu bulunamadı."),
            ],
          ),
        ),
      ),
    );
  }
}
