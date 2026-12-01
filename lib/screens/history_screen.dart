import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

/// Displays the list of saved matches or an empty state when no matches exist.
class HistoryScreen extends StatelessWidget {
  final List<MatchRecord> matches;
  final VoidCallback onBack;
  final VoidCallback? onClearHistory;

  const HistoryScreen({
    super.key,
    required this.matches,
    required this.onBack,
    this.onClearHistory,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Top bar with back button and title
                Row(
                  children: [
                    ArenaIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back home',
                      onPressed: onBack,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'Score History',
                      style: AppTheme.display(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Section header: RECENT MATCHES | XX GAMES | CLEAR
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'RECENT MATCHES',
                      style: AppTheme.display(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          '${matches.length.toString().padLeft(2, '0')} GAMES',
                          style: AppTheme.display(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                        if (matches.isNotEmpty && onClearHistory != null)
                          TextButton(
                            onPressed: onClearHistory,
                            child: Text(
                              'CLEAR',
                              style: AppTheme.display(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.red,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Match list or empty state
                Expanded(
                  child: matches.isEmpty
                      ? _EmptyHistory(onPlayNow: onBack)
                      : ListView.separated(
                          itemCount: matches.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) =>
                              _MatchRow(match: matches[index]),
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

class _EmptyHistory extends StatelessWidget {
  final VoidCallback onPlayNow;

  const _EmptyHistory({required this.onPlayNow});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_outlined,
              size: 48, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            'NO SCORES YET',
            style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Play a Solo, Duo, or VS AI match to record your score.',
            textAlign: TextAlign.center,
            style: AppTheme.sans(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onPlayNow,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('PLAY NOW'),
          ),
        ],
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  final MatchRecord match;

  const _MatchRow({required this.match});

  @override
  Widget build(BuildContext context) {
    final Color modeColor = switch (match.mode) {
      GameMode.solo => AppColors.red,
      GameMode.duo => AppColors.blue,
      GameMode.vsAi => AppColors.purple,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: modeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              match.displayModeLabel,
              style: AppTheme.display(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: modeColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              match.metadataSubtitle,
              style: AppTheme.sans(fontSize: 12, color: AppColors.muted),
            ),
          ),
          Text(
            match.score,
            style: AppTheme.display(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
