import 'dart:io';

import 'package:flutter/material.dart';

/// Savings goal photo, or an icon when there is none or the file is missing.
class GoalAvatar extends StatelessWidget {
  const GoalAvatar({super.key, required this.imagePath, this.radius = 20});

  final String? imagePath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Icon(
      Icons.savings_outlined,
      size: radius,
      color: scheme.onPrimaryContainer,
    );
    return ClipOval(
      child: Container(
        width: radius * 2,
        height: radius * 2,
        color: scheme.primaryContainer,
        child: imagePath == null
            ? fallback
            : Image.file(
                File(imagePath!),
                fit: BoxFit.cover,
                cacheWidth: 256,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
