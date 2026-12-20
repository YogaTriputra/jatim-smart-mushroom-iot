import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class BudidayaScreen extends StatelessWidget {
  const BudidayaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budidaya'),
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: const Center(
        child: Text('Halaman Budidaya'),
      ),
    );
  }
}