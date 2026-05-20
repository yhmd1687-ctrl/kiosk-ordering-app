

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'student_cart.dart';
import 'logout_button.dart';

class StudentKioskMenuPage extends StatefulWidget {
  final String kioskUid;
  final String kioskName;
  final String schoolName;

  const StudentKioskMenuPage({
    super.key,
    required this.kioskUid,
    required this.kioskName,
    required this.schoolName,
  });

  @override
  State<StudentKioskMenuPage> createState() => _StudentKioskMenuPageState();
}

class _StudentKioskMenuPageState extends State<StudentKioskMenuPage>
    with TickerProviderStateMixin {
  late final TabController _tab;
  final Map<String, CartItem> _cart = {}; // productId -> CartItem

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _addToCart({
    required String productId,
    required String name,
    required double price,
  }) {
    setState(() {
      final existing = _cart[productId];
      if (existing == null) {
        _cart[productId] = CartItem(productId: productId, name: name, price: price, qty: 1);
      } else {
        _cart[productId] = existing.copyWith(qty: existing.qty + 1);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تمت إضافة $name للسلة')),
    );
  }

  int get cartCount => _cart.values.fold(0, (sum, e) => sum + e.qty);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.kioskName),
          bottom: TabBar(
            controller: _tab,
            tabs: const [
              Tab(text: 'وجبات', icon: Icon(Icons.fastfood)),
              Tab(text: 'مشروبات', icon: Icon(Icons.local_drink)),
              Tab(text: 'حلويات', icon: Icon(Icons.cake)),
              Tab(text: 'موالح',icon: Icon(Icons.swipe_right_alt_sharp)),
            ],
          ),
          actions: [
            LogoutButton(),
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudentCartPage(
                          kioskUid: widget.kioskUid,
                          kioskName: widget.kioskName,
                          schoolName: widget.schoolName,
                          initialItems: _cart.values.toList(),
                        ),
                      ),
                    );
                  },
                ),
                if (cartCount > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: CircleAvatar(
                      radius: 10,
                      child: Text('$cartCount', style: const TextStyle(fontSize: 12)),
                    ),
                  )
              ],
            )
          ],
        ),
        body: TabBarView(
          controller: _tab,
          children: [
            _MenuList(
              kioskUid: widget.kioskUid,
              category: 'main',
              onAdd: _addToCart,
            ),
            _MenuList(
              kioskUid: widget.kioskUid,
              category: 'drink',
              onAdd: _addToCart,
            ),
            _MenuList(
              kioskUid: widget.kioskUid,
              category: 'dessert',
              onAdd: _addToCart,
            ),
            _MenuList(
              kioskUid: widget.kioskUid,
            category: 'salts', onAdd: _addToCart,)
          ],
        ),
      ),
    );
  }
}

class _MenuList extends StatelessWidget {
  final String kioskUid;
  final String category;
  final void Function({required String productId, required String name, required double price}) onAdd;

  const _MenuList({
    required this.kioskUid,
    required this.category,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final q = FirebaseFirestore.instance
        .collection('kiosks')
        .doc(kioskUid)
        .collection('menu')
        .where('category', isEqualTo: category);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: q.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const Center(child: Text('القائمة فارغة'));

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final d = docs[i].data();
            final id = docs[i].id;
            final name = (d['name'] as String?) ?? '';
            final price = (d['price'] as num?)?.toDouble() ?? 0.0;

            return Card(
              child: ListTile(
                title: Text(name),
                subtitle: Text('السعر: ₪ ${price.toStringAsFixed(2)}'),
                trailing: FilledButton(
                  onPressed: () => onAdd(productId: id, name: name, price: price),
                  child: const Text('إضافة للسلة'),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class CartItem {
  final String productId;
  final String name;
  final double price;
  final int qty;

  CartItem({required this.productId, required this.name, required this.price, required this.qty});

  CartItem copyWith({int? qty}) => CartItem(
        productId: productId,
        name: name,
        price: price,
        qty: qty ?? this.qty,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'price': price,
        'qty': qty,
      };
}
