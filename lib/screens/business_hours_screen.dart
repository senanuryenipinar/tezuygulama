import 'package:flutter/material.dart';

class BusinessHoursScreen extends StatefulWidget {
  const BusinessHoursScreen({super.key});

  @override
  State<BusinessHoursScreen> createState() => _BusinessHoursScreenState();
}

class _BusinessHoursScreenState extends State<BusinessHoursScreen> {
  // 🔹 GEÇİCİ LOCAL STATE (Firebase'ten gelecek)
  late TimeOfDay openTime;
  late TimeOfDay closeTime;

  @override
  void initState() {
    super.initState();

    // ⏰ Varsayılan saatler
    openTime = const TimeOfDay(hour: 9, minute: 0);
    closeTime = const TimeOfDay(hour: 18, minute: 0);
  }

  Future<void> pickTime(bool isOpen) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isOpen ? openTime : closeTime,
    );

    if (picked != null) {
      setState(() {
        if (isOpen) {
          openTime = picked;
        } else {
          closeTime = picked;
        }
      });
    }
  }

  void save() {
    final open =
        "${openTime.hour.toString().padLeft(2, '0')}:${openTime.minute.toString().padLeft(2, '0')}";
    final close =
        "${closeTime.hour.toString().padLeft(2, '0')}:${closeTime.minute.toString().padLeft(2, '0')}";

    // 🔹 ŞİMDİLİK SADECE LOG (Firebase'e yazacağız)
    debugPrint("Açılış: $open");
    debugPrint("Kapanış: $close");

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Çalışma Saatleri"),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              title: const Text("Açılış Saati"),
              trailing: Text(openTime.format(context)),
              onTap: () => pickTime(true),
            ),
            ListTile(
              title: const Text("Kapanış Saati"),
              trailing: Text(closeTime.format(context)),
              onTap: () => pickTime(false),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: save,
              child: const Text("Kaydet"),
            ),
          ],
        ),
      ),
    );
  }
}
