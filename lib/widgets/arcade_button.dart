import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

/// 3D-beveled arcade mode button (`PLAY SOLO` / `PLAY DUO` / `PLAY VS AI`).
class ArcadeButton extends StatefulWidget {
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
  State<ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<ArcadeButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isSolo = widget.mode == GameMode.solo;
    final bool isDuo = widget.mode == GameMode.duo;

    final Color topColor = isSolo
        ? AppColors.redTop
        : (isDuo ? AppColors.blueTop : AppColors.purpleTop);
    final Color bottomColor = isSolo
        ? AppColors.red
        : (isDuo ? AppColors.blue : AppColors.purple);
    final Color lipColor = isSolo
        ? AppColors.redShadow
        : (isDuo ? AppColors.blueShadow : AppColors.purpleShadow);
    final Color glowColor = isSolo
        ? const Color(0x22FF3B5C)
        : (isDuo ? const Color(0x222E9BFF) : const Color(0x28A855F7));

    final String displayTitle = widget.title ??
        (isSolo
            ? 'PLAY SOLO'
            : (isDuo ? 'PLAY DUO' : 'PLAY VS AI'));

    final String displaySubtitle = widget.subtitle ??
        (isSolo
            ? 'Endless high-score run'
            : (isDuo ? '2P local split-screen' : 'Single-player vs bot'));

    final IconData displayIcon = widget.icon ??
        (isSolo
            ? Icons.play_arrow_rounded
            : (isDuo ? Icons.group_rounded : Icons.smart_toy_rounded));

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: 64,
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
        padding: const EdgeInsets.only(left: 19, right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ),
          boxShadow: [
            BoxShadow(
              color: lipColor,
              offset: Offset(0, _pressed ? 1 : 5),
              blurRadius: 0,
            ),
            if (!_pressed)
              BoxShadow(
                color: glowColor,
                offset: const Offset(0, 14),
                blurRadius: 28,
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  style: AppTheme.display(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.34,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  displaySubtitle,
                  style: AppTheme.sans(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xC7FFFBD6),
                  ),
                ),
              ],
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0x26080B13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x26FFFFFF), width: 0.8),
              ),
              child: Icon(
                displayIcon,
                color: Colors.white,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
