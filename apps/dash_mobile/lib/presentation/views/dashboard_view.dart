import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

class MobileDashboardView extends StatelessWidget {
  const MobileDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Welcome back, Dash User',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 24),
              DashCard(
                child: Text('Shared dashboard metrics appear here.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
