import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final bool soundEnabled;
  final VoidCallback onExit;
  final ValueChanged<MatchRecord> onComplete;

  const GameScreen({
    super.key,
    required this.mode,
    required this.soundEnabled,
    required this.onExit,
    required this.onComplete,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const double _arenaW = 390;
  static const double _arenaH = 844;
  static const double _ballRadius = 9;
  static const double _paddleW = 96;
  static const double _paddleH = 12;
  static const double _soloPaddleY = 772;
  static const double _topPaddleY = 78;
  static const double _bottomPaddleY = 766;

  final math.Random _random = math.Random();
  final FocusNode _focusNode = FocusNode();
  final Set<LogicalKeyboardKey> _pressedKeys = <LogicalKeyboardKey>{};

  late final Ticker _ticker;
  Duration? _lastTick;

  int _score = 0;
  int _topScore = 0;
  int _bottomScore = 0;
  bool _paused = false;
  bool _started = false;
  bool _gameOver = false;
  bool _saved = false;

  double _ballX = _arenaW / 2;
  double _ballY = _arenaH / 2;
  double _vx = 2.6;
  double _vy = 4.1;
  double _p1 = 147;
  double _p2 = 147;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _feedback({bool impact = false}) {
    if (!widget.soundEnabled) return;
    if (impact) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _resetBall(double direction) {
    _ballX = _arenaW / 2;
    _ballY = _arenaH / 2;
    _vx = (_random.nextBool() ? 1 : -1) * 2.6;
    _vy = direction * 4.0;
  }

  void _saveGame() {
    if (_saved) return;
    _saved = true;
    final String result = widget.mode == GameMode.solo
        ? '$_score'
        : '$_topScore–$_bottomScore';
    widget.onComplete(
      MatchRecord(
        mode: widget.mode,
        score: result,
        date: MatchRecord.formatShortDate(DateTime.now()),
      ),
    );
  }

  void _exit() {
    if (_started) {
      _saveGame();
    }
    widget.onExit();
  }

  void _restart() {
    setState(() {
      _score = 0;
      _topScore = 0;
      _bottomScore = 0;
      _gameOver = false;
      _started = false;
      _paused = false;
      _saved = false;
      _p1 = 147;
      _p2 = 147;
      _lastTick = null;
      _resetBall(1);
    });
  }

  void _onTick(Duration elapsed) {
    if (!_started || _paused || _gameOver) {
      _lastTick = elapsed;
      return;
    }

    final Duration previous = _lastTick ?? elapsed;
    _lastTick = elapsed;
    final double rawDt = (elapsed - previous).inMicroseconds / 16667.0;
    final double dt = rawDt.clamp(0.0, 1.8);
    if (dt <= 0) return;

    final double move = 7.0 * dt;
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowLeft)) _p2 -= move;
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowRight)) _p2 += move;
    if (widget.mode == GameMode.duo) {
      if (_pressedKeys.contains(LogicalKeyboardKey.keyA)) _p1 -= move;
      if (_pressedKeys.contains(LogicalKeyboardKey.keyD)) _p1 += move;
    }
    _p1 = _p1.clamp(18.0, _arenaW - _paddleW - 18.0);
    _p2 = _p2.clamp(18.0, _arenaW - _paddleW - 18.0);

    _ballX += _vx * dt;
    _ballY += _vy * dt;

    if (_ballX <= 15 + _ballRadius || _ballX >= _arenaW - 15 - _ballRadius) {
      _vx *= -1;
      _ballX = _ballX.clamp(15 + _ballRadius, _arenaW - 15 - _ballRadius);
      _feedback();
    }

    if (widget.mode == GameMode.solo) {
      if (_ballY <= 22 + _ballRadius) {
        _vy = _vy.abs();
        _feedback();
      }
      final bool hitBottom = _vy > 0 &&
          _ballY + _ballRadius >= _soloPaddleY &&
          _ballY - _ballRadius <= _soloPaddleY + 15 &&
          _ballX >= _p2 &&
          _ballX <= _p2 + _paddleW;
      if (hitBottom) {
        _ballY = _soloPaddleY - _ballRadius;
        _vy = -math.min(_vy.abs() + 0.13, 8.0);
        _vx += ((_ballX - (_p2 + _paddleW / 2)) / (_paddleW / 2)) * 1.2;
        _score += 1;
        _feedback();
      }
      if (_ballY > _arenaH + _ballRadius) {
        _gameOver = true;
        _feedback(impact: true);
      }
    } else {
      final bool hitTop = _vy < 0 &&
          _ballY - _ballRadius <= _topPaddleY + _paddleH &&
          _ballY + _ballRadius >= _topPaddleY &&
          _ballX >= _p1 &&
          _ballX <= _p1 + _paddleW;
      final bool hitBottom = _vy > 0 &&
          _ballY + _ballRadius >= _bottomPaddleY &&
          _ballY - _ballRadius <= _bottomPaddleY + _paddleH &&
          _ballX >= _p2 &&
          _ballX <= _p2 + _paddleW;
      if (hitTop || hitBottom) {
        final double paddle = hitTop ? _p1 : _p2;
        _ballY = hitTop
            ? _topPaddleY + _paddleH + _ballRadius
            : _bottomPaddleY - _ballRadius;
        _vy = (hitTop ? 1 : -1) * math.min(_vy.abs() + 0.12, 8.0);
        _vx += ((_ballX - (paddle + _paddleW / 2)) / (_paddleW / 2)) * 1.1;
        _feedback();
      }
      if (_ballY < -_ballRadius) {
        _bottomScore += 1;
        _resetBall(-1);
        _feedback(impact: true);
      } else if (_ballY > _arenaH + _ballRadius) {
        _topScore += 1;
        _resetBall(1);
        _feedback(impact: true);
      }
    }

    setState(() {});
  }

  void _handlePointer(PointerEvent event) {
    if (_paused || _gameOver) return;
    final double x =
        (event.localPosition.dx - _paddleW / 2).clamp(18.0, _arenaW - _paddleW - 18.0);
    setState(() {
      if (widget.mode == GameMode.solo || event.localPosition.dy > _arenaH / 2) {
        _p2 = x;
      } else {
        _p1 = x;
      }
      _started = true;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      _pressedKeys.add(event.logicalKey);
      if (event.logicalKey == LogicalKeyboardKey.space && !_started) {
        setState(() => _started = true);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape && _started && !_gameOver) {
        setState(() => _paused = !_paused);
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent) {
      _pressedKeys.remove(event.logicalKey);
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final bool isSolo = widget.mode == GameMode.solo;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Container(
        color: AppColors.bg,
        child: SafeArea(
          child: Center(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: _arenaW,
                height: _arenaH,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _handlePointer,
                  onPointerMove: _handlePointer,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.bg,
                      gradient: LinearGradient(
                        colors: [
                          Color(0x77121928),
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x77121928),
                        ],
                        stops: [0.0, 0.07, 0.93, 1.0],
                      ),
                    ),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: TechnicalGridPainter()),
                          ),
                        ),
                        // Left and right arena side rails
                        Positioned(
                          left: 13,
                          top: 0,
                          bottom: 0,
                          width: 2,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF3D4868),
                                  Color(0xFF20283D),
                                  Colors.transparent,
                                ],
                                stops: [0.0, 0.7, 1.0],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 13,
                          top: 0,
                          bottom: 0,
                          width: 2,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF3D4868),
                                  Color(0xFF20283D),
                                  Colors.transparent,
                                ],
                                stops: [0.0, 0.7, 1.0],
                              ),
                            ),
                          ),
                        ),

                        // HUDs & Duo elements
                        if (isSolo)
                          Positioned(
                            top: 80,
                            right: 27,
                            child: _ScoreBadge(
                              label: 'SCORE',
                              value: '$_score',
                              accent: AppColors.red,
                              minWidth: 72,
                              height: 54,
                              fontSize: 28,
                            ),
                          )
                        else ...[
                          Positioned(
                            top: 108,
                            right: 26,
                            child: _ScoreBadge(
                              label: 'P1',
                              value: '$_topScore',
                              accent: AppColors.red,
                              minWidth: 60,
                              height: 43,
                              fontSize: 22,
                            ),
                          ),
                          Positioned(
                            bottom: 48,
                            right: 26,
                            child: _ScoreBadge(
                              label: 'P2',
                              value: '$_bottomScore',
                              accent: AppColors.blue,
                              minWidth: 60,
                              height: 43,
                              fontSize: 22,
                            ),
                          ),
                          Positioned(
                            top: 421,
                            left: 28,
                            right: 28,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 1,
                                  child: CustomPaint(
                                    painter: const DashedLinePainter(
                                      color: Color(0xFF3A435C),
                                    ),
                                  ),
                                ),
                                Container(
                                  color: AppColors.bg,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    'DUEL',
                                    style: AppTheme.display(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF59647E),
                                      letterSpacing: 1.28,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 111,
                            left: 28,
                            child: Text(
                              'A / D',
                              style: AppTheme.display(
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF59647E),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 62,
                            left: 28,
                            child: Text(
                              '← / →',
                              style: AppTheme.display(
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF59647E),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          Positioned(
                            left: _p1,
                            top: _topPaddleY,
                            child: const _Paddle(color: AppColors.red),
                          ),
                        ],

                        // Live ball
                        Positioned(
                          left: _ballX - _ballRadius,
                          top: _ballY - _ballRadius,
                          child: Container(
                            width: _ballRadius * 2,
                            height: _ballRadius * 2,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.red,
                                  offset: Offset(-6, 0),
                                  blurRadius: 17,
                                ),
                                BoxShadow(
                                  color: AppColors.blue,
                                  offset: Offset(6, 0),
                                  blurRadius: 17,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Bottom paddle
                        Positioned(
                          left: _p2,
                          top: isSolo ? _soloPaddleY : _bottomPaddleY,
                          child: _Paddle(
                            color: isSolo ? AppColors.red : AppColors.blue,
                          ),
                        ),

                        // Overlays
                        if (!_started)
                          _GameOverlay(
                            eyebrow: 'READY?',
                            title: isSolo
                                ? 'KEEP IT ALIVE'
                                : 'FIRST TO DOMINATE',
                            primaryLabel: 'TOUCH TO SERVE',
                            onPrimary: () => setState(() => _started = true),
                            hint: isSolo
                                ? 'DRAG OR USE ← →'
                                : 'TOP: A/D OR DRAG  ·  BOTTOM: ←/→ OR DRAG',
                          ),
                        if (_paused)
                          _GameOverlay(
                            eyebrow: 'TIME OUT',
                            title: 'PAUSED',
                            primaryLabel: 'RESUME',
                            onPrimary: () => setState(() => _paused = false),
                            secondaryLabel: 'BACK HOME',
                            onSecondary: _exit,
                          ),
                        if (_gameOver)
                          _GameOverlay(
                            eyebrow: 'RUN COMPLETE',
                            title: 'GAME OVER',
                            bigScore: '$_score',
                            primaryLabel: 'PLAY AGAIN',
                            onPrimary: () {
                              _saveGame();
                              _restart();
                            },
                            secondaryLabel: 'BACK HOME',
                            onSecondary: () {
                              _saveGame();
                              widget.onExit();
                            },
                          ),

                        // Header (above overlays so Back & Pause are always reachable)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 62,
                            padding: const EdgeInsets.only(
                              left: 22,
                              right: 22,
                              top: 10,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                ArenaIconButton(
                                  icon: Icons.chevron_left_rounded,
                                  tooltip: 'Back home',
                                  onPressed: _exit,
                                ),
                                Text(
                                  isSolo ? 'SOLO RUN' : 'LOCAL DUEL',
                                  style: AppTheme.display(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                                ArenaIconButton(
                                  icon: _paused
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  tooltip: 'Pause game',
                                  onPressed: () {
                                    if (!_gameOver) {
                                      setState(() => _paused = !_paused);
                                    }
                                  },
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
            ),
          ),
        ),
      ),
    );
  }
}

class _Paddle extends StatelessWidget {
  final Color color;

  const _Paddle({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.66), blurRadius: 16),
          BoxShadow(color: color.withValues(alpha: 0.22), blurRadius: 35),
        ],
      ),
      child: Center(
        child: Container(
          width: 36,
          height: 6,
          decoration: BoxDecoration(
            color: const Color(0x55FFFFFF),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final double minWidth;
  final double height;
  final double fontSize;

  const _ScoreBadge({
    required this.label,
    required this.value,
    required this.accent,
    required this.minWidth,
    required this.height,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth),
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceTranslucent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTheme.display(
              fontSize: 8,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
              letterSpacing: 0.96,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: AppTheme.display(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _GameOverlay extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? bigScore;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final String? hint;

  const _GameOverlay({
    required this.eyebrow,
    required this.title,
    required this.primaryLabel,
    required this.onPrimary,
    this.bigScore,
    this.secondaryLabel,
    this.onSecondary,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPrimary,
          child: Container(
            color: const Color(0xC7090C14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  eyebrow,
                  style: AppTheme.display(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                    letterSpacing: 1.98,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTheme.display(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                    letterSpacing: -0.9,
                  ),
                ),
                if (bigScore != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    bigScore!,
                    style: AppTheme.display(
                      fontSize: 70,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red,
                      height: 1.0,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: onPrimary,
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
                      primaryLabel,
                      style: AppTheme.display(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (secondaryLabel != null && onSecondary != null) ...[
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: onSecondary,
                    child: Text(
                      secondaryLabel!,
                      style: AppTheme.display(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                        letterSpacing: 1.26,
                      ),
                    ),
                  ),
                ],
                if (hint != null) ...[
                  const SizedBox(height: 23),
                  Text(
                    hint!,
                    textAlign: TextAlign.center,
                    style: AppTheme.display(
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF68738F),
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
