import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum AccountType { user, business }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // AUTH
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  // BUSINESS INFO
  final businessNameCtrl = TextEditingController();
  final ownerNameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();

  AccountType selectedType = AccountType.user;
  String? selectedCategory;

  bool loading = false;

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    businessNameCtrl.dispose();
    ownerNameCtrl.dispose();
    phoneCtrl.dispose();
    addressCtrl.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
      _error("Email ve şifre zorunlu");
      return;
    }

    if (selectedType == AccountType.business) {
      if (businessNameCtrl.text.isEmpty ||
          ownerNameCtrl.text.isEmpty ||
          phoneCtrl.text.isEmpty ||
          selectedCategory == null) {
        _error("İşletme bilgileri ve kategori zorunlu");
        return;
      }
    }

    setState(() => loading = true);

    try {
      final cred =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );

      final uid = cred.user!.uid;

      // USERS
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'email': emailCtrl.text.trim(),
        'role': selectedType == AccountType.business ? 'business' : 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // BUSINESSES
      if (selectedType == AccountType.business) {
        await FirebaseFirestore.instance
            .collection('businesses')
            .doc(uid)
            .set({
          'name': businessNameCtrl.text.trim(),
          'ownerName': ownerNameCtrl.text.trim(),
          'phone': phoneCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'address': addressCtrl.text.trim(),
          'category': selectedCategory,
            'isActive': true, // 🔥 EKLENEN SATIR
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      _error("Kayıt başarısız: $e");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Kayıt Ol")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // AUTH
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Şifre"),
            ),

            const SizedBox(height: 16),

            // ACCOUNT TYPE
            RadioListTile(
              title: const Text("Kullanıcı"),
              value: AccountType.user,
              groupValue: selectedType,
              onChanged: (v) => setState(() => selectedType = v!),
            ),
            RadioListTile(
              title: const Text("İşletme"),
              value: AccountType.business,
              groupValue: selectedType,
              onChanged: (v) => setState(() => selectedType = v!),
            ),

            // BUSINESS FORM
            if (selectedType == AccountType.business) ...[
              const Divider(height: 32),

              TextField(
                controller: businessNameCtrl,
                decoration: const InputDecoration(labelText: "İşletme Adı"),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: ownerNameCtrl,
                decoration:
                    const InputDecoration(labelText: "İşletme Sahibi"),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: "Telefon"),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: "Adres"),
              ),
              const SizedBox(height: 16),

              FutureBuilder<QuerySnapshot>(
  future: FirebaseFirestore.instance
      .collection('categories')
      .get(),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const LinearProgressIndicator();
    }

    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
      return const Text(
        "Kategori bulunamadı",
        style: TextStyle(color: Colors.red),
      );
    }

    final items = snapshot.data!.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final name = data['name'];

      if (name == null) return null;
      return name.toString().trim(); // ⭐ KRİTİK
    }).whereType<String>().toList();

    return DropdownButtonFormField<String>(
      value: selectedCategory,
      hint: const Text("Kategori Seç"),
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
      ),
      items: items.map((e) {
        return DropdownMenuItem(
          value: e,
          child: Text(e),
        );
      }).toList(),
      onChanged: (v) => setState(() => selectedCategory = v),
    );
  },
),

            ],

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: loading ? null : register,
              child: loading
                  ? const CircularProgressIndicator()
                  : const Text("Kayıt Ol"),
            ),
          ],
        ),
      ),
    );
  }
}
