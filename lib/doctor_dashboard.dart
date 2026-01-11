import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:healtrack/hasta_rapor_randevu_ekle.dart';
//import 'package:flutter/services.dart'; // 📌 Eklenen import

class DoctorDashboardPage extends StatefulWidget {
  const DoctorDashboardPage({super.key});

  @override
  State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}

class _DoctorDashboardPageState extends State<DoctorDashboardPage> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final String doctorUid = FirebaseAuth.instance.currentUser!.uid;

  /*
  // hasta ekleme fonksiyonu
  void _addPatient() async {
    TextEditingController patientIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hasta Ekle"),
        content: TextField(
          controller: patientIdController,
          decoration: const InputDecoration(labelText: "Hasta Kodu Girin"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal"),
          ),
          ElevatedButton(
            onPressed: () async {
              String customId = patientIdController.text.trim();

              // customId ile hasta UID'sini bul
              DatabaseEvent mappingSnapshot = await _database
                  .ref("patients")
                  .orderByChild("customId")
                  .equalTo(customId)
                  .once();

              if (mappingSnapshot.snapshot.value == null) {
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Hasta kodu bulunamadı!")),
                );
                return;
              }

              Map data = mappingSnapshot.snapshot.value as Map;
              String patientUid = data.keys.first;
              Map patientData = data[patientUid];
              String patientName = patientData['name'] ?? 'Bilinmeyen Hasta';

              // 🔥 Doktor bilgilerini çek (customId dahil)
              DatabaseEvent doctorSnapshot =
                  await _database.ref("doctors/$doctorUid").once();

              String doctorName = "Bilinmeyen Doktor";

              if (doctorSnapshot.snapshot.exists) {
                Map doctorData = doctorSnapshot.snapshot.value as Map;
                doctorName = doctorData['name'] ?? 'Bilinmeyen Doktor';
              }

              // 🔥 Yeni: İstek gönder
              await _database
                  .ref("pending_requests/$patientUid/$doctorUid")
                  .set({
                "status": "pending",
                "timestamp": DateTime.now().toIso8601String(),
                "doctorName": doctorName,
                "patientName": patientName,
              });

              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text("Hasta bağlantı isteği gönderildi!")),
              );
            },
            child: const Text("Ekle"),
          ),
        ],
      ),
    );
  }
*/

  void showIncomingRequests() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder(
            stream: _database.ref("pending_requests").onValue,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                Map data = snapshot.data!.snapshot.value as Map;
                List requests = [];

                data.forEach((patientUid, doctorRequests) {
                  if (doctorRequests[doctorUid] != null &&
                      doctorRequests[doctorUid]['status'] == "pending") {
                    requests.add({
                      'patientUid': patientUid,
                      'patientName': doctorRequests[doctorUid]['patientName'],
                    });
                  }
                });

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    var req = requests[index];
                    return ListTile(
                      title: Text(req['patientName']),
                      subtitle: Text("Bağlantı isteği gönderdi"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => doctorRespondRequest(
                                req['patientUid'], "accepted"),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => doctorRespondRequest(
                                req['patientUid'], "rejected"),
                          ),
                        ],
                      ),
                    );
                  },
                );
              } else {
                return const Center(
                    child: Text("Gelen bağlantı isteği bulunmuyor."));
              }
            },
          ),
        ),
      ),
    );
  }

  void _showDoctorProfile() async {
    DatabaseEvent snapshot = await _database.ref("doctors/$doctorUid").once();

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

    Future.delayed(Duration.zero, () {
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
              Text("Uzmanlık: ${data['specialty'] ?? 'Bilinmiyor'}"),
              Text("Lisans No: ${data['licenseNumber'] ?? 'Bilinmiyor'}"),
              Text("Telefon: ${data['phone'] ?? 'Bilinmiyor'}"),
              Text("Adres: ${data['address'] ?? 'Bilinmiyor'}"),
              Text("Uid: $doctorUid"),
              Text("Doktor Kodu: ${data['customId'] ?? 'Bilinmiyor'}"),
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
    });
  }

  Future<List<Map<String, dynamic>>> fetchMyPatients() async {
    DatabaseEvent snapshot = await _database
        .ref("doctor_patient_relations/$doctorUid/patients")
        .once();

    List<Map<String, dynamic>> patientsList = [];

    if (snapshot.snapshot.exists && snapshot.snapshot.value != null) {
      Map<dynamic, dynamic> patientUids =
          snapshot.snapshot.value as Map<dynamic, dynamic>;

      for (var patientUid in patientUids.keys) {
        String uid = patientUid.toString();
        DatabaseEvent patientSnapshot =
            await _database.ref("patients/$uid").once();

        if (patientSnapshot.snapshot.exists &&
            patientSnapshot.snapshot.value != null) {
          Map<dynamic, dynamic> rawData =
              patientSnapshot.snapshot.value as Map<dynamic, dynamic>;
          Map<String, dynamic> patientData = {};
          rawData.forEach((key, value) {
            patientData[key.toString()] = value;
          });

          patientData['uid'] = uid;
          patientsList.add(patientData);
        }
      }
    }
    return patientsList;
  }

  void showMyPatients() async {
    List<Map<String, dynamic>> myPatients = await fetchMyPatients();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text("Hastalarım"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              itemCount: myPatients.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(myPatients[index]['name'] ?? 'Bilinmeyen Hasta'),
                  subtitle: Text(myPatients[index]['email'] ?? '-'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      String patientUid = myPatients[index]['uid'];

                      // Firebase silme işlemleri
                      await _database
                          .ref(
                              "doctor_patient_relations/$doctorUid/patients/$patientUid")
                          .remove();
                      await _database
                          .ref("doctors/$doctorUid/patients/$patientUid")
                          .remove();
                      await _database
                          .ref("patients/$patientUid/doctors/$doctorUid")
                          .remove();

                      // Doktor customId’sini çek
                      DatabaseEvent snapshot =
                          await _database.ref("doctors/$doctorUid").once();
                      if (snapshot.snapshot.exists) {
                        Map data = snapshot.snapshot.value as Map;
                        String customDoctorId = data['customId'] ?? '';
                        if (customDoctorId.isNotEmpty) {
                          await _database
                              .ref(
                                  "doctor_patient_relations/$patientUid/doctors/$customDoctorId")
                              .remove();
                        }
                      }

                      // 🔁 Listeyi güncelle
                      myPatients = await fetchMyPatients();
                      setState(() {});
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

//kabul ret

  Future<void> doctorRespondRequest(String patientUid, String response) async {
    String doctorUid = FirebaseAuth.instance.currentUser!.uid;

    await _database.ref("pending_requests/$patientUid/$doctorUid").update({
      "status": response,
    });

    if (response == "accepted") {
      var patientData = await _database.ref("patients/$patientUid").once();
      String patientName = patientData.snapshot.child("name").value.toString();

      var doctorData = await _database.ref("doctors/$doctorUid").once();
      String doctorName = doctorData.snapshot.child("name").value.toString();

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
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("İstek $response")));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkRejectedRequests();
    });
  }

  Future<void> checkRejectedRequests() async {
    String doctorUid = FirebaseAuth.instance.currentUser!.uid;
    DatabaseEvent snapshot = await _database.ref("pending_requests").once();

    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;

      data.forEach((patientUid, requests) {
        if (requests[doctorUid] != null &&
            requests[doctorUid]['status'] == "rejected") {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text("İstek Reddedildi"),
              content:
                  Text("Bir hastaya gönderdiğiniz bağlantı isteği reddedildi."),
              actions: [
                TextButton(
                  child: Text("Tamam"),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
          );

          // İsteği veritabanından temizle
          _database.ref("pending_requests/$patientUid/$doctorUid").remove();
        }
      });
    }
  }

  // 📦 Doktor Paneli Modern UI (yeni layout)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Doktor Paneli",
          style: TextStyle(color: Color.fromARGB(255, 255, 255, 255)),
        ),
        backgroundColor: const Color.fromARGB(255, 16, 36, 161),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StreamBuilder(
              stream: _database.ref("pending_requests").onValue,
              builder: (context, snapshot) {
                int count = 0;
                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  Map data = snapshot.data!.snapshot.value as Map;
                  data.forEach((patientUid, doctorRequests) {
                    if (doctorRequests[doctorUid] != null &&
                        doctorRequests[doctorUid]['status'] == "pending") {
                      count++;
                    }
                  });
                }
                return Stack(
                  children: [
                    IconButton(
                      icon: Icon(Icons.notifications,
                          color: const Color.fromARGB(
                              255, 245, 2, 2)), // ikon rengi
                      onPressed: showIncomingRequests,
                    ),
                    if (count > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.orange, // rozet arkaplan rengi
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            "$count",
                            style: const TextStyle(
                              color: Colors.black, // sayı rengi
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                  ],
                );
              },
            ),
          )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.indigo.shade100, Colors.indigo.shade50],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
          children: [
            _buildDoctorTile("Hastalarım", Icons.people, showMyPatients),
            _buildDoctorTile("İstekler", Icons.link, showIncomingRequests),
            _buildDoctorTile("Profilim", Icons.person, _showDoctorProfile),
            _buildDoctorTile("Randevu Ekle", Icons.calendar_month, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const HastaEklemeEkrani(islem: "randevu")),
              );
            }),
            _buildDoctorTile("İlaç Ekle", Icons.medication, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const HastaEklemeEkrani(islem: "ilac")),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorTile(String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: Colors.white,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 36, color: Colors.indigo.shade700),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
