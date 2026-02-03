import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'my_appointments_screen.dart';

class AppointmentPlaceholderScreen extends StatefulWidget {
  final String businessId;
  final String businessName;

  const AppointmentPlaceholderScreen({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  @override
  State<AppointmentPlaceholderScreen> createState() => _AppointmentPlaceholderScreenState();
}

class _AppointmentPlaceholderScreenState
    extends State<AppointmentPlaceholderScreen> {
  DateTime? selectedDate;
  String? selectedTime;

  String? selectedStaffId;
  String? selectedStaffName;

  bool loading = false;

  // ⏰ GEÇİCİ çalışma saatleri
  List<String> getAvailableTimes() {
    const openHour = 9;
    const closeHour = 18;

    return List.generate(
      closeHour - openHour,
      (i) => "${(openHour + i).toString().padLeft(2, '0')}:00",
    );
  }

  // 📅 Tarih seçimi
  Future<void> pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
        selectedTime = null;
        selectedStaffId = null;
        selectedStaffName = null;
      });
    }
  }

  Future<void> _createAppointmentAndNotify({
    required String customerName,
  }) async {
    final db = FirebaseFirestore.instance;

    await db.runTransaction((tx) async {
      // 1) Appointment
      final apptRef = db.collection('appointments').doc();
      tx.set(apptRef, {
        'businessId': widget.businessId,
        'businessName': widget.businessName,

        'userId': FirebaseAuth.instance.currentUser!.uid,
        'staffId': selectedStaffId,
        'staffName': selectedStaffName,

        'date': Timestamp.fromDate(
          DateTime(
            selectedDate!.year,
            selectedDate!.month,
            selectedDate!.day,
          ),
        ),
        'time': selectedTime,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2) In-app notification (for business)
      final notifRef = db.collection('notifications').doc();
      tx.set(notifRef, {
        'toBusinessId': widget.businessId,
        'type': 'new_appointment',
        'title': 'Yeni randevu',
        'body': '${selectedTime ?? ''} - ${selectedStaffName ?? ''} - $customerName',
        'appointmentId': apptRef.id,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    });
  }

  // ✅ RANDEVU ONAY → FIRESTORE
  Future<void> confirmAppointment() async {
    if (selectedDate == null ||
        selectedStaffId == null ||
        selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tarih, çalışan ve saat seçmelisiniz")),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Giriş yapmalısınız")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final customerName = user.email?.split('@').first ?? 'Müşteri';
      await _createAppointmentAndNotify(customerName: customerName);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Randevu Alındı 🎉"),
          content: Text(
            "İşletme: ${widget.businessName}\n"
            "Tarih: ${selectedDate!.day}.${selectedDate!.month}.${selectedDate!.year}\n"
            "Çalışan: $selectedStaffName\n"
            "Saat: $selectedTime",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyAppointmentsScreen(),
                  ),
                );
              },
              child: const Text("Randevularım"),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Randevu kaydedilemedi: $e")),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF4C2C2),
        title: Text(
          widget.businessName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(40),
          child: Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              "Randevu Oluştur",
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📅 Tarih
            const Text(
              "Tarih Seç",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton(
                      onPressed: pickDate,
                      child: Text(
                        selectedDate == null
                            ? "Tarih Seç"
                            : "${selectedDate!.day}.${selectedDate!.month}.${selectedDate!.year}",
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // 👤 Çalışan (GEÇİCİ)
            if (selectedDate != null) ...[
              const Text(
                "Çalışan Seç",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text("Ayşe"),
                    selected: selectedStaffId == "1",
                    selectedColor: Colors.pinkAccent,
                    onSelected: (_) {
                      setState(() {
                        selectedStaffId = "1";
                        selectedStaffName = "Ayşe";
                        selectedTime = null;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text("Elif"),
                    selected: selectedStaffId == "2",
                    selectedColor: Colors.pinkAccent,
                    onSelected: (_) {
                      setState(() {
                        selectedStaffId = "2";
                        selectedStaffName = "Elif";
                        selectedTime = null;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],

            // ⏰ Saat
            if (selectedDate != null && selectedStaffId != null)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: getAvailableTimes().map((time) {
                  return ChoiceChip(
                    label: Text(time),
                    selected: selectedTime == time,
                    selectedColor: Colors.pinkAccent,
                    onSelected: (_) {
                      setState(() {
                        selectedTime = time;
                      });
                    },
                  );
                }).toList(),
              ),

            const Spacer(),

            // ✅ Onay
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF4C2C2),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: loading
                    ? null
                    : (selectedDate != null &&
                            selectedStaffId != null &&
                            selectedTime != null)
                        ? confirmAppointment
                        : null,
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Randevuyu Onayla"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
