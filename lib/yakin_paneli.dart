import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'yakin_bildirim_ayarlari.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
//import 'package:firebase_messaging/firebase_messaging.dart';

class YakinPaneli extends StatefulWidget {
  const YakinPaneli({super.key});

  @override
  State<YakinPaneli> createState() => _YakinPaneliState();
}

class _YakinPaneliState extends State<YakinPaneli> {
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  String hastaAdi = '';
  String hastaKod = '';
  String patientUid = '';
  double? latitude;
  double? longitude;
  String? timestamp;
  List<Map<String, dynamic>> _raporlar = [];
  bool _isLoadingRapor = false;
  List<Map<String, dynamic>> _bildirimler = [];
  bool _isLoadingBildirim = false;
  List<Map<String, dynamic>> _ilaclar = [];
  bool _isLoadingIlac = false;
  List<Map<String, dynamic>> _randevular = [];
  bool _isLoadingRandevu = false;

/*
  @override
  void initState() {
    super.initState();
    _fetchPatientInfo();
    _fetchEmergencyLocation();
    _fetchReports();
  }
*/

  @override
  void initState() {
    super.initState();
    _fetchPatientInfo();
    _fetchEmergencyLocation();
    _fetchReports();
    _fetchPatientAndListen();
    _fetchNotificationHistory();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      final data = message.data;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(notification?.title ?? "Yeni Bildirim"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (notification?.body != null) Text(notification!.body!),
              if (data.containsKey("latitude") && data.containsKey("longitude"))
                Text("Konum: ${data["latitude"]}, ${data["longitude"]}"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tamam"), // ya da "Kapat"
            ),
          ],
        ),
      );
    });

    _db.child("yakins/$uid/lastEmergency").onValue.listen((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = event.snapshot.value as Map;
        setState(() {
          latitude = data['latitude'];
          longitude = data['longitude'];
          timestamp = data['timestamp'];
        });

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("🚨 Acil Durum!"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Konum: $latitude, $longitude"),
                Text("Zaman: $timestamp"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Tamam"),
              ),
            ],
          ),
        );
      }
    });
  }

  Future<void> _fetchPatientInfo() async {
    // 1. Yakının kendi uid'sini alıyoruz (zaten kodunda var)
    DatabaseEvent snapshot = await _db.child('yakins/$uid').once();
    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      final Map data = snapshot.snapshot.value as Map;

      // 2. Hasta uid'si (yani patientUid) burada!
      final String? hastaId = data['patientUid'];

      if (hastaId != null && hastaId.isNotEmpty) {
        DatabaseEvent hastaSnap = await _db.child('patients/$hastaId').once();
        if (hastaSnap.snapshot.exists && hastaSnap.snapshot.value != null) {
          final Map hasta = hastaSnap.snapshot.value as Map;
          setState(() {
            patientUid = hastaId;
            hastaAdi = hasta['name']?.toString() ?? '';
            hastaKod = hasta['customId']?.toString() ?? '';
          });

          // (isteğe bağlı) dinleme fonksiyonlarını burada çağırabilirsin
          _listenEmergencyUpdates();
          _listenAppointments();
          _listenMedications();
          await _fetchNotifications();
          await _fetchMedications();
          await _fetchAppointments();
        }
      }
    }
  }

  Future<void> _fetchPatientAndListen() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userSnap = await _db.child("users/$uid").get();
    final customId = userSnap.child("customId").value.toString();

    final yakinSnapshot =
        await _db.child('yakins/$customId').get(); // yakın giriş yaptı
    if (yakinSnapshot.exists) {
      final hastaCustomId =
          yakinSnapshot.child('patientCustomId').value.toString();
      final hastaSnapshot = await _db.child('patients/$hastaCustomId').get();
      if (hastaSnapshot.exists) {
        setState(() {
          hastaAdi = hastaSnapshot.child('name').value.toString();
          hastaKod = hastaCustomId;
        });

        _db.child("emergencies/$hastaCustomId").onValue.listen((event) {
          if (event.snapshot.exists) {
            final data = event.snapshot.value as Map;
            final lat = data['latitude'];
            final lng = data['longitude'];
            final message = data['message'];
            final timestamp = data['timestamp'];

            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text("🚨 Acil Durum!"),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message),
                    const SizedBox(height: 8),
                    Text("Zaman: $timestamp"),
                    Text("Konum: $lat, $lng"),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Tamam"),
                  ),
                ],
              ),
            );
          }
        });
      }
    }
  }

  Future<void> _fetchEmergencyLocation() async {
    if (patientUid.isEmpty) return;
    DatabaseEvent snapshot =
        await _db.child("patients/$patientUid/lastEmergency").once();
    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      setState(() {
        latitude = data['latitude'];
        longitude = data['longitude'];
        timestamp = data['timestamp'];
      });
    }
  }

  Future<void> _fetchReports() async {
    if (patientUid.isEmpty) return;
    setState(() {
      _isLoadingRapor = true;
    });
    DatabaseEvent snapshot =
        await _db.child("patients/$patientUid/reports").once();
    List<Map<String, dynamic>> tempList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<dynamic, dynamic> raporData =
          snapshot.snapshot.value as Map<dynamic, dynamic>;
      raporData.forEach((key, value) {
        tempList.add(Map<String, dynamic>.from(value));
      });
    }

    setState(() {
      _raporlar = tempList;
      _isLoadingRapor = false;
    });
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, "/login");
  }

  void _openLocationInMap(double lat, double lng) async {
    final url =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Harita açılamadı.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Yakın Paneli"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Çıkış Yap",
            onPressed: _logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("👨‍⚕️ İlgili Hasta: $hastaAdi",
                  style: const TextStyle(fontSize: 18)),
              Text("🆔 Hasta Kodu: $hastaKod"),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.notifications),
                label: const Text("Bildirim Ayarları"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => YakinBildirimAyarPage(relativeUid: uid),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Divider(),
              const Text("📍 Son Acil Durum Konumu:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              if (latitude != null && longitude != null) ...[
                Text("Konum: $latitude, $longitude"),
                Text("Zaman: $timestamp"),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.map),
                  label: const Text("Haritada Göster"),
                  onPressed: () => _openLocationInMap(latitude!, longitude!),
                ),
              ] else ...[
                const Text("Henüz acil durum verisi yok."),
              ],
              const SizedBox(height: 30),
              const Divider(),
              const Divider(),
              const Text("💊 İlaç Takibi:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              _isLoadingIlac
                  ? const CircularProgressIndicator()
                  : _ilaclar.isEmpty
                      ? const Text("Aktif ilaç yok.")
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _ilaclar.length,
                          itemBuilder: (context, index) {
                            final ilac = _ilaclar[index];
                            return ListTile(
                              leading: Icon(
                                (ilac["takenToday"] ?? false)
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                color: (ilac["takenToday"] ?? false)
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              title: Text(ilac["name"] ?? "İlaç adı yok"),
                              subtitle: Text(
                                "Dozaj: ${ilac["dosage"] ?? ""}\nBitiş: ${ilac["endDate"] ?? ""}",
                              ),
                            );
                          },
                        ),
              const SizedBox(height: 30),
              const Divider(),
              const Text("⛑️ Bildirim Geçmişi:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              _bildirimler.isEmpty
                  ? const Text("Henüz bildirim yok.")
                  : Column(
                      children: _bildirimler.map((b) {
                        return ListTile(
                          leading: const Icon(Icons.notification_important,
                              color: Colors.teal),
                          title: Text(b["message"]),
                          subtitle: Text(b["timestamp"]),
                        );
                      }).toList(),
                    ),
              const SizedBox(height: 30),
              const Text("📅 Randevu Takvimi:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              _isLoadingRandevu
                  ? const CircularProgressIndicator()
                  : _randevular.isEmpty
                      ? const Text("Yaklaşan randevu yok.")
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _randevular.length,
                          itemBuilder: (context, index) {
                            final randevu = _randevular[index];
                            return ListTile(
                              leading: const Icon(Icons.event),
                              title: Text(
                                  "${randevu["date"] ?? ""} ${randevu["time"] ?? ""}"),
                              subtitle: Text(
                                  "Doktor: ${randevu["doctorName"] ?? ""}\nNot: ${randevu["notes"] ?? ""}"),
                            );
                          },
                        ),
              const SizedBox(height: 30),
              const Text("📄 Raporlar:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              _isLoadingRapor
                  ? const CircularProgressIndicator()
                  : _raporlar.isEmpty
                      ? const Text("Kayıtlı rapor bulunamadı.")
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _raporlar.length,
                          itemBuilder: (context, index) {
                            final rapor = _raporlar[index];
                            final fileUrl = rapor["fileUrl"];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.description,
                                    color: Colors.teal),
                                title: Text(
                                    rapor["description"] ?? "Açıklama Yok"),
                                subtitle: Text("Tarih: ${rapor["date"] ?? ""}"),
                                trailing: fileUrl != null && fileUrl != ""
                                    ? IconButton(
                                        icon: const Icon(Icons.open_in_new,
                                            color: Colors.blue),
                                        tooltip: "Görüntüle",
                                        onPressed: () {
                                          launchUrl(Uri.parse(fileUrl));
                                        },
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
            ],
          ),
        ),
      ),
    );
  }

  void _listenEmergencyUpdates() {
    _db.child("emergencies/$patientUid").onValue.listen((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = event.snapshot.value as Map;
        setState(() {
          latitude = data['latitude'];
          longitude = data['longitude'];
          timestamp = data['timestamp'];
        });

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("🚨 Acil Durum!"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['message']),
                const SizedBox(height: 10),
                Text("Konum: $latitude, $longitude"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => launchUrl(
                  Uri.parse("https://maps.google.com/?q=$latitude,$longitude"),
                ),
                child: const Text("Haritada Göster"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Tamam"),
              ),
            ],
          ),
        );
      }
    });
  }

  void _listenAppointments() {
    _db.child("patients/$patientUid/appointments").onChildAdded.listen((event) {
      final tarih = event.snapshot.key;
      final bilgi = event.snapshot.value;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("📅 Yeni Randevu ($tarih): $bilgi")),
      );
    });
  }

  void _listenMedications() {
    _db.child("patients/$patientUid/medications").onChildAdded.listen((event) {
      final ilac = event.snapshot.key;
      final dozaj = event.snapshot.value;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("💊 Yeni İlaç: $ilac - $dozaj")),
      );
    });
  }

  Future<void> _fetchNotifications() async {
    if (patientUid.isEmpty) return;
    setState(() => _isLoadingBildirim = true);
    DatabaseEvent snapshot =
        await _db.child("patients/$patientUid/notifications").once();
    List<Map<String, dynamic>> tempList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<dynamic, dynamic> bildirimData =
          snapshot.snapshot.value as Map<dynamic, dynamic>;
      bildirimData.forEach((key, value) {
        tempList.add(Map<String, dynamic>.from(value));
      });
      // Son 5 bildirimi getir
      tempList.sort(
          (a, b) => (b["timestamp"] ?? "").compareTo(a["timestamp"] ?? ""));
      if (tempList.length > 5) tempList = tempList.take(5).toList();
    }

    setState(() {
      _bildirimler = tempList;
      _isLoadingBildirim = false;
    });
  }

  Future<void> _fetchMedications() async {
    if (patientUid.isEmpty) return;
    setState(() => _isLoadingIlac = true);
    DatabaseEvent snapshot =
        await _db.child("patients/$patientUid/medications").once();
    List<Map<String, dynamic>> tempList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<dynamic, dynamic> ilacData =
          snapshot.snapshot.value as Map<dynamic, dynamic>;
      ilacData.forEach((ilacAdi, value) {
        Map<String, dynamic> ilac = Map<String, dynamic>.from(value);
        ilac["adi"] = ilacAdi;
        tempList.add(ilac);
      });
    }

    setState(() {
      _ilaclar = tempList;
      _isLoadingIlac = false;
    });
  }

  Future<void> _fetchAppointments() async {
    if (patientUid.isEmpty) return;
    setState(() => _isLoadingRandevu = true);
    DatabaseEvent snapshot = await _db.child("appointments/$patientUid").once();
    List<Map<String, dynamic>> tempList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<dynamic, dynamic> apptData =
          snapshot.snapshot.value as Map<dynamic, dynamic>;
      apptData.forEach((key, value) {
        tempList.add(Map<String, dynamic>.from(value));
      });
      // Gelecek tarihlileri getir (dilersen burada filtrele)
      tempList = tempList.where((appt) {
        DateTime apptDate =
            DateTime.tryParse(appt["date"] ?? "") ?? DateTime.now();
        return apptDate.isAfter(DateTime.now().subtract(Duration(days: 1)));
      }).toList();
      tempList.sort((a, b) => (a["date"] ?? "").compareTo(b["date"] ?? ""));
    }

    setState(() {
      _randevular = tempList;
      _isLoadingRandevu = false;
    });
  }

  Future<void> _fetchNotificationHistory() async {
    DatabaseEvent snapshot =
        await _db.child("yakins/$uid/notification_history").once();

    if (snapshot.snapshot.exists) {
      Map raw = snapshot.snapshot.value as Map;
      List<Map<String, dynamic>> temp = [];

      raw.forEach((key, val) {
        temp.add({
          "message": val["message"],
          "type": val["type"],
          "timestamp": val["timestamp"],
        });
      });

      // Zaman sırasına göre tersten sırala
      temp.sort((a, b) =>
          (b["timestamp"] as String).compareTo(a["timestamp"] as String));

      setState(() {
        _bildirimler = temp;
      });
    }
  }
}
