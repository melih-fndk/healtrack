import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'patient_contacts.dart';
//import 'package:healtrack/yakin_bildirim_ayarlari.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:healtrack/acil_durum_butonu.dart';

class PatientDashboardPage extends StatefulWidget {
  const PatientDashboardPage({super.key});

  @override
  State<PatientDashboardPage> createState() => _PatientDashboardPageState();
}

class _PatientDashboardPageState extends State<PatientDashboardPage> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final String patientUid = FirebaseAuth.instance.currentUser!.uid;

  // Yükleme durumu için controller
  bool _isLoading = false;

  final TextEditingController _bloodTypeController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();
  final TextEditingController _chronicDiseasesController =
      TextEditingController();
  final TextEditingController _medicationsController = TextEditingController();
  String _patientName = "";

  @override
  void initState() {
    super.initState();
    _fetchEmergencyCard();
    _fetchPatientName();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      saveFcmTokenToDatabase(patientUid);
      checkUpcomingAppointments();
    });
  }

  Future<void> saveFcmTokenToDatabase(String patientUid) async {
    final token = await FirebaseMessaging.instance.getToken();
    await FirebaseDatabase.instance.ref("patients/$patientUid").update({
      "fcmToken": token,
    });
  }

  Future<void> _fetchEmergencyCard() async {
    DatabaseEvent snapshot =
        await _database.ref("patients/$patientUid/emergency_card").once();

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<String, dynamic> data = Map<String, dynamic>.from(
          snapshot.snapshot.value as Map<dynamic, dynamic>);
      setState(() {
        _bloodTypeController.text = data['bloodType'] ?? '';
        _allergiesController.text = data['allergies'] ?? '';
        _chronicDiseasesController.text = data['chronicDiseases'] ?? '';
        _medicationsController.text = data['medications'] ?? '';
      });
    }
  }

  Future<void> _saveEmergencyCard() async {
    await _database.ref("patients/$patientUid/emergency_card").set({
      'bloodType': _bloodTypeController.text,
      'allergies': _allergiesController.text,
      'chronicDiseases': _chronicDiseasesController.text,
      'medications': _medicationsController.text,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Acil durum bilgileri başarıyla güncellendi!')),
      );
    }
  }

  void _showEditEmergencyCard(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🚨 Acil Durum Kartım'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _bloodTypeController,
                decoration: const InputDecoration(labelText: 'Kan Grubu'),
              ),
              TextField(
                controller: _allergiesController,
                decoration: const InputDecoration(labelText: 'Alerjiler'),
              ),
              TextField(
                controller: _chronicDiseasesController,
                decoration:
                    const InputDecoration(labelText: 'Kronik Hastalıklar'),
              ),
              TextField(
                controller: _medicationsController,
                decoration:
                    const InputDecoration(labelText: 'Kullanılan İlaçlar'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          //AcilDurumButonu(onPressed: () {}),
          ElevatedButton(
            onPressed: () {
              _saveEmergencyCard();
              Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Future<void> showMedications() async {
    try {
      // Yükleme göstergesi başlat
      setState(() {
        _isLoading = true;
      });

      DatabaseEvent snapshot =
          await _database.ref("patients/$patientUid/medications").once();

      // Yükleme göstergesi durdur
      setState(() {
        _isLoading = false;
      });

      if (snapshot.snapshot.exists) {
        Map data = snapshot.snapshot.value as Map;
        List medications = data.entries.toList();

        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("💊 İlaçlarım"),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: medications.length,
                itemBuilder: (context, index) {
                  var med = medications[index].value;
                  return ListTile(
                    title: Text(med['name']),
                    subtitle: Text("${med['dosage']} - ${med['frequency']}"),
                    trailing: Text(med['notes'] ?? ''),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Kapat")),
            ],
          ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Kayıtlı ilaç bulunamadı.")),
          );
        }
      }
    } catch (e) {
      // Hata durumunda yükleme göstergesini kapat
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  void _showPatientProfile() async {
    try {
      // Yükleme göstergesi başlat
      setState(() {
        _isLoading = true;
      });

      DatabaseEvent snapshot =
          await _database.ref("patients/$patientUid").once();

      // Yükleme göstergesi durdur
      setState(() {
        _isLoading = false;
      });

      if (!snapshot.snapshot.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profil bilgileri bulunamadı!")),
          );
        }
        return;
      }

      Map<String, dynamic> data = Map<String, dynamic>.from(
          snapshot.snapshot.value as Map<dynamic, dynamic>);

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Profil Bilgilerim"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Ad Soyad: ${data['name'] ?? 'Bilinmiyor'}"),
              Text("E-posta: ${data['email'] ?? 'Bilinmiyor'}"),
              Text("Doğum Tarihi: ${data['birthDate'] ?? 'Bilinmiyor'}"),
              Text("Telefon: ${data['phone'] ?? 'Bilinmiyor'}"),
              Text("Adres: ${data['address'] ?? 'Bilinmiyor'}"),
              Text("Uid: $patientUid"),
              Text("Hasta Kodu : ${data['customId'] ?? 'Bilinmiyor'}"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Kapat"),
            ),
          ],
        ),
      );
    } catch (e) {
      // Hata durumunda yükleme göstergesini kapat
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  Future<void> showAppointments() async {
    try {
      // Yükleme göstergesi başlat
      setState(() {
        _isLoading = true;
      });

      List<Map<String, dynamic>> appointments = await fetchAppointments();

      // Yükleme göstergesi durdur
      setState(() {
        _isLoading = false;
      });

      if (appointments.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Kayıtlı randevu bulunamadı.")),
        );
        return;
      }

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("📅 Randevularım"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: appointments.length,
              itemBuilder: (context, index) {
                var app = appointments[index];
                return ListTile(
                  title: Text("${app['date']} - ${app['time']}"),
                  subtitle: Text(
                      "Doktor: ${app['doctorName']}\n${app['notes'] ?? ''}"),
                );
              },
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Kapat")),
          ],
        ),
      );
    } catch (e) {
      // Hata durumunda yükleme göstergesini kapat
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> fetchAppointments() async {
    final FirebaseAuth auth = FirebaseAuth.instance;
    final String patientUid = auth.currentUser!.uid;

    DatabaseEvent snapshot = await FirebaseDatabase.instance
        .ref("appointments/$patientUid")
        .once(); // 🔥 BURASI DÜZELTİLDİ

    List<Map<String, dynamic>> appointmentsList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<String, dynamic> appointmentData = Map<String, dynamic>.from(
          snapshot.snapshot.value as Map<dynamic, dynamic>);

      appointmentsList = appointmentData.values
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return appointmentsList;
  }

/*
  void showDoctorRequests() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder(
            stream: _database.ref("pending_requests/$patientUid").onValue,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                Map data = snapshot.data!.snapshot.value as Map;
                List requests = data.entries.toList();

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    var request = requests[index];
                    return ListTile(
                      title: Text("Dr. ${request.value['doctorName']}"),
                      subtitle: Text("Tarih: ${request.value['timestamp']}"),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          onPressed: () =>
                              respondRequest(request.key, "accepted"),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () =>
                              respondRequest(request.key, "rejected"),
                        ),
                      ]),
                    );
                  },
                );
              } else {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text("Bekleyen istek bulunmuyor."),
                );
              }
            },
          ),
        ),
      ),
    );
  }
*/
  void showAllDoctors() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder(
            stream: _database.ref("doctors").onValue,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                Map data = snapshot.data!.snapshot.value as Map;
                List doctors = data.entries.toList();

                return ListView.builder(
                  itemCount: doctors.length,
                  itemBuilder: (context, index) {
                    var doctor = doctors[index].value;
                    return ListTile(
                      title: Text(doctor['name'] ?? 'Bilinmeyen Doktor'),
                      subtitle: Text(
                          "Kod: ${doctor['customId'] ?? '-'}\nUzmanlık: ${doctor['specialty'] ?? '-'}\nLisans: ${doctor['licenseNumber'] ?? '-'}"),
                      trailing: IconButton(
                        icon: Icon(Icons.person_add),
                        onPressed: () => sendDoctorConnectionRequest(
                            doctors[index].key, doctor),
                      ),
                    );
                  },
                );
              } else {
                return Padding(
                  padding: EdgeInsets.all(20),
                  child: Text("Kayıtlı doktor bulunamadı."),
                );
              }
            },
          ),
        ),
      ),
    );
  }

  Future<void> sendDoctorConnectionRequest(
      String doctorUid, Map doctorData) async {
    // 🔥 Hastanın kendi adını veritabanından çek
    DatabaseEvent patientSnapshot =
        await _database.ref("patients/$patientUid").once();
    String patientName = "Bilinmeyen Hasta";
    if (patientSnapshot.snapshot.exists) {
      Map data = patientSnapshot.snapshot.value as Map;
      patientName = data['name'] ?? "Bilinmeyen Hasta";
    }

    await _database.ref("pending_requests/$patientUid/$doctorUid").set({
      "status": "pending",
      "timestamp": DateTime.now().toIso8601String(),
      "doctorName": doctorData['name'] ?? "Bilinmeyen Doktor",
      "patientName": patientName, // ✅ Artık gerçek hasta adı burada olacak
    });

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Bağlantı isteği gönderildi!")),
    );
  }

  Future<void> respondRequest(String doctorUid, String response) async {
    await _database.ref("pending_requests/$patientUid/$doctorUid").update({
      "status": response,
    });

    if (response == "accepted") {
      var doctorData = await _database.ref("doctors/$doctorUid").once();
      String doctorName = doctorData.snapshot.child("name").value.toString();

      var patientData = await _database.ref("patients/$patientUid").once();
      String patientName = patientData.snapshot.child("name").value.toString();

      // İlişki kurulumu
      await _database
          .ref("doctor_patient_relations/$doctorUid/patients")
          .update({
        patientUid: {"name": patientName}
      });

      await _database
          .ref("doctor_patient_relations/$patientUid/doctors")
          .update({
        doctorUid: {"name": doctorName}
      });
    } else if (response == "rejected") {
      // İlişkileri sil
      await _database
          .ref("doctor_patient_relations/$doctorUid/patients/$patientUid")
          .remove();
      await _database
          .ref("doctor_patient_relations/$patientUid/doctors/$doctorUid")
          .remove();
      await _database.ref("patients/$patientUid/doctors/$doctorUid").remove();
      await _database.ref("doctors/$doctorUid/patients/$patientUid").remove();

      // 🔥 Doktorun FCM Tokenını çek
      DatabaseEvent doctorSnapshot =
          await _database.ref("doctors/$doctorUid").once();
      if (doctorSnapshot.snapshot.exists) {
        Map data = doctorSnapshot.snapshot.value as Map;
        String? doctorFcmToken = data['fcmToken'];

        if (doctorFcmToken != null) {
          await sendRedNotificationToDoctor(doctorFcmToken);
        }
      }
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("İstek $response")),
    );
  }

  Future<void> sendRedNotificationToDoctor(String fcmToken) async {
    try {
      await FirebaseDatabase.instance.ref("notifications").push().set({
        "to": fcmToken,
        "notification": {
          "title": "Bağlantı İsteği Reddedildi",
          "body": "Hasta, gönderdiğiniz bağlantı isteğini reddetti."
        },
        "data": {
          "click_action": "FLUTTER_NOTIFICATION_CLICK",
        }
      });
    } catch (e) {
      print("Red bildirim gönderilemedi: $e");
    }
  }

  // Düzeltilmiş Doktor Listesi Fonksiyonu
  Future<List<Map<String, dynamic>>> fetchMyDoctors() async {
    try {
      List<Map<String, dynamic>> doctorsList = [];

      // Doktor-hasta ilişkileri referansı
      DatabaseEvent snapshot = await _database
          .ref("doctor_patient_relations/$patientUid/doctors")
          .once();

      if (!snapshot.snapshot.exists || snapshot.snapshot.value == null) {
        return doctorsList;
      }

      Map<dynamic, dynamic> relations =
          snapshot.snapshot.value as Map<dynamic, dynamic>;

      // Her doktor için bilgileri al
      for (var entry in relations.entries) {
        String doctorUid = entry.key.toString();

        // Doktor bilgilerini al
        DatabaseEvent doctorSnapshot =
            await _database.ref("doctors/$doctorUid").once();

        if (doctorSnapshot.snapshot.exists &&
            doctorSnapshot.snapshot.value != null) {
          Map<dynamic, dynamic> doctorData =
              doctorSnapshot.snapshot.value as Map<dynamic, dynamic>;

          // Doktor bilgilerini listeye ekle
          doctorsList.add({
            'uid': doctorUid,
            'name': doctorData['name'],
            'email': doctorData['email'],
            'customId': doctorData['customId'],
          });
        }
      }

      return doctorsList;
    } catch (e) {
      debugPrint("Doktor listesi hatası: $e");
      return [];
    }
  }

  Future<void> _fetchPatientName() async {
    DatabaseEvent snapshot = await _database.ref("patients/$patientUid").once();

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map data = snapshot.snapshot.value as Map;
      setState(() {
        _patientName = data["name"] ?? "";
      });
    }
  }

  void showMyDoctors() async {
    try {
      // Yükleme göstergesi başlat
      setState(() {
        _isLoading = true;
      });

      List<Map<String, dynamic>> myDoctors = await fetchMyDoctors();

      // Yükleme göstergesi durdur
      setState(() {
        _isLoading = false;
      });

      if (myDoctors.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Bağlantılı doktor bulunamadı.")),
          );
        }
        return;
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Doktorlarım"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: myDoctors.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(
                      "Dr. ${myDoctors[index]['name'] ?? 'Bilinmeyen Doktor'}"),
                  subtitle: Text("Kod: ${myDoctors[index]['customId'] ?? '-'}\n"
                      "${myDoctors[index]['email'] ?? '-'}"),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      String doctorUid = myDoctors[index]['uid'];

                      await _database
                          .ref(
                              "doctor_patient_relations/$patientUid/doctors/$doctorUid")
                          .remove();
                      await _database
                          .ref(
                              "doctor_patient_relations/$doctorUid/patients/$patientUid")
                          .remove();
                      await _database
                          .ref("patients/$patientUid/doctors/$doctorUid")
                          .remove();
                      await _database
                          .ref("doctors/$doctorUid/patients/$patientUid")
                          .remove();

                      List<Map<String, dynamic>> updated =
                          await fetchMyDoctors();
                      setState(() {
                        myDoctors = updated;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text("Doktor bağlantısı kaldırıldı.")),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Kapat"),
            ),
          ],
        ),
      );
    } catch (e) {
      // Hata durumunda yükleme göstergesini kapat
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  Future<void> checkUpcomingAppointments() async {
    DatabaseEvent snapshot =
        await _database.ref("appointments/$patientUid").once();
    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map data = snapshot.snapshot.value as Map;

      data.forEach((key, value) {
        String dateStr = value['date'];
        DateTime date = DateTime.tryParse(dateStr) ?? DateTime.now();
        DateTime now = DateTime.now();

        if (date.difference(now).inDays == 1) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    "📅 ${value['doctorName']} ile randevunuza 1 gün kaldı!")),
          );
        }
      });
    }
  }

  Future<void> sendEmergencyData(BuildContext context) async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final patientUid = FirebaseAuth.instance.currentUser!.uid;

      final emergencyData = {
        "latitude": position.latitude,
        "longitude": position.longitude,
        "timestamp": DateTime.now().toIso8601String(),
      };

      // Hasta altına kaydet
      await FirebaseDatabase.instance
          .ref("patients/$patientUid/lastEmergency")
          .set(emergencyData);

      // 📣 Yakınlar altına da yay
      DatabaseEvent contactsSnapshot = await FirebaseDatabase.instance
          .ref("patients/$patientUid/contacts")
          .once();

      if (contactsSnapshot.snapshot.exists) {
        Map<dynamic, dynamic> contacts =
            contactsSnapshot.snapshot.value as Map<dynamic, dynamic>;
        for (var entry in contacts.entries) {
          String relativeUid = entry.value['relativeUid'];
          await FirebaseDatabase.instance
              .ref("yakins/$relativeUid/lastEmergency")
              .set(emergencyData);
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🚨 Acil durum bildirimi gönderildi!")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hata: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hasta Paneli',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.teal.shade700,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal.shade100, Colors.teal.shade50],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 👋 Hoş geldin mesajı
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      "👋 Hoş geldin, $_patientName",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                  // 🧩 Ana içerik grid
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1,
                      children: [
                        _buildTile(
                            "Doktorlarım", Icons.local_hospital, showMyDoctors),
                        _buildTile(
                          "Yakınlarım",
                          Icons.group,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PatientContactsPage()),
                          ),
                        ),
                        _buildTile("🚨 Acil Durum", Icons.emergency, () {
                          sendEmergencyData(context);
                        }),
                        _buildTile(
                            "İlaçlarım", Icons.medication, showMedications),
                        _buildTile(
                            "Randevu", Icons.calendar_today, showAppointments),
                        /*_buildTile(
                          "Bildirim",
                          Icons.notifications,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const YakinBildirimAyarPage()),
                          ),
                        ),*/
                        _buildTile("Acil Kart", Icons.medical_services,
                            () => _showEditEmergencyCard(context)),
                        _buildTile("Doktorlar", Icons.add_circle_outline,
                            showAllDoctors),
                        _buildTile("Profil", Icons.person, _showPatientProfile),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditEmergencyCard(context),
        backgroundColor: Colors.red,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }

  Widget _buildTile(String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.white,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: Colors.teal.shade700),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
