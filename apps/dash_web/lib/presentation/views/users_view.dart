import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

class WebUsersView extends StatelessWidget {
  const WebUsersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const DashAppBar(title: Text('Users')),
      body: ListView.separated(
        padding: const EdgeInsets.all(32),
        itemBuilder: (_, index) => const DashCard(child: Text('User row placeholder')),
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemCount: 6,
      ),
    );
  }
}
