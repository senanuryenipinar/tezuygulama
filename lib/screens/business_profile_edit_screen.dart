import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class BusinessProfileEditScreen extends StatefulWidget {
  const BusinessProfileEditScreen({super.key});

  @override
  State<BusinessProfileEditScreen> createState() =>
      _BusinessProfileEditScreenState();
}

class _BusinessProfileEditScreenState
    extends State<BusinessProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final aboutCtrl = TextEditingController();
  final categoryCtrl = TextEditingController();

  bool loading = true;
  bool uploadingPhoto = false;
  String? businessDocId;
  List<String> photos = [];
  String? coverPhoto;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    debugPrint('🔎 currentUser.email = ${user?.email}');
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }

    try {
      final col = FirebaseFirestore.instance.collection('işletmeler');
      final email = (user.email ?? '').trim();

      // 1) Direct exact-match query (fast path)
      QuerySnapshot<Map<String, dynamic>> q = await col
          .where('e-posta', isEqualTo: email)
          .limit(1)
          .get();

      DocumentSnapshot<Map<String, dynamic>>? picked;
      if (q.docs.isNotEmpty) {
        picked = q.docs.first;
      } else if (email.isNotEmpty) {
        final scan = await col.limit(25).get();
        for (final d in scan.docs) {
          final v = (d.data()['e-posta'] ?? '').toString().trim();
          if (v.toLowerCase() == email.toLowerCase()) {
            picked = d;
            break;
          }
        }
      }

      // 3) Demo fallback: if still not found, take the first business doc
      if (picked == null) {
        final any = await col.limit(1).get();
        if (any.docs.isNotEmpty) {
          picked = any.docs.first;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Demo: İlk işletme kaydı yüklendi.')),
            );
          }
        }
      }

      if (picked == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('İşletme kaydı bulunamadı (işletmeler koleksiyonu).')),
          );
        }
        return;
      }

      final doc = picked;
      businessDocId = doc.id;
      debugPrint('✅ businessDocId resolved = $businessDocId');
      final data = doc.data();

      nameCtrl.text = (data['isim'] ?? '').toString();
      phoneCtrl.text = (data['telefon'] ?? '').toString();
      addressCtrl.text = (data['adres'] ?? '').toString();
      aboutCtrl.text = (data['hakkında'] ?? '').toString();
      categoryCtrl.text = (data['kategori'] ?? '').toString();

      // Foto alanları yoksa bile sorun değil; biz oluşturacağız.
      photos = List<String>.from(data['fotoğraflar'] ?? []);
      coverPhoto = data['kapakFotoğrafı'] as String?;
    } on FirebaseException catch (e) {
      debugPrint('🔥 Firestore load error: ${e.code} ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firestore izin hatası: ${e.code}')),
        );
      }
    } catch (e) {
      debugPrint('🔥 Load error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veri yükleme hatası: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // ================= FOTO YÜKLE =================
  Future<void> _uploadPhoto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce giriş yapmalısın')),
      );
      return;
    }
    if (businessDocId == null) {
      await _loadData();
      if (businessDocId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İşletme belgesi bulunamadı.')),
        );
        return;
      }
    }

    try {
      setState(() => uploadingPhoto = true);

      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85, // çok büyük dosyaları biraz küçültür
      );

      if (file == null) {
        return;
      }

      // Web + mobil uyumlu: bytes ile yükleme
      final bytes = await file.readAsBytes();

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.name.isNotEmpty ? file.name : 'photo'}.jpg';

      final ref = FirebaseStorage.instance
          .ref()
          .child('business_photos')
          .child(user.uid)
          .child(fileName);

      await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final url = await ref.getDownloadURL();

      // Firestore'a yaz
      final payload = <String, dynamic>{
        'fotoğraflar': FieldValue.arrayUnion([url]),
      };

      // İlk fotoğraf otomatik kapak olsun
      if (coverPhoto == null || coverPhoto!.isEmpty) {
        payload['kapakFotoğrafı'] = url;
      }

      await FirebaseFirestore.instance
          .collection('işletmeler')
          .doc(businessDocId)
          .set(payload, SetOptions(merge: true));

      // UI'ı hızlı güncelle
      if (mounted) {
        setState(() {
          photos = [...photos, url];
          if (coverPhoto == null || coverPhoto!.isEmpty) {
            coverPhoto = url;
          }
        });
      }

      // İstersen komple yeniden çekmek için açabilirsin:
      // await _loadData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fotoğraf yüklendi')),
      );
    } catch (e) {
      debugPrint('🔥 Upload hata: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fotoğraf yükleme hatası: $e')),
      );
    } finally {
      if (mounted) setState(() => uploadingPhoto = false);
    }
  }


  // ================= KAYDET =================
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (businessDocId == null) {
      await _loadData();
      if (businessDocId == null) return;
    }

    await FirebaseFirestore.instance
        .collection('işletmeler')
        .doc(businessDocId)
        .set({
      'isim': nameCtrl.text.trim(),
      'telefon': phoneCtrl.text.trim(),
      'adres': addressCtrl.text.trim(),
      'hakkında': aboutCtrl.text.trim(),
      'kategori': categoryCtrl.text.trim(),
      'kapakFotoğrafı': coverPhoto,
    }, SetOptions(merge: true));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil güncellendi')),
    );

    Navigator.pop(context);
  }

  Future<void> _setCoverPhoto(String url) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (businessDocId == null) {
      await _loadData();
      if (businessDocId == null) return;
    }

    setState(() => coverPhoto = url);

    await FirebaseFirestore.instance
        .collection('işletmeler')
        .doc(businessDocId)
        .set({'kapakFotoğrafı': url}, SetOptions(merge: true));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kapak fotoğrafı güncellendi')),
    );
  }

  Future<void> _deletePhoto(String url) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (businessDocId == null) {
      await _loadData();
      if (businessDocId == null) return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fotoğrafı sil?'),
        content: const Text('Bu fotoğraf kalıcı olarak silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Storage'dan sil
      await FirebaseStorage.instance.refFromURL(url).delete();

      // Firestore'dan kaldır
      await FirebaseFirestore.instance
          .collection('işletmeler')
          .doc(businessDocId)
          .set({
        'fotoğraflar': FieldValue.arrayRemove([url]),
      }, SetOptions(merge: true));

      // Eğer kapak silindiyse yeni kapak belirle
      if (coverPhoto == url) {
        final remaining = photos.where((p) => p != url).toList();
        final newCover = remaining.isNotEmpty ? remaining.first : null;
        coverPhoto = newCover;

        await FirebaseFirestore.instance
            .collection('işletmeler')
            .doc(businessDocId)
            .set({'kapakFotoğrafı': newCover}, SetOptions(merge: true));
      }

      await _loadData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fotoğraf silindi')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Silme hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Düzenle'),
        backgroundColor: const Color(0xFFF4C2C2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _input('İşletme Adı', nameCtrl),
              _input('Telefon', phoneCtrl),
              _input('Adres', addressCtrl),
              _input('Kategori', categoryCtrl),
              _input('Hakkında', aboutCtrl, maxLines: 4),

              const SizedBox(height: 12),

              // 📸 FOTO GALERİ
              if (photos.isNotEmpty)
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final url = photos[index];
                      return GestureDetector(
                        onTap: () => _setCoverPhoto(url),
                        onLongPress: () => _deletePhoto(url),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                url,
                                width: 140,
                                height: 110,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  iconSize: 18,
                                  onPressed: () => _deletePhoto(url),
                                  icon: const Icon(Icons.close, color: Colors.white),
                                  tooltip: 'Sil',
                                ),
                              ),
                            ),
                            if (coverPhoto == url)
                              Positioned(
                                left: 6,
                                bottom: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'Kapak',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              else
                const Text(
                  'Henüz fotoğraf eklenmedi',
                  style: TextStyle(color: Colors.grey),
                ),

              const SizedBox(height: 16),

              const Text(
                'İpucu: Fotoğrafa dokun → Kapak yap | Uzun bas → Sil',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),

              ElevatedButton.icon(
                onPressed: uploadingPhoto ? null : _uploadPhoto,
                icon: uploadingPhoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo),
                label: Text(uploadingPhoto ? 'Yükleniyor...' : 'Fotoğraf Yükle'),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF4C2C2),
                  ),
                  onPressed: _save,
                  child: const Text(
                    'Kaydet',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(
    String label,
    TextEditingController ctrl, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        validator: (v) =>
            v == null || v.isEmpty ? 'Boş bırakılamaz' : null,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
