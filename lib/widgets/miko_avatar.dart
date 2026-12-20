import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class MikoAvatar extends StatelessWidget {
  final double size;
  final double radius;

  const MikoAvatar({super.key, this.size = 40, this.radius = 999});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AppColors.primary.withAlpha(110),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          'assets/images/miko_chan.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, _, _) => Container(
            width: size,
            height: size,
            color: AppColors.successBg,
            alignment: Alignment.center,
            child: Icon(
              Icons.smart_toy_rounded,
              color: AppColors.primary,
              size: size * 0.5,
            ),
          ),
        ),
      ),
    );
  }
}
