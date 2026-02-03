import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BusinessAppointmentsScreen extends StatelessWidget {
  const BusinessAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Giriş yapılmamış')),
      );
    }

    final businessId = user.uid.trim(); // 🔥 NETLEŞTİRİLDİ

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gelen Randevular'),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('businessId', isEqualTo: businessId)
            .where('status', isEqualTo: 'pending') // 🔥 SABİT
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Henüz gelen randevu yok',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              return AppointmentCard(
                docId: docs[index].id,
                customerName: data['userName'] ?? 'Müşteri',
                service: data['service'] ?? '',
                status: data['status'] ?? 'pending',
                date: (data['date'] as Timestamp).toDate(),
                time: data['time'] ?? '',
              );
            },
          );
        },
      ),
    );
  }
}

class AppointmentCard extends StatelessWidget {
  final String docId;
  final String customerName;
  final String service;
  final String status;
  final DateTime date;
  final String time;

  const AppointmentCard({
    super.key,
    required this.docId,
    required this.customerName,
    required this.service,
    required this.status,
    required this.date,
    required this.time,
  });

  Future<void> _updateStatus(
      BuildContext context, String newStatus) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(docId)
        .update({'status': newStatus});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Durum güncellendi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                customerName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 6),
          Text(service),
          const SizedBox(height: 6),
          Text(
            '${date.day}.${date.month}.${date.year}  $time',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),

          if (status == 'pending')
            Row(
              children: [
                ElevatedButton(
                  onPressed: () => _updateStatus(context, 'approved'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  child: const Text('Onayla'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _updateStatus(context, 'cancelled'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                  child: const Text('İptal'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});

  Color get color {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String get text {
    switch (status) {
      case 'approved':
        return 'Onaylandı';
      case 'cancelled':
        return 'İptal';
      default:
        return 'Beklemede';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}