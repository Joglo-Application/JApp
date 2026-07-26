import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class AppDrawerItem extends StatelessWidget {
  const AppDrawerItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final iconColor = active ? AppColors.primary : AppColors.onSurfaceVariant;
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: active ? AppColors.outlineVariant : Colors.transparent,
        borderRadius: AppRadius.sm,
      ),
      child: InkWell(
        borderRadius: AppRadius.sm,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3,
            vertical: AppSpacing.x4,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Center(
                  child: Icon(icon, size: active ? 18 : 24, color: iconColor),
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Text(
                label,
                style: AppTypography.textTheme.titleMedium?.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
