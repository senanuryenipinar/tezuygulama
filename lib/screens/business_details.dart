import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'appointment_placeholder.dart';

class BusinessDetailsScreen extends StatelessWidget {
  final String businessId;
  final String name;

  const BusinessDetailsScreen({
    super.key,
    required this.businessId,
    required this.name,
  });

  Future<_BusinessLoadResult> _loadBusiness() async {
    // 1) Try direct doc id
    final direct = await FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .get();

    if (direct.exists && direct.data() != null) {
      return _BusinessLoadResult(
        resolvedId: businessId,
        data: direct.data()!,
      );
    }

    // 2) Fallback: try common id fields
    final col = FirebaseFirestore.instance.collection('businesses');

    // Try string matches
    for (final field in ['id', 'businessId', 'uid']) {
      final q = await col.where(field, isEqualTo: businessId).limit(1).get();
      if (q.docs.isNotEmpty) {
        return _BusinessLoadResult(
          resolvedId: q.docs.first.id,
          data: q.docs.first.data(),
        );
      }
    }

    // Try int match (if businessId looks like a number)
    final intId = int.tryParse(businessId);
    if (intId != null) {
      for (final field in ['id', 'businessId']) {
        final q = await col.where(field, isEqualTo: intId).limit(1).get();
        if (q.docs.isNotEmpty) {
          return _BusinessLoadResult(
            resolvedId: q.docs.first.id,
            data: q.docs.first.data(),
          );
        }
      }
    }

    return _BusinessLoadResult.notFound(triedId: businessId);
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('BusinessDetailsScreen -> loading businesses/$businessId (fallback enabled)');
    return Scaffold(
      backgroundColor: const Color(0xFFFDF7F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4C2C2),
        elevation: 0,
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: FutureBuilder<_BusinessLoadResult>(
        future: _loadBusiness(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Hata (id: $businessId): ${snapshot.error}'),
            );
          }

          final res = snapshot.data;
          if (res == null) {
            return Center(child: Text('İşletme verisi alınamadı (id: $businessId)'));
          }

          if (!res.found || res.data == null) {
            return Center(child: Text('İşletme bulunamadı (id: $businessId)'));
          }

          final data = res.data!;
          final resolvedId = res.resolvedId ?? businessId;

          final String about = (data['about'] ?? '').toString();
          final String phone = (data['phone'] ?? '').toString();
          final String address = (data['address'] ?? '').toString();
          final String category = (data['category'] ?? '').toString();
          final String? coverPhoto = data['coverPhoto'] as String?;
          final List<dynamic> photosDyn = (data['photos'] ?? []) as List<dynamic>;
          final List<String> photos = photosDyn.map((e) => e.toString()).toList();

          final String? heroUrl =
              coverPhoto ?? (photos.isNotEmpty ? photos.first : null);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ================= COVER =================
                if (heroUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      heroUrl,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    height: 210,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'Fotoğraf eklenmemiş',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // ================= HEADER INFO =================
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'id: $resolvedId',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 8),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (category.isNotEmpty) _chip(Icons.category, category),
                    if (phone.isNotEmpty) _chip(Icons.phone, phone),
                    if (address.isNotEmpty) _chip(Icons.location_on, address),
                  ],
                ),

                const SizedBox(height: 24),

                // ================= GALLERY =================
                if (photos.isNotEmpty) ...[
                  const Text(
                    'Galeri',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 110,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: photos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final url = photos[index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            url,
                            width: 140,
                            height: 110,
                            fit: BoxFit.cover,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // ================= ABOUT =================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'İşletme Hakkında',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        about.isNotEmpty
                            ? about
                            : 'Bu işletme henüz açıklama eklemedi.',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ================= CTA =================
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF4C2C2),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AppointmentPlaceholderScreen(
                            businessId: businessId,
                            businessName: name,
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      'Randevu Al',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessLoadResult {
  final bool found;
  final String triedId;
  final String? resolvedId;
  final Map<String, dynamic>? data;

  _BusinessLoadResult({
    required this.resolvedId,
    required Map<String, dynamic> data,
  })  : found = true,
        triedId = resolvedId!,
        data = data;

  _BusinessLoadResult.notFound({required this.triedId})
      : found = false,
        resolvedId = null,
        data = null;
}
