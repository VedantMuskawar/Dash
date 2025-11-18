import 'package:dash_mobile/config/app_router.dart';
import 'package:dash_mobile/config/app_theme.dart';
import 'package:flutter/material.dart';

class DashMobileApp extends StatelessWidget {
  const DashMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = buildRouter();
    return MaterialApp.router(
      title: 'Dash Mobile',
      theme: buildDashTheme(),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
