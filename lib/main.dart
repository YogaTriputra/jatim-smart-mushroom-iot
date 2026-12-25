import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'core/app_theme.dart';
import 'providers/iot_provider.dart';
import 'screens/login_screen.dart';
import 'providers/budidaya_provider.dart';
import 'providers/miko_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const JatimApp());
}

class JatimApp extends StatelessWidget {
  const JatimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => IotProvider()),
        ChangeNotifierProvider(
          create: (_) => BudidayaProvider()
            ..loadAll()
            ..startAutoSync(),
        ),
        ChangeNotifierProvider(create: (_) => MikoProvider()..loadVoicePrefs()),
      ],
      child: MaterialApp(
        title: 'JaTim — Smart Mushroom IoT',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );
  }
}
