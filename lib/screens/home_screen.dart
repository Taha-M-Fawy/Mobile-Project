import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_button.dart';
import '../widgets/arena_emblem.dart';

typedef OnPlayCallback = void Function(GameMode mode, {AiDifficulty? difficulty});

class HomeScreen extends StatelessWidget {
  final int bestScore;
  final bool soundEnabled;
  final AiDifficulty aiDifficulty;
  final ValueChanged<AiDifficulty> onDifficultyChanged;
  final VoidCallback onToggleSound;
  final VoidCallback onOpenHistory;
  final OnPlayCallback onPlay;

  const HomeScreen({
    super.key,
    required this.bestScore,
    required this.soundEnabled,
    this.aiDifficulty = AiDifficulty.medium,
    required this.onDifficultyChanged,
    required this.onToggleSound,
    required this.onOpenHistory,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        gradient: RadialGradient(
          center: Alignment(-0.72, -0.60),
          radius: 0.75,
          colors: [Color(0x24FF3B5C), Colors.transparent],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.76, 0.64),
            radius: 0.8,
            colors: [Color(0x242E9BFF), Colors.transparent],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: TechnicalGridPainter()),
                    ),
                  ),
                  Positioned(
                    top: 400,
                    left: 18,
                    right: 18,
                    height: 1,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: DashedLinePainter(
                          color: const Color(0xFF28304A).withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      _UtilityBar(
                        soundEnabled: soundEnabled,
                        onToggleSound: onToggleSound,
                        onOpenHistory: onOpenHistory,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 8),
                              const ArenaEmblem(),
                              const SizedBox(height: 16),
                              const _TitleBlock(),
                              const SizedBox(height: 28),
                              ArcadeButton(
                                mode: GameMode.solo,
                                onPressed: () => onPlay(GameMode.solo),
                              ),
                              const SizedBox(height: 12),
                              ArcadeButton(
                                mode: GameMode.duo,
                                onPressed: () => onPlay(GameMode.duo),
                              ),
                              const SizedBox(height: 12),
                              ArcadeButton(
                                mode: GameMode.vsAi,
                                subtitle:
                                    'VS Smart Bot · ${aiDifficulty.label}',
                                onPressed: () => onPlay(
                                  GameMode.vsAi,
                                  difficulty: aiDifficulty,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _AiDifficultySelector(
                                selected: aiDifficulty,
                                onChanged: onDifficultyChanged,
                              ),
                              const SizedBox(height: 20),
                              _StatsCard(
                                bestScore: bestScore,
                                onOpenHistory: onOpenHistory,
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                      const _HomeFooter(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiDifficultySelector extends StatelessWidget {
  final AiDifficulty selected;
  final ValueChanged<AiDifficulty> onChanged;

  const _AiDifficultySelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x990E1322),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF222B42)),
      ),
      child: Row(
        children: [
          _buildItem(AiDifficulty.easy, 'EASY'),
          const SizedBox(width: 4),
          _buildItem(AiDifficulty.medium, 'MEDIUM'),
          const SizedBox(width: 4),
          _buildItem(AiDifficulty.hard, 'HARD'),
        ],
      ),
    );
  }

  Widget _buildItem(AiDifficulty difficulty, String label) {
    final bool isSelected = selected == difficulty;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(difficulty),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0x33A855F7) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isSelected ? AppColors.purple : Colors.transparent,
              width: 1,
            ),
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x33A855F7),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: AppTheme.display(
              fontSize: 9,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.muted,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _UtilityBar extends StatelessWidget {
  final bool soundEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onOpenHistory;

  const _UtilityBar({
    required this.soundEnabled,
    required this.onToggleSound,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xCC0F1421),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.red,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppColors.red, blurRadius: 9),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '01 · HOME',
                    style: AppTheme.display(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFA2ABC2),
                      letterSpacing: 1.44,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                ArenaIconButton(
                  icon: soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  tooltip: 'Toggle sound',
                  onPressed: onToggleSound,
                ),
                const SizedBox(width: 8),
                ArenaIconButton(
                  icon: Icons.emoji_events_outlined,
                  tooltip: 'Open match history',
                  onPressed: onOpenHistory,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'ARCADE PADDLE ARENA',
          style: AppTheme.display(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
            letterSpacing: 2.16,
          ),
        ),
        const SizedBox(height: 7),
        Transform.translate(
          offset: const Offset(-22, 0),
          child: Text(
            'DUEL',
            style: AppTheme.display(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              color: AppColors.red,
              height: 0.84,
              letterSpacing: -2.99,
            ).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0xBB000000),
                  offset: Offset(0, 7),
                  blurRadius: 12,
                ),
              ],
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(15, 0),
          child: Text(
            'BOUNCE',
            style: AppTheme.display(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              color: AppColors.blue,
              height: 0.84,
              letterSpacing: -2.99,
            ).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0xBB000000),
                  offset: Offset(0, 7),
                  blurRadius: 12,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Fast reflexes. Zero mercy.',
          style: AppTheme.sans(
            fontSize: 12,
            color: const Color(0xFF9BA5C2),
          ),
        ),
      ],
    );
  }
}

class _StatsCard extends StatelessWidget {
  final int bestScore;
  final VoidCallback onOpenHistory;

  const _StatsCard({
    required this.bestScore,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceTranslucent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF222B42)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            offset: Offset(0, 13),
            blurRadius: 26,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0x12FF3B5C),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF3C2635)),
                ),
                child: const Icon(
                  Icons.emoji_events_outlined,
                  color: AppColors.red,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BEST SCORE',
                    style: AppTheme.display(
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                      letterSpacing: 1.28,
                    ),
                  ),
                  Text(
                    '$bestScore',
                    style: AppTheme.display(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          TextButton(
            onPressed: onOpenHistory,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            child: RichText(
              text: TextSpan(
                style: AppTheme.display(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFDCE5F5),
                  letterSpacing: 0.9,
                ),
                children: [
                  const TextSpan(text: 'MATCH HISTORY '),
                  TextSpan(
                    text: '›',
                    style: AppTheme.display(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeFooter extends StatelessWidget {
  const _HomeFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: const Color(0xFF252D42))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'READY PLAYER?',
              style: AppTheme.display(
                fontSize: 7,
                fontWeight: FontWeight.w600,
                color: AppColors.dimmed,
                letterSpacing: 1.4,
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: const Color(0xFF252D42))),
        ],
      ),
    );
  }
}
