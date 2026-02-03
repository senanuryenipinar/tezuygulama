import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'my_appointments_screen.dart';
import 'home_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Giriş yapılmamış")),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final bool isBusiness = data['role'] == 'business';

        return Scaffold(
          appBar: AppBar(
            title: const Text("Hesabım"),
            backgroundColor: const Color(0xFFF7C7CC),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFF7C7CC),
                      child: Icon(
                        isBusiness ? Icons.store : Icons.person,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                        isBusiness ? "İşletme Hesabı" : "Kullanıcı Hesabı"),
                    subtitle: Text(user.email ?? ""),
                  ),
                ),

                const SizedBox(height: 24),

                if (!isBusiness) ...[
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: const Text("Randevularım"),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyAppointmentsScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                ],

                ListTile(
                  leading:
                      const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    "Çıkış Yap",
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();

                    if (!context.mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HomeScreen(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
