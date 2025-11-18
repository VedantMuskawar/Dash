import 'package:flutter/material.dart';

class MobileActivityView extends StatelessWidget {
  const MobileActivityView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          'Activity feed coming soon',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
