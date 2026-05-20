import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kiosk_app/screens/student_home.dart';
import 'package:kiosk_app/screens/login_screen.dart';
import 'package:kiosk_app/screens/kiosk_home.dart';
class RegisterScreen extends StatefulWidget {
  static const routeName = '/register';

  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _canteenNameCtrl = TextEditingController();

  String? _role; // 'طالب' أو 'صاحب المقصف'
  String? _grade; // للطالب

  bool _loading = false;
  bool _obscure = true;

  final List<String> _grades = List.generate(12, (i) => 'الصف ${i + 1}');

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _schoolCtrl.dispose();
    _canteenNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_role == null) {
      _showSnack('اختر نوع المستخدم (طالب / صاحب المقصف)');
      return;
    }
    if (_role == 'طالب' && _grade == null) {
      _showSnack('اختر الصف');
      return;
    }
    if (_role == 'صاحب المقصف' && _canteenNameCtrl.text.trim().isEmpty) {
      _showSnack('أدخل اسم المقصف');
      return;
    }

    setState(() => _loading = true);
    try {
      
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      // حفظ الملف الشخصي في Firestore
      final uid = cred.user!.uid;
      final doc = {
        'uid': uid,
        'email': _emailCtrl.text.trim(),
        'displayName': _nameCtrl.text.trim(),
        'schoolName': _schoolCtrl.text.trim(),
        'role': _role,
        'grade': _role == 'طالب' ? _grade : null,
        'canteenName':
            _role == 'صاحب المقصف' ? _canteenNameCtrl.text.trim() : null,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('users').doc(uid).set(doc);
      if (_role == 'صاحب المقصف') {
  await FirebaseFirestore.instance.collection('kiosks').doc(uid).set({
    'ownerUid': uid,
    'canteenName': _canteenNameCtrl.text.trim(),
    'schoolName': _schoolCtrl.text.trim(),
    'createdAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

      print('✅ تم إنشاء الحساب: ${cred.user?.email}');


      _showSnack('تم إنشاء الحساب بنجاح ✨');
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => _role == 'طالب' ? StudentHome() : KioskHome()),
        );
    } on FirebaseAuthException catch (e) {
      String msg = 'حدث خطأ في إنشاء الحساب';
      if (e.code == 'email-already-in-use') {
        msg = 'البريد الإلكتروني مستخدم من قبل';
      } else if (e.code == 'weak-password') {
        msg = 'كلمة السر ضعيفة، اختر كلمة أقوى';
      } else if (e.code == 'invalid-email') {
        msg = 'بريد إلكتروني غير صالح';
      }
      _showSnack(msg);
    } catch (e) {
      _showSnack('خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushNamed(LoginScreen.routeName);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء حساب'),
        
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Card(
            margin: const EdgeInsets.all(16),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          hintText: 'example@mail.com',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'أدخل البريد الإلكتروني';
                          }
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) {
                            return 'صيغة بريد غير صحيحة';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'كلمة السر',
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                                _obscure ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'أدخل كلمة السر';
                          }
                          if (v.length < 6) {
                            return 'الحد الأدنى 6 أحرف';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم الشخص',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'أدخل الاسم' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _schoolCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المدرسة',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'أدخل اسم المدرسة'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _role,
                        items: const [
                          DropdownMenuItem(value: 'طالب', child: Text('طالب')),
                          DropdownMenuItem(
                              value: 'صاحب المقصف', child: Text('صاحب المقصف')),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _role = val;
                            _grade = null;
                            _canteenNameCtrl.clear();
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'نوع المستخدم',
                        ),
                        validator: (v) =>
                            v == null ? 'اختر نوع المستخدم' : null,
                      ),
                      const SizedBox(height: 12),
                      if (_role == 'طالب')
                        DropdownButtonFormField<String>(
                          value: _grade,
                          items: _grades
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (val) => setState(() => _grade = val),
                          decoration: const InputDecoration(
                            labelText: 'الصف الدراسي',
                          ),
                          validator: (v) =>
                              v == null ? 'اختر الصف' : null,
                        ),
                      if (_role == 'صاحب المقصف') ...[
                        TextFormField(
                          controller: _canteenNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المقصف',
                          ),
                          validator: (v) => (_role == 'صاحب المقصف' &&
                                  (v == null || v.trim().isEmpty))
                              ? 'أدخل اسم المقصف'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _register,
                          child: _loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('إنشاء الحساب'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _goToLogin,
                          child: const Text('لدي حساب بالفعل؟ تسجيل الدخول'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
