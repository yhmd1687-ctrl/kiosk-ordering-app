import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  
   await Firebase.initializeApp(); 

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'التسجيل',
      theme: ThemeData(
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
   
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: RegisterScreen(),
      ),
      routes: {
        RegisterScreen.routeName: (_) => const Directionality(
              textDirection: TextDirection.rtl,
              child: RegisterScreen(),
            ),
        LoginScreen.routeName: (_) => const Directionality(
              textDirection: TextDirection.rtl,
              child: LoginScreen(),
            ),
      },
    );
  }
}
