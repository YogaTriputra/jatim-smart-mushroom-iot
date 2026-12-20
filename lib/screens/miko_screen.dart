import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class MikoScreen extends StatelessWidget {
  const MikoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Miko'),
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: const Center(
        child: Text('Halaman Miko'),
      ),
    );
  }
}