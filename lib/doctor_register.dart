import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
//import 'package:healtrack/doktor_giris.dart';

String generateCustomId({required int length}) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rand = Random.secure();
  return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
}

class DoctorRegisterPage extends StatefulWidget {
  const DoctorRegisterPage({super.key});

  @override
  State<DoctorRegisterPage> createState() => _DoctorRegisterPageState();
}

class _DoctorRegisterPageState extends State<DoctorRegisterPage> {
  String _selectedRole = 'doctor';
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _specialtyController = TextEditingController();
  final TextEditingController _licenseNumberController =
      TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String userType = 'doctor';
  final TextEditingController _patientCodeController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _specialtyController.dispose();
    _licenseNumberController.dispose();
    _patientCodeController.dispose();
    _phoneController.dispose();

    super.dispose();
  }

  String hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        UserCredential userCredential =
            await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        String uid = userCredential.user!.uid;
        String customId = generateCustomId(length: 6);

        await FirebaseDatabase.instance.ref("users/$uid").set({
          'uid': uid,
          'customId': customId,
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'role': _selectedRole,
        });

        if (_selectedRole == 'doctor') {
          await FirebaseDatabase.instance.ref("doctors/$uid").set({
            'uid': uid,
            'customId': customId,
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'specialty': _specialtyController.text.trim(),
            'licenseNumber': _licenseNumberController.text.trim(),
            'role': 'doctor',
            'createdAt': ServerValue.timestamp,
          });
        } else if (_selectedRole == 'yakin') {
          // Hasta koduyla hasta ilişkisi kur
          DatabaseReference patientsRef =
              FirebaseDatabase.instance.ref("users");
          final snapshot = await patientsRef
              .orderByChild('customId')
              .equalTo(_patientCodeController.text.trim())
              .once();

          if (snapshot.snapshot.exists) {
            String patientUid =
                (snapshot.snapshot.value as Map).entries.first.key;

            await FirebaseDatabase.instance.ref("yakins/$uid").set({
              'uid': uid,
              'customId': customId,
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'patientUid': patientUid,
              'createdAt': ServerValue.timestamp,
            });

            // Hasta altına da ilişkiyi ekle
            await FirebaseDatabase.instance
                .ref("patients/$patientUid/contacts/$uid")
                .set({
              'relativeUid': uid,
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'phone': _phoneController.text.trim(), // <-- eklenen satır
            });
          } else {
            _showErrorMessage("Hasta kodu geçersiz!");
            await userCredential.user!.delete();
            setState(() => _isLoading = false);
            return;
          }
        }

        await userCredential.user!
            .updateDisplayName(_nameController.text.trim());

        _showSuccessMessage("Kayıt başarılı! Giriş yapabilirsiniz.");
        if (mounted) Navigator.pop(context);
      } catch (e) {
        _showErrorMessage("Kayıt başarısız: $e");
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red,
      textColor: Colors.white,
    );
  }

  void _showSuccessMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade200, Colors.teal.shade700],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Geri butonu
                    Align(
                      alignment: Alignment.topLeft,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Doktor ikonu
                    Container(
                      width: 100,
                      height: 100,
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
                        Icons.medical_services,
                        size: 60,
                        color: Colors.teal.shade700,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Başlık
                    const Text(
                      'Doktor/Yakın Kaydı',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 40),

                    // İsim Soyisim alanı
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        hintText: 'Ad Soyad',
                        prefixIcon:
                            const Icon(Icons.person, color: Colors.teal),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // E-posta alanı
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        hintText: 'E-posta Adresiniz',
                        prefixIcon: const Icon(Icons.email, color: Colors.teal),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'Telefon Numarası',
                        prefixIcon: const Icon(Icons.phone, color: Colors.teal),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 15,
                          horizontal: 20,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Lütfen telefon numaranızı girin';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),
                    // Doktor ise uzmanlık ve lisans numarası göster
                    if (_selectedRole == 'doctor') ...[
                      TextFormField(
                        controller: _specialtyController,
                        decoration: InputDecoration(
                          hintText: 'Uzmanlık Alanı',
                          prefixIcon: const Icon(Icons.medical_information,
                              color: Colors.teal),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _licenseNumberController,
                        decoration: InputDecoration(
                          hintText: 'Lisans Numarası',
                          prefixIcon:
                              const Icon(Icons.numbers, color: Colors.teal),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Yakın seçilirse hasta kodu göster
                    if (_selectedRole == 'yakin') ...[
                      TextFormField(
                        controller: _patientCodeController,
                        decoration: InputDecoration(
                          hintText: 'Hasta Kodu',
                          prefixIcon:
                              const Icon(Icons.code, color: Colors.teal),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Şifre alanı
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_isPasswordVisible,
                      decoration: InputDecoration(
                        hintText: 'Şifreniz',
                        prefixIcon: const Icon(Icons.lock, color: Colors.teal),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.teal,
                          ),
                          onPressed: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Şifre tekrar alanı
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: !_isConfirmPasswordVisible,
                      decoration: InputDecoration(
                        hintText: 'Şifrenizi Tekrar Girin',
                        prefixIcon:
                            const Icon(Icons.lock_outline, color: Colors.teal),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isConfirmPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.teal,
                          ),
                          onPressed: () {
                            setState(() {
                              _isConfirmPasswordVisible =
                                  !_isConfirmPasswordVisible;
                            });
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Dropdown kullanıcı tipi seçimi
                    DropdownButtonFormField<String>(
                      value: _selectedRole,
                      onChanged: (value) {
                        setState(() {
                          _selectedRole = value!;
                        });
                      },
                      items: const [
                        DropdownMenuItem(
                            value: 'doctor', child: Text('Doktor')),
                        DropdownMenuItem(value: 'yakin', child: Text('Yakın')),
                      ],
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon:
                            const Icon(Icons.person_pin, color: Colors.teal),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Kayıt Ol butonu
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _register,
                        child: _isLoading
                            ? CircularProgressIndicator(color: Colors.teal)
                            : const Text('Kayıt Ol'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
