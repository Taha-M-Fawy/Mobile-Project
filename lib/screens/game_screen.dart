import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

/// Arena logical dimensions (390x844) scaled to fit any screen.
const double _arenaW = 390;
const double _arenaH = 844;
const double _paddleW = 92;
const double _paddleH = 14;
const double _ballRadius = 8;
const double _topPaddleY = 96;
const double _bottomPaddleY = _arenaH - 96 - _paddleH;
const double _soloPaddleY = _arenaH - 80 - _paddleH;
const int _winScore = 5;

enum _GameState { ready, playing, paused, gameOver }

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final AiDifficulty aiDifficulty;
  final VoidCallback onExit;
  final ValueChanged<MatchRecord> onComplete;

  const GameScreen({
    super.key,
    required this.mode,
    this.aiDifficulty = AiDifficulty.medium,
    required this.onExit,
    required this.onComplete,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();
  final math.Random _rng = math.Random();
  Duration? _lastTick;

  _GameState _state = _GameState.ready;

  // Paddle X positions (left edge)
  double _p1X = (_arenaW - _paddleW) / 2;
  double _p2X = (_arenaW - _paddleW) / 2;

  // Ball position & velocity
  double _ballX = _arenaW / 2;
  double _ballY = _arenaH / 2;
  double _vx = 0;
  double _vy = 0;
  double _ballSpeed = 340;

  // Scores & stats
  int _soloScore = 0;
  int _p1Score = 0;
  int _p2Score = 0;
  int _rally = 0;
  int _maxRally = 0;
  DateTime? _matchStart;
  bool _recorded = false;

  // Multi-touch pointers: pointerId -> isTopHalf
  final Map<int, bool> _pointers = {};

  // Keyboard state
  final Set<LogicalKeyboardKey> _keys = {};

  bool get _isSolo => widget.mode == GameMode.solo;
  bool get _isDuo => widget.mode == GameMode.duo;
  bool get _isAi => widget.mode == GameMode.vsAi;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _resetPositions();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _resetPositions() {
    _p1X = (_arenaW - _paddleW) / 2;
    _p2X = (_arenaW - _paddleW) / 2;
    _ballX = _arenaW / 2;
    _ballY = _arenaH / 2;
    _ballSpeed = 340;
    _rally = 0;

    final double angle = (_rng.nextDouble() * 0.6 - 0.3);
    final double dirY = _isSolo ? -1 : (_rng.nextBool() ? 1 : -1);
    _vx = _ballSpeed * math.sin(angle);
    _vy = _ballSpeed * math.cos(angle) * dirY;
  }

  void _startMatch() {
    setState(() {
      _soloScore = 0;
      _p1Score = 0;
      _p2Score = 0;
      _maxRally = 0;
      _recorded = false;
      _matchStart = DateTime.now();
      _resetPositions();
      _state = _GameState.playing;
    });
  }

  void _togglePause() {
    if (_state == _GameState.playing) {
      setState(() => _state = _GameState.paused);
    } else if (_state == _GameState.paused) {
      setState(() => _state = _GameState.playing);
    }
  }

  void _onTick(Duration elapsed) {
    final double dt = _lastTick == null
        ? 0.016
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (_state != _GameState.playing) return;

    setState(() {
      _updateKeyboard(dt);
      if (_isAi) _updateAi(dt);
      _updateBall(dt);
    });
  }

  void _updateKeyboard(double dt) {
    const double keySpeed = 420;
    if (_keys.contains(LogicalKeyboardKey.arrowLeft)) {
      _p2X = (_p2X - keySpeed * dt).clamp(0, _arenaW - _paddleW);
    }
    if (_keys.contains(LogicalKeyboardKey.arrowRight)) {
      _p2X = (_p2X + keySpeed * dt).clamp(0, _arenaW - _paddleW);
    }
    if (_isDuo) {
      if (_keys.contains(LogicalKeyboardKey.keyA)) {
        _p1X = (_p1X - keySpeed * dt).clamp(0, _arenaW - _paddleW);
      }
      if (_keys.contains(LogicalKeyboardKey.keyD)) {
        _p1X = (_p1X + keySpeed * dt).clamp(0, _arenaW - _paddleW);
      }
    }
  }

  void _updateAi(double dt) {
    final double aiSpeed = switch (widget.aiDifficulty) {
      AiDifficulty.easy => 210,
      AiDifficulty.medium => 310,
      AiDifficulty.hard => 420,
    };
    final double targetX = _ballX - _paddleW / 2;
    final double diff = targetX - _p1X;
    if (diff.abs() > 4) {
      final double step = aiSpeed * dt;
      _p1X = (_p1X + diff.clamp(-step, step)).clamp(0, _arenaW - _paddleW);
    }
  }

  void _updateBall(double dt) {
    _ballX += _vx * dt;
    _ballY += _vy * dt;

    // Left & right wall bounce
    if (_ballX - _ballRadius <= 0) {
      _ballX = _ballRadius;
      _vx = _vx.abs();
    } else if (_ballX + _ballRadius >= _arenaW) {
      _ballX = _arenaW - _ballRadius;
      _vx = -_vx.abs();
    }

    // Top wall (Solo) or Top paddle (Duo / VS AI)
    if (_isSolo) {
      if (_ballY - _ballRadius <= 0) {
        _ballY = _ballRadius;
        _vy = _vy.abs();
      }
    } else if (_vy < 0 &&
        _ballY - _ballRadius <= _topPaddleY + _paddleH &&
        _ballY + _ballRadius >= _topPaddleY &&
        _ballX >= _p1X - _ballRadius &&
        _ballX <= _p1X + _paddleW + _ballRadius) {
      _ballY = _topPaddleY + _paddleH + _ballRadius;
      _bounceOffPaddle(_p1X, downward: true);
    }

    // Bottom paddle
    final double bottomY = _isSolo ? _soloPaddleY : _bottomPaddleY;
    if (_vy > 0 &&
        _ballY + _ballRadius >= bottomY &&
        _ballY - _ballRadius <= bottomY + _paddleH &&
        _ballX >= _p2X - _ballRadius &&
        _ballX <= _p2X + _paddleW + _ballRadius) {
      _ballY = bottomY - _ballRadius;
      _bounceOffPaddle(_p2X, downward: false);
      if (_isSolo) _soloScore++;
    }

    // Scoring / Game Over
    if (_isSolo && _ballY - _ballRadius > _arenaH) {
      _finishMatch();
    } else if (!_isSolo) {
      if (_ballY + _ballRadius < 0) {
        _p2Score++;
        _onPointScored();
      } else if (_ballY - _ballRadius > _arenaH) {
        _p1Score++;
        _onPointScored();
      }
    }
  }

  void _bounceOffPaddle(double paddleX, {required bool downward}) {
    _rally++;
    if (_rally > _maxRally) _maxRally = _rally;
    _ballSpeed = (_ballSpeed + 14).clamp(340, 760);

    final double hitPos =
        ((_ballX - (paddleX + _paddleW / 2)) / (_paddleW / 2)).clamp(-1.0, 1.0);
    final double angle = hitPos * 0.95;
    _vx = _ballSpeed * math.sin(angle);
    _vy = _ballSpeed * math.cos(angle) * (downward ? 1 : -1);
  }

  void _onPointScored() {
    if (_p1Score >= _winScore || _p2Score >= _winScore) {
      _finishMatch();
    } else {
      _resetPositions();
    }
  }

  void _finishMatch() {
    _state = _GameState.gameOver;
    if (_recorded) return;
    _recorded = true;

    final Duration elapsed =
        DateTime.now().difference(_matchStart ?? DateTime.now());
    final String scoreText = _isSolo ? '$_soloScore' : '$_p1Score–$_p2Score';

    widget.onComplete(
      MatchRecord(
        mode: widget.mode,
        difficulty: _isAi ? widget.aiDifficulty : null,
        score: scoreText,
        date: MatchRecord.formatShortDate(DateTime.now()),
        duration: MatchRecord.formatDuration(elapsed),
        maxRally: _maxRally,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  void _handlePointer(
      Offset localPos, double arenaHeight, bool isDown, int pointerId) {
    if (isDown) {
      _pointers[pointerId] = localPos.dy < arenaHeight / 2;
    }
    final bool isTop = _pointers[pointerId] ?? (localPos.dy < arenaHeight / 2);
    final double targetX =
        (localPos.dx - _paddleW / 2).clamp(0, _arenaW - _paddleW);

    setState(() {
      if (_isDuo && isTop) {
        _p1X = targetX;
      } else {
        _p2X = targetX;
      }
    });
  }

  String get _modeHeader => switch (widget.mode) {
        GameMode.solo => 'SOLO RUN',
        GameMode.duo => 'LOCAL DUEL',
        GameMode.vsAi => 'VS AI · ${widget.aiDifficulty.label.toUpperCase()}',
      };

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          _keys.add(event.logicalKey);
          if (event.logicalKey == LogicalKeyboardKey.space) {
            if (_state == _GameState.ready) {
              _startMatch();
            } else {
              _togglePause();
            }
          }
        } else if (event is KeyUpEvent) {
          _keys.remove(event.logicalKey);
        }
      },
      child: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ArenaIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back home',
                    onPressed: widget.onExit,
                  ),
                  Text(
                    _modeHeader,
                    style: AppTheme.display(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  ArenaIconButton(
                    icon: _state == _GameState.paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    tooltip: 'Pause game',
                    onPressed: _togglePause,
                  ),
                ],
              ),
            ),
            // Scaled 390x844 arena
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _arenaW,
                    height: _arenaH,
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _handlePointer(
                          e.localPosition, _arenaH, true, e.pointer),
                      onPointerMove: (e) => _handlePointer(
                          e.localPosition, _arenaH, false, e.pointer),
                      onPointerUp: (e) => _pointers.remove(e.pointer),
                      onPointerCancel: (e) => _pointers.remove(e.pointer),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.bgDeep,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border, width: 2),
                        ),
                        child: Stack(
                          children: [
                            // Center divider line (Duo / VS AI)
                            if (!_isSolo)
                              Positioned(
                                top: _arenaH / 2,
                                left: 20,
                                right: 20,
                                child: Container(
                                  height: 1,
                                  color: AppColors.border,
                                ),
                              ),

                            // Score display
                            Center(
                              child: Text(
                                _isSolo
                                    ? '$_soloScore'
                                    : '$_p1Score : $_p2Score',
                                style: AppTheme.display(
                                  fontSize: 56,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      AppColors.dimmed.withValues(alpha: 0.4),
                                ),
                              ),
                            ),

                            // Top paddle (Duo / VS AI)
                            if (!_isSolo)
                              Positioned(
                                left: _p1X,
                                top: _topPaddleY,
                                child: _Paddle(
                                  color:
                                      _isAi ? AppColors.purple : AppColors.red,
                                ),
                              ),

                            // Bottom paddle
                            Positioned(
                              left: _p2X,
                              top: _isSolo ? _soloPaddleY : _bottomPaddleY,
                              child: _Paddle(
                                color: _isSolo ? AppColors.red : AppColors.blue,
                              ),
                            ),

                            // Ball
                            Positioned(
                              left: _ballX - _ballRadius,
                              top: _ballY - _ballRadius,
                              child: Container(
                                width: _ballRadius * 2,
                                height: _ballRadius * 2,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),

                            // Overlays
                            if (_state == _GameState.ready)
                              _buildReadyOverlay(),
                            if (_state == _GameState.paused)
                              _buildPausedOverlay(),
                            if (_state == _GameState.gameOver)
                              _buildGameOverOverlay(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyOverlay() {
    final String headline = switch (widget.mode) {
      GameMode.solo => 'TOUCH TO SERVE',
      GameMode.duo => 'FIRST TO DOMINATE',
      GameMode.vsAi =>
        'BEAT THE BOT (${widget.aiDifficulty.label.toUpperCase()})',
    };
    final String sub =
        _isDuo ? 'TOP HALF: P1 · BOTTOM HALF: P2' : 'TAP TO START';

    return GestureDetector(
      onTap: _startMatch,
      child: Container(
        color: Colors.black54,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                headline,
                style: AppTheme.display(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sub,
                style: AppTheme.sans(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _startMatch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('START'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPausedOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PAUSED',
              style:
                  AppTheme.display(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _togglePause,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('RESUME'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _startMatch,
              child: const Text('RESTART'),
            ),
            TextButton(
              onPressed: widget.onExit,
              child: const Text('EXIT'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    final String result = _isSolo
        ? 'SCORE: $_soloScore'
        : (_p2Score >= _winScore ? 'YOU WIN!' : 'P1 WINS!');

    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'GAME OVER',
              style:
                  AppTheme.display(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              result,
              style: AppTheme.display(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.amber,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _startMatch,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('PLAY AGAIN'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.onExit,
              child: const Text('EXIT'),
            ),
          ],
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
      width: _paddleW,
      height: _paddleH,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}
