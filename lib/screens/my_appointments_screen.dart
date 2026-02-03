import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Randevularım"),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('userId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Henüz randevunuz yok"));
          }

          final docs = snapshot.data!.docs;

          final upcoming = <Map<String, dynamic>>[];
          final past = <Map<String, dynamic>>[];

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final Timestamp timestamp = data['date'];
            final DateTime date = timestamp.toDate();
            if (date.isAfter(now) || date.isAtSameMomentAs(now)) {
              upcoming.add(data);
            } else {
              past.add(data);
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (upcoming.isNotEmpty) ...[
                const Text(
                  "Gelecek Randevular",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 8),
                ...upcoming.map((data) {
                  final Timestamp timestamp = data['date'];
                  final DateTime date = timestamp.toDate();
                  final String businessName = data['businessName'] ?? '';
                  final String time = data['time'] ?? '';
                  final String status = data['status'] ?? '';
                  return _appointmentCard(
                    businessName: businessName,
                    date: date,
                    time: time,
                    status: status,
                  );
                }).toList(),
              ],
              if (upcoming.isNotEmpty && past.isNotEmpty) const SizedBox(height: 24),
              if (past.isNotEmpty) ...[
                const Text(
                  "Geçmiş Randevular",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 8),
                ...past.map((data) {
                  final Timestamp timestamp = data['date'];
                  final DateTime date = timestamp.toDate();
                  final String businessName = data['businessName'] ?? '';
                  final String time = data['time'] ?? '';
                  final String status = data['status'] ?? '';
                  return _appointmentCard(
                    businessName: businessName,
                    date: date,
                    time: time,
                    status: status,
                  );
                }).toList(),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _appointmentCard({
    required String businessName,
    required DateTime date,
    required String time,
    required String status,
  }) {
    late String statusText;
    late Color statusColor;

    switch (status) {
      case 'pending':
        statusText = "Bekliyor";
        statusColor = Colors.orange;
        break;
      case 'approved':
        statusText = "Onaylandı";
        statusColor = Colors.green;
        break;
      case 'cancelled':
        statusText = "İptal Edildi";
        statusColor = Colors.red;
        break;
      case 'completed':
      case 'done':
        statusText = "Tamamlandı";
        statusColor = Colors.green;
        break;
      default:
        statusText = "Bilinmiyor";
        statusColor = Colors.grey;
        break;
    }

    final formattedDate = "${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}";
    final formattedTime = time.length == 5 ? time : "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

    return Card(
      child: ListTile(
        title: Text(businessName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("$formattedDate - $formattedTime"),
            const SizedBox(height: 4),
            Text(
              "Durum: $statusText",
              style: TextStyle(color: statusColor),
            ),
          ],
        ),
      ),
    );
  }
}