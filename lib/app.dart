import 'package:flutter/material.dart';
import 'package:pawpal/core/router/app_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';

class PawPalApp extends StatelessWidget {
  const PawPalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'PawPal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: AppRouter.router,
    );
  }
}
