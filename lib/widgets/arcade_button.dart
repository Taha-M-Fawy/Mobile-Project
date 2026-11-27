import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

/// 3D-beveled arcade mode button (`PLAY SOLO` / `PLAY DUO`).
class ArcadeButton extends StatefulWidget {
  final GameMode mode;
  final VoidCallback onPressed;

  const ArcadeButton({
    super.key,
    required this.mode,
    required this.onPressed,
  });

  @override
  State<ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<ArcadeButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool solo = widget.mode == GameMode.solo;
    final Color topColor = solo ? AppColors.redTop : AppColors.blueTop;
    final Color bottomColor = solo ? AppColors.red : AppColors.blue;
    final Color lipColor = solo ? AppColors.redShadow : AppColors.blueShadow;
    final Color glowColor =
        solo ? const Color(0x22FF3B5C) : const Color(0x222E9BFF);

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
                  solo ? 'PLAY SOLO' : 'PLAY DUO',
                  style: AppTheme.display(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.34,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  solo ? 'Endless high-score run' : '2P local split-screen',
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
                solo ? Icons.play_arrow_rounded : Icons.group_rounded,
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
