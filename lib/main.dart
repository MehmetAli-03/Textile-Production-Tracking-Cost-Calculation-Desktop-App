import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/sidebar_layout.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: KLKProductionApp()));
}

class KLKProductionApp extends StatelessWidget {
  const KLKProductionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KLK Fason Takip',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SidebarLayout(),
    );
  }
}