import 'package:flutter/material.dart';

class BusinessClosedDaysScreen extends StatefulWidget {
  const BusinessClosedDaysScreen({super.key});

  @override
  State<BusinessClosedDaysScreen> createState() =>
      _BusinessClosedDaysScreenState();
}

class _BusinessClosedDaysScreenState
    extends State<BusinessClosedDaysScreen> {
  // 🔹 Haftanın günleri
  final Map<int, String> weekDays = {
    DateTime.monday: "Pazartesi",
    DateTime.tuesday: "Salı",
    DateTime.wednesday: "Çarşamba",
    DateTime.thursday: "Perşembe",
    DateTime.friday: "Cuma",
    DateTime.saturday: "Cumartesi",
    DateTime.sunday: "Pazar",
  };

  // 🔹 GEÇİCİ LOCAL STATE (Firebase'ten gelecek)
  final Set<int> weeklyClosedDays = {};
  final List<DateTime> specialClosedDates = [];

  // 📅 Özel gün seçimi
  Future<void> pickSpecialDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
      initialDate: now,
    );

    if (picked != null) {
      setState(() {
        if (!specialClosedDates.any(
          (d) =>
              d.year == picked.year &&
              d.month == picked.month &&
              d.day == picked.day,
        )) {
          specialClosedDates.add(picked);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kapalı Gün Ayarları"),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 📅 Haftalık kapalı günler
          const Text(
            "Haftalık Kapalı Günler",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          ...weekDays.entries.map((entry) {
            final isClosed = weeklyClosedDays.contains(entry.key);

            return CheckboxListTile(
              title: Text(entry.value),
              value: isClosed,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    weeklyClosedDays.add(entry.key);
                  } else {
                    weeklyClosedDays.remove(entry.key);
                  }
                });
              },
            );
          }),

          const Divider(height: 32),

          // 📌 Özel kapalı günler
          const Text(
            "Özel Kapalı Günler",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          ElevatedButton(
            onPressed: pickSpecialDate,
            child: const Text("Tarih Ekle"),
          ),

          const SizedBox(height: 12),

          if (specialClosedDates.isEmpty)
            const Text("Henüz özel kapalı gün eklenmedi"),

          ...specialClosedDates.map((date) {
            return ListTile(
              title: Text(
                "${date.day}.${date.month}.${date.year}",
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  setState(() {
                    specialClosedDates.remove(date);
                  });
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
