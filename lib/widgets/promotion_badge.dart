import 'package:flutter/material.dart';

class PromotionBadge extends StatelessWidget {
  final String type; // 'new', 'hot', 'discount', 'premium'
  final String? text;

  const PromotionBadge({
    super.key,
    required this.type,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    IconData icon;
    String label;

    switch (type) {
      case 'new':
        backgroundColor = Colors.green;
        textColor = Colors.white;
        icon = Icons.new_releases;
        label = text ?? 'MỚI';
        break;
      case 'hot':
        backgroundColor = Colors.red;
        textColor = Colors.white;
        icon = Icons.local_fire_department;
        label = text ?? 'HOT';
        break;
      case 'discount':
        backgroundColor = Colors.orange;
        textColor = Colors.white;
        icon = Icons.percent;
        label = text ?? 'GIẢM GIÁ';
        break;
      case 'premium':
        backgroundColor = Colors.purple;
        textColor = Colors.white;
        icon = Icons.star;
        label = text ?? 'PREMIUM';
        break;
      default:
        backgroundColor = Colors.grey;
        textColor = Colors.white;
        icon = Icons.label;
        label = text ?? '';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}



