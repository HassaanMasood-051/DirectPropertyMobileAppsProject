import 'package:flutter/material.dart';
import '../theme.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showText;
  const BrandLogo({super.key, this.size = 96, this.showText = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: const Alignment(0, 0.35),
          children: [
            Icon(Icons.home_rounded, size: size, color: AppColors.red),
            Icon(Icons.grid_view_rounded,
                size: size * 0.3, color: Colors.white),
          ],
        ),
        if (showText) ...[
          const SizedBox(height: 8),
          Text.rich(
            const TextSpan(
              children: [
                TextSpan(
                    text: 'Direct',
                    style: TextStyle(color: AppColors.textPrimary)),
                TextSpan(
                    text: 'Property', style: TextStyle(color: AppColors.red)),
              ],
            ),
            style:
                TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}
