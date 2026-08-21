import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart' as app;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Esperar 4 segundos (el doble de lo normal que es 2 segundos)
    Timer(const Duration(seconds: 4), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const app.MainScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.white,
        child: Image.asset(
          'assets/images/sp.png',
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.fill, // ✅ Ajusta la imagen para ocupar toda la pantalla
        ),
      ),
    );
  }
}