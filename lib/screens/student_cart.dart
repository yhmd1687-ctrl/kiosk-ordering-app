import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'student_orders.dart';
import 'student_kiosk_menu.dart';


class StudentCartPage extends StatefulWidget {
  final String kioskUid;
  final String kioskName;
  final String schoolName;
  final List<CartItem> initialItems;

  const StudentCartPage({
    super.key,
    required this.kioskUid,
    required this.kioskName,
    required this.schoolName,
    required this.initialItems,
  });

  @override
  State<StudentCartPage> createState() => _StudentCartPageState();
}

class _StudentCartPageState extends State<StudentCartPage> {
  late List<CartItem> items;

  String pickupType = 'now';
  TimeOfDay? selectedTime;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    items = List<CartItem>.from(widget.initialItems);
  }

  double get total => items.fold(0.0, (s, e) => s + e.price * e.qty);

  Future<void> _chooseTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (t != null) setState(() => selectedTime = t);
  }

  Future<void> _placeOrder() async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('السلة فارغة')));
      return;
    }
    if (pickupType == 'time' && selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر وقت الاستلام')));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => sending = true);

    try {
      // اقرأ بيانات الطالب
      final studentDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final studentName = (studentDoc.data()?['displayName'] as String?)?.trim() ?? 'طالب';
      final studentSchool = (studentDoc.data()?['schoolName'] as String?)?.trim() ?? widget.schoolName;

      Timestamp? pickupTimeTs;
      if (pickupType == 'time' && selectedTime != null) {
        final now = DateTime.now();
        final dt = DateTime(now.year, now.month, now.day, selectedTime!.hour, selectedTime!.minute);
        pickupTimeTs = Timestamp.fromDate(dt);
      }

      final orderRef = FirebaseFirestore.instance
          .collection('kiosks')
          .doc(widget.kioskUid)
          .collection('orders')
          .doc();

      final orderData = {
        'orderId': orderRef.id,
        'kioskUid': widget.kioskUid,
        'kioskName': widget.kioskName,
        'schoolName': studentSchool,
        'studentUid': user.uid,
        'studentName': studentName,
        'status': 'pending', 
        'pickupType': pickupType,
        'pickupTime': pickupTimeTs,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'createdAt': FieldValue.serverTimestamp(),
      };

      
      final studentOrderRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('orders')
          .doc(orderRef.id);

      final batch = FirebaseFirestore.instance.batch();
batch.set(orderRef, orderData);
batch.set(studentOrderRef, orderData);
await batch.commit();

print('✅ Order saved to kiosks/${widget.kioskUid}/orders/${orderRef.id}');
print('✅ Order saved to users/${user.uid}/orders/${orderRef.id}');


      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الطلب ✅')));
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const StudentOrdersPage()));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الطلب: $e')));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('السلة')),
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('السلة فارغة'))
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final it = items[i];
                          return Card(
                            child: ListTile(
                              title: Text(it.name),
                              subtitle: Text('₪ ${it.price.toStringAsFixed(2)}  ×  ${it.qty}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () {
                                      setState(() {
                                        if (it.qty <= 1) {
                                          items.removeAt(i);
                                        } else {
                                          items[i] = it.copyWith(qty: it.qty - 1);
                                        }
                                      });
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () {
                                      setState(() => items[i] = it.copyWith(qty: it.qty + 1));
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => setState(() => items.removeAt(i)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),

              // وقت الاستلام
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'now',
                        groupValue: pickupType,
                        onChanged: (v) => setState(() => pickupType = v!),
                        title: const Text('استلام الآن'),
                      ),
                      RadioListTile<String>(
                        value: 'time',
                        groupValue: pickupType,
                        onChanged: (v) => setState(() => pickupType = v!),
                        title: const Text('استلام بوقت محدد'),
                      ),
                      if (pickupType == 'time')
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                selectedTime == null
                                    ? 'لم يتم اختيار وقت'
                                    : 'الوقت: ${selectedTime!.format(context)}',
                              ),
                            ),
                            TextButton(
                              onPressed: _chooseTime,
                              child: const Text('اختيار الوقت'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'المجموع: ₪ ${total.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  FilledButton(
                    onPressed: sending ? null : _placeOrder,
                    child: sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('تجهيز الطلبية'),
                  )
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
