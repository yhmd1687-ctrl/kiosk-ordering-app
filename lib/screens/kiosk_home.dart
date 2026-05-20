import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'logout_button.dart';

class KioskHome extends StatefulWidget {
  const KioskHome({super.key});

  @override
  State<KioskHome> createState() => _KioskHomeState();
}

class _KioskHomeState extends State<KioskHome> with TickerProviderStateMixin {
  int _pageIndex = 0; // 0=طلبات, 1=منيو
  late final TabController _menuTab;

  @override
  void initState() {
    super.initState();
    _menuTab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _menuTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_pageIndex == 0 ? 'الطلبات الحالية' : 'قائمة الطعام'),
           actions: const [
    LogoutButton(),
  ],
          centerTitle: true,
          bottom: _pageIndex == 1
              ? TabBar(
                  controller: _menuTab,
                  tabs: const [
                    Tab(text: 'الوجبات الرئيسية', icon: Icon(Icons.fastfood)),
                    Tab(text: 'المشروبات', icon: Icon(Icons.local_drink)),
                    Tab(text: 'الحلويات', icon: Icon(Icons.cake)),
                     Tab(text: 'الموالح', icon: Icon(Icons.satellite)),
                  ],
                )
              : null,
        ),

        body: IndexedStack(
          index: _pageIndex,
          children: [
            _OrdersPage(kioskUid: uid),

            TabBarView(
              controller: _menuTab,
              children: [
                _MenuCategoryList(uid: uid, category: 'main'),
                _MenuCategoryList(uid: uid, category: 'drink'),
                _MenuCategoryList(uid: uid, category: 'dessert'),
                _MenuCategoryList(uid: uid, category: 'salts'),
              ],
            ),
          ],
        ),

        floatingActionButton: _pageIndex == 1
            ? FloatingActionButton.extended(
                onPressed: () async {
                  await showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const _AddProductSheet(),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
              )
            : null,

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _pageIndex,
          onTap: (i) => setState(() => _pageIndex = i),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt),
              label: 'الطلبات الحالية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu),
              label: 'قائمة الطعام',
            ),
          ],
        ),
      ),
    );
  }
}


class _OrdersPage extends StatelessWidget {
  final String? kioskUid;
  const _OrdersPage({required this.kioskUid});

  Future<void> _markReady({
    required String kioskUid,
    required String orderId,
    required String studentUid,
  }) async {
    final kioskOrderRef = FirebaseFirestore.instance
        .collection('kiosks')
        .doc(kioskUid)
        .collection('orders')
        .doc(orderId);

    final studentOrderRef = FirebaseFirestore.instance
        .collection('users')
        .doc(studentUid)
        .collection('orders')
        .doc(orderId);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      tx.update(kioskOrderRef, {'status': 'ready'});
      tx.update(studentOrderRef, {'status': 'ready'});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kioskUid == null) {
      return const Center(child: Text('الرجاء تسجيل الدخول'));
    }

    final q = FirebaseFirestore.instance
        .collection('kiosks')
        .doc(kioskUid)
        .collection('orders')
        .orderBy('createdAt', descending: true);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: q.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'خطأ في قراءة الطلبات:\n${snap.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'لا توجد طلبات حالياً\n(ستظهر هنا عندما يبدأ الطلاب بالطلب)',
              textAlign: TextAlign.center,
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data();

            final orderId = doc.id;
            final studentName = (data['studentName'] as String?) ?? 'طالب';
            final studentUid = (data['studentUid'] as String?) ?? '';
            final status = (data['status'] as String?) ?? 'pending';
 

            final total = (data['total'] as num?)?.toDouble() ?? 0.0;
            final items = (data['items'] as List<dynamic>? ?? []);

            final pickupType = (data['pickupType'] as String?) ?? 'now';
            final pickupTime = data['pickupTime'];

