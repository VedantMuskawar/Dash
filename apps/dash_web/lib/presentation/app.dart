import 'package:dash_web/config/app_router.dart';
import 'package:dash_web/config/app_theme.dart';
import 'package:flutter/material.dart';

class DashWebApp extends StatelessWidget {
  const DashWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Dash Web',
      theme: buildDashTheme(),
      routerConfig: buildRouter(),
      debugShowCheckedModeBanner: false,
    );
  }
}
