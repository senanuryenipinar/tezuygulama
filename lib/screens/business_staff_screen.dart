import 'package:flutter/material.dart';

class BusinessStaffScreen extends StatefulWidget {
  const BusinessStaffScreen({super.key});

  @override
  State<BusinessStaffScreen> createState() => _BusinessStaffScreenState();
}

class _BusinessStaffScreenState extends State<BusinessStaffScreen> {
  final TextEditingController controller = TextEditingController();

  // 🔹 GEÇİCİ LOCAL STATE (Firebase'ten gelecek)
  final List<_Staff> staffList = [];

  void addStaff() {
    final name = controller.text.trim();
    if (name.isEmpty) return;

    setState(() {
      staffList.add(
        _Staff(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
        ),
      );
      controller.clear();
    });
  }

  void removeStaff(String id) {
    setState(() {
      staffList.removeWhere((s) => s.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Çalışanlar"),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: "Çalışan Adı",
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: addStaff,
              child: const Text("Ekle"),
            ),
            const Divider(),

            // 👤 Çalışan listesi
            Expanded(
              child: staffList.isEmpty
                  ? const Center(
                      child: Text("Henüz çalışan eklenmedi"),
                    )
                  : ListView.builder(
                      itemCount: staffList.length,
                      itemBuilder: (context, index) {
                        final staff = staffList[index];

                        return ListTile(
                          title: Text(staff.name),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => removeStaff(staff.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🔹 GEÇİCİ MODEL (Firebase modeline dönüşecek)
class _Staff {
  final String id;
  final String name;

  _Staff({required this.id, required this.name});
}
