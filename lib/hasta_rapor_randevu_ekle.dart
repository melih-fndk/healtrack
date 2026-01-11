import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class HastaEklemeEkrani extends StatefulWidget {
  final String islem; // 'randevu' ya da 'ilac'

  const HastaEklemeEkrani({super.key, required this.islem});

  @override
  State<HastaEklemeEkrani> createState() => _HastaEklemeEkraniState();
}

class _HastaEklemeEkraniState extends State<HastaEklemeEkrani> {
  final _db = FirebaseDatabase.instance.ref();
  final _auth = FirebaseAuth.instance;

  List<Map<String, dynamic>> hastalar = [];
  String? secilenHastaUid;

  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  final randevuNotController = TextEditingController();

  List<TextEditingController> ilacAdControllers = [TextEditingController()];
  List<TextEditingController> ilacDozControllers = [TextEditingController()];
  List<TextEditingController> ilacSiklikControllers = [TextEditingController()];
  List<TextEditingController> ilacNotControllers = [TextEditingController()];

  @override
  void initState() {
    super.initState();
    doktorHastalariniGetir();
  }

  Future<void> doktorHastalariniGetir() async {
    String doktorUid = _auth.currentUser!.uid;
    DatabaseEvent snapshot =
        await _db.child("doctor_patient_relations/$doktorUid/patients").once();
    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      for (var entry in data.entries) {
        var hastaUid = entry.key;
        var hastaSnap = await _db.child("patients/$hastaUid").once();
        if (hastaSnap.snapshot.exists) {
          Map hasta = hastaSnap.snapshot.value as Map;
          hastalar.add({
            'uid': hastaUid,
            'name': hasta['name'] ?? 'Bilinmeyen Hasta',
          });
        }
      }
      setState(() {});
    }
  }

  void ilacAlanEkle() {
    setState(() {
      ilacAdControllers.add(TextEditingController());
      ilacDozControllers.add(TextEditingController());
      ilacSiklikControllers.add(TextEditingController());
      ilacNotControllers.add(TextEditingController());
    });
  }

  Future<void> randevuKaydet() async {
    if (secilenHastaUid == null || selectedDate == null || selectedTime == null)
      return;

    String doktorUid = _auth.currentUser!.uid;
    var doktorSnap = await _db.child("doctors/$doktorUid").once();
    String doktorAd = doktorSnap.snapshot.child("name").value.toString();

    await _db.child("appointments/$secilenHastaUid").push().set({
      "date":
          "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}",
      "time":
          "${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}",
      "notes": randevuNotController.text,
      "doctorUid": doktorUid,
      "doctorName": doktorAd,
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Randevu kaydedildi.")));
    await logNotification(
        secilenHastaUid!, "randevu", "Yeni randevu oluşturuldu");
    // İlgili hastaya bağlı olan tüm yakınlara bildirim geçmişi yaz
    DatabaseEvent snapshot =
        await FirebaseDatabase.instance.ref("yakins").once();
    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      data.forEach((yakinUid, detay) {
        if (detay["patientUid"] == secilenHastaUid) {
          FirebaseDatabase.instance
              .ref("yakins/$yakinUid/notification_history")
              .push()
              .set({
            "message": "Doktor yeni randevu oluşturdu.",
            "type": "appointment",
            "timestamp": DateTime.now().toIso8601String(),
          });
        }
      });
    }
  }

  Future<void> ilacKaydet() async {
    if (secilenHastaUid == null) return;
    String doktorUid = _auth.currentUser!.uid;

    for (int i = 0; i < ilacAdControllers.length; i++) {
      if (ilacAdControllers[i].text.isNotEmpty) {
        await _db.child("patients/$secilenHastaUid/medications").push().set({
          "name": ilacAdControllers[i].text,
          "dosage": ilacDozControllers[i].text,
          "frequency": ilacSiklikControllers[i].text,
          "notes": ilacNotControllers[i].text,
          "doctorUid": doktorUid,
        });
      }
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("İlaçlar kaydedildi.")));
    await logNotification(
        secilenHastaUid!, "ilac", "Yeni ilaç bilgisi kaydedildi");

    DatabaseEvent snapshot =
        await FirebaseDatabase.instance.ref("yakins").once();
    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      data.forEach((yakinUid, detay) {
        if (detay["patientUid"] == secilenHastaUid) {
          FirebaseDatabase.instance
              .ref("yakins/$yakinUid/notification_history")
              .push()
              .set({
            "message": "Doktor hastaya yeni ilaç yazdı.",
            "type": "medication",
            "timestamp": DateTime.now().toIso8601String(),
          });
        }
      });
    }
  }

  Future<void> logNotification(
      String hastaUid, String type, String message) async {
    final snapshot = await FirebaseDatabase.instance
        .ref("patients/$hastaUid/contacts")
        .once();

    if (snapshot.snapshot.exists) {
      Map data = snapshot.snapshot.value as Map;
      for (var yakinUid in data.keys) {
        await FirebaseDatabase.instance
            .ref("yakins/$yakinUid/notification_history")
            .push()
            .set({
          "type": type,
          "message": message,
          "timestamp": DateTime.now().toIso8601String(),
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.islem == "randevu" ? "Randevu Ekle" : "İlaç Ekle")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: secilenHastaUid,
              items: hastalar.map((hasta) {
                return DropdownMenuItem<String>(
                  value: hasta['uid'],
                  child: Text(hasta['name']),
                );
              }).toList(),
              onChanged: (val) => setState(() => secilenHastaUid = val),
              decoration: const InputDecoration(labelText: "Hasta Seçin"),
            ),
            const SizedBox(height: 16),
            if (widget.islem == "randevu") ...[
              ElevatedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text(selectedDate == null
                    ? "Tarih Seç"
                    : "${selectedDate!.day}.${selectedDate!.month}.${selectedDate!.year}"),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text(selectedTime == null
                    ? "Saat Seç"
                    : "${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}"),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedTime = picked;
                    });
                  }
                },
              ),
              TextField(
                controller: randevuNotController,
                decoration: const InputDecoration(labelText: "Not"),
              ),
              ElevatedButton(
                onPressed: randevuKaydet,
                child: const Text("Randevuyu Kaydet"),
              )
            ] else ...[
              Expanded(
                child: ListView.builder(
                  itemCount: ilacAdControllers.length,
                  itemBuilder: (context, index) {
                    return Column(
                      children: [
                        Text("💊 İlaç ${index + 1}",
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        TextField(
                          controller: ilacAdControllers[index],
                          decoration:
                              const InputDecoration(labelText: "İlaç Adı"),
                        ),
                        TextField(
                          controller: ilacDozControllers[index],
                          decoration: const InputDecoration(labelText: "Dozaj"),
                        ),
                        TextField(
                          controller: ilacSiklikControllers[index],
                          decoration: const InputDecoration(
                              labelText: "Kullanım Sıklığı"),
                        ),
                        TextField(
                          controller: ilacNotControllers[index],
                          decoration:
                              const InputDecoration(labelText: "Notlar"),
                        ),
                        const Divider(),
                      ],
                    );
                  },
                ),
              ),
              ElevatedButton.icon(
                onPressed: ilacAlanEkle,
                icon: const Icon(Icons.add),
                label: const Text("İlaç Alanı Ekle"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: ilacKaydet,
                child: const Text("Tüm İlaçları Kaydet"),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
