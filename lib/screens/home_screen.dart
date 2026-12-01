import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_button.dart';

typedef OnPlayCallback = void Function(GameMode mode, {AiDifficulty? difficulty});

/// Minimal home screen with mode selection, AI difficulty, best score, and utility actions.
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
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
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
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'DUEL',
                            style: AppTheme.display(
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              color: AppColors.red,
                              height: 0.9,
                              letterSpacing: -2,
                            ),
                          ),
                          Text(
                            'BOUNCE',
                            style: AppTheme.display(
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              color: AppColors.blue,
                              height: 0.9,
                              letterSpacing: -2,
                            ),
                          ),
                          const SizedBox(height: 32),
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
                            subtitle: 'VS Smart Bot · ${aiDifficulty.label}',
                            onPressed: () => onPlay(
                              GameMode.vsAi,
                              difficulty: aiDifficulty,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _DifficultySelector(
                            selected: aiDifficulty,
                            onChanged: onDifficultyChanged,
                          ),
                          const SizedBox(height: 20),
                          _BestScoreRow(
                            bestScore: bestScore,
                            onTap: onOpenHistory,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  final AiDifficulty selected;
  final ValueChanged<AiDifficulty> onChanged;

  const _DifficultySelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: AiDifficulty.values.map((difficulty) {
          final bool isSelected = selected == difficulty;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(difficulty),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.purpleGlow
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: isSelected ? AppColors.purple : Colors.transparent,
                  ),
                ),
                child: Text(
                  difficulty.label.toUpperCase(),
                  style: AppTheme.display(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.muted,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BestScoreRow extends StatelessWidget {
  final int bestScore;
  final VoidCallback onTap;

  const _BestScoreRow({
    required this.bestScore,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'BEST SCORE',
              style: AppTheme.display(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              '$bestScore',
              style: AppTheme.display(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
