import 'package:flutter/material.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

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
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        gradient: RadialGradient(
          center: Alignment(0.6, -1.0),
          radius: 0.75,
          colors: [Color(0x142E9BFF), Colors.transparent],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _HistoryHeader(onBack: onBack),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'RECENT MATCHES',
                              style: AppTheme.display(
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                                letterSpacing: 1.28,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  '${matches.length.toString().padLeft(2, '0')} GAMES',
                                  style: AppTheme.display(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                    letterSpacing: 1.28,
                                  ),
                                ),
                                if (matches.isNotEmpty && onClearHistory != null)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 10),
                                    child: GestureDetector(
                                      onTap: onClearHistory,
                                      child: Text(
                                        'CLEAR',
                                        style: AppTheme.display(
                                          fontSize: 8,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.red,
                                          letterSpacing: 1.28,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: matches.isEmpty
                              ? _EmptyHistory(onPlayNow: onBack)
                              : ListView.builder(
                                  itemCount: matches.length,
                                  itemBuilder: (context, index) {
                                    return _MatchRow(
                                      index: index + 1,
                                      match: matches[index],
                                    );
                                  },
                                ),
                        ),
                      ],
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

class _HistoryHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _HistoryHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        children: [
          ArenaIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Back home',
            onPressed: onBack,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'MATCH LOG',
                  style: AppTheme.display(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Score History',
                  style: AppTheme.display(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 36,
            child: Center(
              child: Container(
                width: 32,
                height: 2,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.red,
                      AppColors.red,
                      Colors.transparent,
                      AppColors.blue,
                      AppColors.blue,
                    ],
                    stops: [0.0, 0.46, 0.50, 0.54, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  final int index;
  final MatchRecord match;

  const _MatchRow({required this.index, required this.match});

  @override
  Widget build(BuildContext context) {
    final bool isDuo = match.mode == GameMode.duo;
    final bool isAi = match.mode == GameMode.vsAi;
    return Container(
      constraints: const BoxConstraints(minHeight: 82),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              index.toString().padLeft(2, '0'),
              style: AppTheme.display(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppColors.dimmed,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  match.displayModeLabel,
                  style: AppTheme.sans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  match.metadataSubtitle,
                  style: AppTheme.sans(
                    fontSize: 9,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          _buildScoreWidget(isDuo, isAi),
        ],
      ),
    );
  }

  Widget _buildScoreWidget(bool isDuo, bool isAi) {
    if (isDuo && match.score.contains('–')) {
      final parts = match.score.split('–');
      return RichText(
        text: TextSpan(
          style: AppTheme.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          children: [
            TextSpan(
              text: parts[0],
              style: const TextStyle(
                color: AppColors.red,
                shadows: [
                  Shadow(color: AppColors.red, blurRadius: 10),
                ],
              ),
            ),
            const TextSpan(
              text: ' – ',
              style: TextStyle(
                color: Color(0xFF8E98B3),
                fontWeight: FontWeight.w400,
              ),
            ),
            TextSpan(
              text: parts.length > 1 ? parts[1] : '',
              style: const TextStyle(
                color: AppColors.blue,
                shadows: [
                  Shadow(color: AppColors.blue, blurRadius: 10),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (isAi && match.score.contains('–')) {
      final parts = match.score.split('–');
      return RichText(
        text: TextSpan(
          style: AppTheme.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          children: [
            TextSpan(
              text: parts[0],
              style: const TextStyle(
                color: AppColors.purple,
                shadows: [
                  Shadow(color: AppColors.purple, blurRadius: 10),
                ],
              ),
            ),
            const TextSpan(
              text: ' – ',
              style: TextStyle(
                color: Color(0xFF8E98B3),
                fontWeight: FontWeight.w400,
              ),
            ),
            TextSpan(
              text: parts.length > 1 ? parts[1] : '',
              style: const TextStyle(
                color: AppColors.blue,
                shadows: [
                  Shadow(color: AppColors.blue, blurRadius: 10),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      match.score,
      style: AppTheme.display(
        fontSize: isDuo || isAi ? 20 : 25,
        fontWeight: FontWeight.w700,
        color: isDuo ? AppColors.blue : (isAi ? AppColors.purple : AppColors.red),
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
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0x12FF3B5C),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF3C2635)),
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              color: AppColors.red,
              size: 26,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'NO SCORES YET',
            style: AppTheme.display(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the arena and set your first record.',
            style: AppTheme.sans(
              fontSize: 11,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 24),
          _OverlayPrimaryButton(label: 'PLAY NOW', onPressed: onPlayNow),
        ],
      ),
    );
  }
}

class _OverlayPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _OverlayPrimaryButton({
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        constraints: const BoxConstraints(minWidth: 170),
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.red,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
              color: AppColors.redShadow,
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Text(
          label,
          style: AppTheme.display(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
