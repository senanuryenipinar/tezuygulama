import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'business_profile_edit_screen.dart';
import 'business_appointments_screen.dart';
import 'showcase_screen.dart';

class BusinessPanelScreen extends StatefulWidget {
  const BusinessPanelScreen({super.key});

  @override
  State<BusinessPanelScreen> createState() => _BusinessPanelScreenState();
}

class _BusinessPanelScreenState extends State<BusinessPanelScreen> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  String? _lastShownNotifId;
  bool _popupShowing = false;

  int _createdAtMillis(Map<String, dynamic> data) {
    final v = data['createdAt'];
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is int) return v;
    if (v is String) {
      final parsed = int.tryParse(v);
      if (parsed != null) return parsed;
    }
    return 0;
  }

  Query<Map<String, dynamic>> _notifBaseQuery(String businessId) {
    // Only one where => no composite index required.
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('toBusinessId', isEqualTo: businessId)
        .limit(50);
  }

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _showLatestUnreadOnOpen(user.uid);
        _listenNewNotifications(user.uid);
      });
    }
  }

  Future<void> _showLatestUnreadOnOpen(String businessId) async {
    try {
      final snap = await _notifBaseQuery(businessId).get();
      if (!mounted || snap.docs.isEmpty) return;

      // Latest unread (client-side)
      final unread = snap.docs
          .where((d) => (d.data()['read'] ?? false) == false)
          .toList();
      if (unread.isEmpty) return;

      unread.sort((a, b) {
        final am = _createdAtMillis(a.data());
        final bm = _createdAtMillis(b.data());
        return bm.compareTo(am);
      });

      final doc = unread.first;

      if (_lastShownNotifId == doc.id) return;

      _lastShownNotifId = doc.id;
      _showPopupForDoc(doc);
    } catch (e) {
      debugPrint('🔥 notifications open-check error: $e');
    }
  }

  void _showPopupForDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    if (!mounted || _popupShowing) return;
    _popupShowing = true;

    final data = doc.data();
    final title = (data['title'] ?? 'Bildirim') as String;
    final body = (data['body'] ?? '') as String;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () async {
              await doc.reference.update({'read': true});
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Kapat'),
          ),
        ],
      ),
    ).then((_) {
      _popupShowing = false;
    });
  }

  void _listenNewNotifications(String businessId) {
    _notifSub = _notifBaseQuery(businessId).snapshots().listen((snap) {
      if (!mounted) return;
      if (snap.docs.isEmpty) return;

      final unread = snap.docs
          .where((d) => (d.data()['read'] ?? false) == false)
          .toList();
      if (unread.isEmpty) return;

      unread.sort((a, b) {
        final am = _createdAtMillis(a.data());
        final bm = _createdAtMillis(b.data());
        return bm.compareTo(am);
      });

      final doc = unread.first;
      if (_lastShownNotifId == doc.id) return; // prevent duplicate popups
      _lastShownNotifId = doc.id;

      _showPopupForDoc(doc);
    });
  }

  Stream<int> _unreadCountStream(String businessId) {
    return _notifBaseQuery(businessId).snapshots().map((s) {
      return s.docs.where((d) => (d.data()['read'] ?? false) == false).length;
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Giriş yapılmamış")),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Panelden cikmak icin "Cikis Yap" butonunu kullanin.'),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: 56,
          leading: IconButton(
            tooltip: 'Ana Sayfa',
            icon: const Icon(Icons.home_rounded),
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
            },
          ),
          title: const Text("İşletme Paneli"),
          backgroundColor: const Color(0xFFFBE4E6),
          elevation: 0,
          actions: [
            StreamBuilder<int>(
              stream: _unreadCountStream(user.uid),
              builder: (context, snap) {
                final count = snap.data ?? 0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_none),
                      onPressed: () {
                        // Optional: open a notifications screen later
                      },
                    ),
                    if (count > 0)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            IconButton(
              tooltip: 'Çıkış Yap',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // ================= İŞLETME ADI =================
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('businesses')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.data() == null) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      "İşletme bilgisi bulunamadı",
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final businessName = data['name'] ?? 'İşletme';

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    businessName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),

            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBE4E6),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BusinessProfileEditScreen(),
                    ),
                  );
                },
                child: const Text('Profili Düzenle'),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BusinessAppointmentsScreen(),
                  ),
                );
              },
              child: const Text('Gelen Randevular'),
            ),
          ],
        ),
      ),
    );
  }
}
