import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:healtrack/yakin_bildirim_ayarlari.dart';

class PatientContactsPage extends StatefulWidget {
  const PatientContactsPage({super.key});

  @override
  State<PatientContactsPage> createState() => _PatientContactsPageState();
}

class _PatientContactsPageState extends State<PatientContactsPage> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final String patientUid = FirebaseAuth.instance.currentUser!.uid;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  void addContact() async {
    if (nameController.text.isEmpty || phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Lütfen adı ve telefon numarasını girin."),
      ));
      return;
    }

    final generatedCustomCode =
        DateTime.now().millisecondsSinceEpoch.toString().substring(7);

    await _database.ref("patients/$patientUid/contacts").push().set({
      "name": nameController.text.trim(),
      "phone": phoneController.text.trim(),
      "email": emailController.text.trim(),
      "relativeCode": generatedCustomCode,
      "relativeUid": "",
    });

    nameController.clear();
    phoneController.clear();
    emailController.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Yakın başarıyla eklendi!")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yakınlarım")),
      body: Column(
        children: [
          const SizedBox(height: 10),
          const Text("Kayıtlı Yakınlar",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Expanded(
            child: StreamBuilder(
              stream: _database.ref("patients/$patientUid/contacts").onValue,
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  Map data = snapshot.data!.snapshot.value as Map;
                  List contacts = data.entries.toList();

                  return ListView.builder(
                    itemCount: contacts.length,
                    itemBuilder: (context, index) {
                      var contact = contacts[index];
                      return ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(contact.value['name']),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                contact.value['phone'] ?? 'Telefon bilinmiyor'),
                            if (contact.value['relativeCode'] != null)
                              Text("Kod: ${contact.value['relativeCode']}",
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.settings,
                                  color: Colors.teal),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => YakinBildirimAyarPage(
                                        relativeUid:
                                            contact.value['relativeUid']),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () {
                                _database
                                    .ref(
                                        "patients/$patientUid/contacts/${contact.key}")
                                    .remove();
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                } else {
                  return const Center(child: Text("Kayıtlı yakın bulunmuyor."));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
