import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'providers/iot_provider.dart';
import 'screens/main_shell.dart';

void main() {
  runApp(const JatimApp());
}

class JatimApp extends StatelessWidget {
  const JatimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => IotProvider()),
      ],
      child: MaterialApp(
        title: 'JaTim — Smart Mushroom IoT',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainShell(),
      ),
    );
  }
}