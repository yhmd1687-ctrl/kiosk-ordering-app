import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'student_kiosk_menu.dart';
import 'student_orders.dart';
import 'logout_button.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  String? _schoolName;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStudentSchool();
  }

  Future<void> _loadStudentSchool() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _schoolName = null;
      });
      return;
    }

    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final school = (doc.data()?['schoolName'] as String?)?.trim();

    setState(() {
      _schoolName = school;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final school = _schoolName;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('كيوسكات المدرسة'),
          actions: [
            LogoutButton(),
            IconButton(
              icon: const Icon(Icons.receipt_long),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StudentOrdersPage()),
                  
                );
              },
            )
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : (school == null || school.isEmpty)
                ? const Center(child: Text('لم يتم العثور على اسم المدرسة للطالب'))
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('kiosks')
                        .where('schoolName', isEqualTo: school)
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(child: Text('خطأ: ${snap.error}'));
                      }
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return Center(
                          child: Text('لا يوجد كيوسكات لمدرسة: $school'),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final kioskId = docs[i].id; // هذا UID صاحب الكيوسك
                          final data = docs[i].data();
                          final canteenName = (data['canteenName'] as String?)?.trim() ?? 'كيوسك';

                          return SizedBox(
                            height: 85,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentKioskMenuPage(
                                      kioskUid: kioskId,
                                      kioskName: canteenName,
                                      schoolName: school,
                                    ),
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  const Icon(Icons.store, size: 30),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      canteenName,
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_left),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }
}





 




