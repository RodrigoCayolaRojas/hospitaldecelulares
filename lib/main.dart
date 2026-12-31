import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/recepcion_screen.dart';

void main() {
  runApp(const ProviderScope(child: HospitalDeCelularesApp()));
}

class HospitalDeCelularesApp extends StatelessWidget {
  const HospitalDeCelularesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hospital de Celulares',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const RecepcionScreen(),
    );
  }
}
