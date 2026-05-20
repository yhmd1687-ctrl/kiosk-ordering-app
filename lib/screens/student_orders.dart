import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StudentOrdersPage extends StatelessWidget {
  const StudentOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('الرجاء تسجيل الدخول')));
    }

    final q = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('orders');

    return Directionality(

      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلباتي')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: q.snapshots(),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) return const Center(child: Text('لا توجد طلبات بعد'));

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final d = docs[i].data();
                final status = (d['status'] as String?) ?? 'pending';
                final kioskName = (d['kioskName'] as String?) ?? 'كيوسك';
                final total = (d['total'] as num?)?.toDouble() ?? 0.0;

                String statusText = 'قيد التحضير';
                if (status == 'ready') statusText = '✅ جاهزة';
                if (status == 'cancelled') statusText = '❌ أُلغيت';

                return Card(
                  child: ListTile(
                    title: Text('$kioskName • ₪ ${total.toStringAsFixed(2)}'),
                    subtitle: Text('الحالة: $statusText'),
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