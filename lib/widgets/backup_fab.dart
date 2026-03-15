import 'package:flutter/material.dart';

class BackupFab extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onPressed;

  const BackupFab({
    super.key,
    required this.selectedCount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selectedCount > 0 ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: FloatingActionButton.extended(
        onPressed: selectedCount > 0 ? onPressed : null,
        icon: const Icon(Icons.cloud_upload),
        label: Text('Back Up ($selectedCount)'),
      ),
    );
  }
}