            String pickupText = 'استلام: الآن';
            if (pickupType == 'time' && pickupTime is Timestamp) {
              final dt = pickupTime.toDate();
              pickupText =
                  'استلام: ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
            } else if (pickupType == 'time') {
              pickupText = 'استلام: وقت محدد';
            }

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(studentName,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                       Text(
                          status == 'ready' ? 'جاهزة ✅' : 'قيد التحضير',
                         style: TextStyle(
                    color: status == 'ready'
                     ? Colors.green
                          : Colors.orange,
                         fontWeight: FontWeight.bold),
                                   ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(pickupText),
                    const Divider(height: 18),

                    ...items.map((e) {
                      final name = (e['name'] as String?) ?? '';
                      final qty = (e['qty'] as num?)?.toInt() ?? 1;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('$name × $qty'),
                      );
                    }).toList(),

                    const SizedBox(height: 8),
                    Text('المجموع: ₪ ${total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),

                    const SizedBox(height: 10),
                   if (status != 'ready' && studentUid.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () async {
                            await _markReady(
                              kioskUid: kioskUid!,
                              orderId: orderId,
                              studentUid: studentUid,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('تم وضع الطلبية جاهزة ✅')),
                            );
                          },
                          child: const Text('✅ الطلبية جاهزة'),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

//
// ================== قائمة المنيو حسب التصنيف ==================
//
class _MenuCategoryList extends StatelessWidget {
  final String? uid;
  final String category; // main | drink | dessert
  const _MenuCategoryList({required this.uid, required this.category});

  String get label {
    switch (category) {
      case 'main':
        return 'الوجبات الرئيسية';
      case 'drink':
        return 'المشروبات';
      case 'dessert':
        return 'الحلويات';
      case 'salts':
         return 'موالح';

      default:
        return category;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (uid == null) return const Center(child: Text('الرجاء تسجيل الدخول'));

    final query = FirebaseFirestore.instance
        .collection('kiosks')
        .doc(uid)
        .collection('menu')
        .where('category', isEqualTo: category);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('خطأ: ${snap.error}'));
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Text('قائمة $label فارغة'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final data = docs[i].data();
            final name = (data['name'] as String?) ?? '';
            final price = (data['price'] as num?)?.toDouble() ?? 0.0;

            return Card(
              child: ListTile(
                leading: const Icon(Icons.fastfood),
                title: Text(name),
                subtitle: Text('السعر: ₪ ${price.toStringAsFixed(2)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async => await docs[i].reference.delete(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

//
// ================== إضافة منتج (بدون رفع صورة حاليا) ==================
//
class _AddProductSheet extends StatefulWidget {
  const _AddProductSheet();

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  String _category = 'main';
  XFile? _picked;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final res = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (res != null) setState(() => _picked = res);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء تسجيل الدخول')));
      return;
    }

    setState(() => _saving = true);

    try {
      final docRef = FirebaseFirestore.instance
          .collection('kiosks')
          .doc(uid)
          .collection('menu')
          .doc();

      final price = double.tryParse(_priceCtrl.text.replaceAll(',', '.')) ?? 0.0;

      await docRef.set({
        'name': _nameCtrl.text.trim(),
        'price': price,
        'category': _category,
        'imageUrl': '', // بدون رفع الآن
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة المنتج ✅')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الحفظ: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Add Product', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            GestureDetector(
              onTap: _pickImage,
              child: Row(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _picked == null
                        ? const Icon(Icons.add_a_photo_outlined, size: 30)
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(File(_picked!.path), width: 76, height: 76, fit: BoxFit.cover),
                          ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('اختيار صورة (لن تُرفع الآن)')),
                ],
              ),
            ),

            const SizedBox(height: 12),

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم المنتج'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل اسم المنتج' : null,
            ),

            const SizedBox(height: 12),

            TextFormField(
              controller: _priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'السعر (₪)'),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'أدخل السعر';
                final p = double.tryParse(v.replaceAll(',', '.'));
                if (p == null) return 'صيغة سعر غير صحيحة';
                if (p < 0) return 'السعر يجب أن يكون موجب';
                return null;
              },
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'الصنف'),
              items: const [
                DropdownMenuItem(value: 'main', child: Text('وجبات رئيسية')),
                DropdownMenuItem(value: 'drink', child: Text('مشروبات')),
                DropdownMenuItem(value: 'dessert', child: Text('حلويات')),
                DropdownMenuItem(value: 'salts',child: Text('موالح')),
              ],
              onChanged: (v) => setState(() => _category = v ?? 'main'),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 3))
                    : const Icon(Icons.save),
                label: const Text('حفظ'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
