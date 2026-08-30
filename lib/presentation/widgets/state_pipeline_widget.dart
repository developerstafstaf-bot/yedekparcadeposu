import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class StatePipelineWidget extends StatelessWidget {
  final String currentStatus;

  const StatePipelineWidget({
    super.key,
    required this.currentStatus,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      {'key': 'ACTIVE', 'title': 'Teklif', 'icon': Icons.gavel},
      {'key': 'WINNER_SELECTED', 'title': 'Kazanan', 'icon': Icons.emoji_events},
      {'key': 'PAYMENT_PENDING', 'title': 'Ödeme', 'icon': Icons.receipt_long},
      {'key': 'SHIPPED', 'title': 'Kargo', 'icon': Icons.local_shipping},
      {'key': 'COMPLETED', 'title': 'Teslimat', 'icon': Icons.check_circle},
    ];

    const statusOrder = [
      'ACTIVE',
      'WINNER_SELECTED',
      'PAYMENT_PENDING',
      'PAYMENT_PROOF_UPLOADED',
      'SHIPPED',
      'COMPLETED'
    ];

    final currentIndex = statusOrder.indexOf(currentStatus);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(steps.length * 2 - 1, (i) {
          // If odd index, render directional progression arrow between steps
          if (i.isOdd) {
            final stepBeforeIndex = i ~/ 2;
            final isArrowActive = stepBeforeIndex < currentIndex || currentStatus == 'COMPLETED';
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: isArrowActive ? AppColors.neonGreenDark : AppColors.textMuted.withValues(alpha: 0.4),
              ),
            );
          }

          final index = i ~/ 2;
          final step = steps[index];
          final key = step['key'] as String;
          bool isCompleted = index < currentIndex || currentStatus == 'COMPLETED';
          bool isActive = key == currentStatus || (currentStatus == 'PAYMENT_PROOF_UPLOADED' && key == 'PAYMENT_PENDING');

          Color circleColor = Colors.white;
          Color iconColor = AppColors.textMuted;
          Color textColor = AppColors.textMuted;

          if (isCompleted) {
            circleColor = AppColors.neonGreenDark;
            iconColor = Colors.white;
            textColor = AppColors.neonGreenDark;
          } else if (isActive) {
            circleColor = AppColors.neonCyanDark;
            iconColor = Colors.white;
            textColor = AppColors.neonCyanDark;
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? AppColors.neonCyan
                        : (isCompleted ? AppColors.neonGreen : AppColors.borderStrong),
                    width: 2,
                  ),
                ),
                child: Icon(
                  step['icon'] as IconData,
                  size: 15,
                  color: iconColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step['title'] as String,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
