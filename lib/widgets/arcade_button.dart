import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

/// Simple mode selection button (`PLAY SOLO`, `PLAY DUO`, `PLAY VS AI`).
class ArcadeButton extends StatelessWidget {
  final GameMode mode;
  final VoidCallback onPressed;
  final String? title;
  final String? subtitle;
  final IconData? icon;

  const ArcadeButton({
    super.key,
    required this.mode,
    required this.onPressed,
    this.title,
    this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final (
      Color color,
      String defaultTitle,
      String defaultSub,
      IconData defaultIcon
    ) = switch (mode) {
      GameMode.solo => (
          AppColors.red,
          'PLAY SOLO',
          'Endless high-score run',
          Icons.play_arrow_rounded,
        ),
      GameMode.duo => (
          AppColors.blue,
          'PLAY DUO',
          '2P local split-screen',
          Icons.group_rounded,
        ),
      GameMode.vsAi => (
          AppColors.purple,
          'PLAY VS AI',
          'Single-player vs bot',
          Icons.smart_toy_rounded,
        ),
    };

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title ?? defaultTitle,
                    style: AppTheme.display(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle ?? defaultSub,
                    style: AppTheme.sans(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              Icon(icon ?? defaultIcon, color: Colors.white, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
