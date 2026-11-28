import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../models/match_record.dart';
import '../theme/app_theme.dart';

class _ImpactParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double size;
  final Color color;

  _ImpactParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
  });
}

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final AiDifficulty aiDifficulty;
  final bool soundEnabled;
  final VoidCallback? onToggleSound;
  final VoidCallback onExit;
  final ValueChanged<MatchRecord> onComplete;

  const GameScreen({
    super.key,
    required this.mode,
    this.aiDifficulty = AiDifficulty.medium,
    required this.soundEnabled,
    this.onToggleSound,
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
  static const double _basePaddleW = 96;
  static const double _paddleH = 12;
  static const double _soloPaddleY = 772;
  static const double _topPaddleY = 78;
  static const double _bottomPaddleY = 766;
  static const int _duelWinningScore = 5;

  final math.Random _random = math.Random();
  final FocusNode _focusNode = FocusNode();
  final Set<LogicalKeyboardKey> _pressedKeys = <LogicalKeyboardKey>{};

  late final Ticker _ticker;
  Duration? _lastTick;

  int _score = 0;
  int _topScore = 0;
  int _bottomScore = 0;
  int _consecutiveHits = 0;
  int _maxRally = 0;
  DateTime? _gameStartTime;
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

  // Split-screen multi-touch pointer tracking
  int? _p1PointerId;
  int? _p2PointerId;

  // AI controller state (imperfections, reaction, error margin)
  double _aiTargetOffset = 0.0;

  // Juice & Game Feel
  Color _lastPaddleColor = AppColors.red;
  final List<Offset> _ballTrail = [];
  final List<_ImpactParticle> _particles = [];
  double _shakeIntensity = 0.0;
  double _speedUpFlashOpacity = 0.0;

  double get _currentPaddleW {
    if (widget.mode != GameMode.solo) return _basePaddleW;
    return (96.0 - (_score ~/ 6) * 4.0).clamp(64.0, 96.0);
  }

  @override
  void initState() {
    super.initState();
    // Full-screen immersive mode for mobile gameplay
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _lastPaddleColor =
        widget.mode == GameMode.duo ? AppColors.blue : AppColors.red;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    // Restore edge-to-edge system UI upon exiting the arena
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _triggerShake(double amount) {
    _shakeIntensity = math.max(_shakeIntensity, amount);
  }

  void _feedback({
    bool impact = false,
    bool pointScored = false,
    bool wallBounce = false,
  }) {
    if (!widget.soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.click);
      if (pointScored) {
        HapticFeedback.heavyImpact();
      } else if (impact) {
        HapticFeedback.mediumImpact();
      } else if (wallBounce) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      // Safe fallback on platforms without haptics
    }
  }

  void _spawnSparks(
    double x,
    double y,
    Color color, {
    int count = 12,
    bool isVertical = false,
    double direction = 1.0,
  }) {
    for (int i = 0; i < count; i++) {
      final double angle = isVertical
          ? (direction > 0
              ? (_random.nextDouble() * math.pi * 0.8 + 0.1 * math.pi)
              : -(_random.nextDouble() * math.pi * 0.8 + 0.1 * math.pi))
          : (direction > 0
              ? (_random.nextDouble() * math.pi - math.pi / 2)
              : (_random.nextDouble() * math.pi + math.pi / 2));
      final double speed = _random.nextDouble() * 4.5 + 1.8;
      final double life = _random.nextDouble() * 0.35 + 0.25;
      final Color sparkColor = i.isEven
          ? color
          : (i % 3 == 0 ? Colors.white : AppColors.amber);

      _particles.add(
        _ImpactParticle(
          x: x,
          y: y,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          life: life,
          maxLife: life,
          size: _random.nextDouble() * 2.5 + 2.0,
          color: sparkColor,
        ),
      );
    }
  }

  void _generateAiOffset() {
    if (widget.mode != GameMode.vsAi) return;

    // Fatigue multiplier scales up after 7 consecutive hits (rally of 8+)
    final double fatigue =
        math.max(0.0, (_consecutiveHits - 7) * 0.08).clamp(0.0, 0.60);
    final double fatigueMultiplier = 1.0 + fatigue;

    switch (widget.aiDifficulty) {
      case AiDifficulty.easy:
        // Easy: wide error margin (±20 to ±58 base, expanding with fatigue)
        // With paddle half-width = 48, offsets > 48 will miss or clip the edge
        final double sign = _random.nextBool() ? 1.0 : -1.0;
        final double magnitude =
            (20.0 + _random.nextDouble() * 38.0) * fatigueMultiplier;
        _aiTargetOffset = sign * magnitude;
        break;

      case AiDifficulty.medium:
        // Medium: moderate error margin (0 to ±28 base, expanding up to ±45 with fatigue)
        final double sign = _random.nextBool() ? 1.0 : -1.0;
        final double magnitude =
            (_random.nextDouble() * 28.0) * fatigueMultiplier;
        _aiTargetOffset = sign * magnitude;
        break;

      case AiDifficulty.hard:
        // Hard: sharp tracking (0 to ±10), with 30% chance of edge target (±16 to ±28)
        // Expanding up to ±38 with fatigue during high rallies (8+ hits)
        final double sign = _random.nextBool() ? 1.0 : -1.0;
        final bool edgeAttempt = _random.nextDouble() < 0.32;
        final double base = edgeAttempt
            ? (16.0 + _random.nextDouble() * 12.0)
            : (_random.nextDouble() * 10.0);
        _aiTargetOffset = sign * base * fatigueMultiplier;
        break;
    }
  }

  void _resetBall(double direction) {
    _ballX = _arenaW / 2;
    _ballY = _arenaH / 2;
    _vx = (_random.nextBool() ? 1 : -1) * 2.6;
    _vy = direction * 4.0;
    _ballTrail.clear();
    _consecutiveHits = 0;
    if (direction < 0) {
      _generateAiOffset();
    } else {
      _aiTargetOffset = 0.0;
    }
  }

  void _saveGame() {
    if (_saved) return;
    _saved = true;

    final DateTime now = DateTime.now();
    final Duration elapsed = _gameStartTime != null
        ? now.difference(_gameStartTime!)
        : Duration.zero;
    final String durationStr = MatchRecord.formatDuration(elapsed);

    final String result = widget.mode == GameMode.solo
        ? '$_score'
        : '$_topScore–$_bottomScore';

    widget.onComplete(
      MatchRecord(
        mode: widget.mode,
        difficulty: widget.mode == GameMode.vsAi ? widget.aiDifficulty : null,
        score: result,
        date: MatchRecord.formatShortDate(now),
        duration: durationStr,
        maxRally: _maxRally,
        timestamp: now.millisecondsSinceEpoch,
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
      _consecutiveHits = 0;
      _maxRally = 0;
      _gameStartTime = null;
      _gameOver = false;
      _started = false;
      _paused = false;
      _saved = false;
      _p1 = 147;
      _p2 = 147;
      _p1PointerId = null;
      _p2PointerId = null;
      _lastTick = null;
      _ballTrail.clear();
      _particles.clear();
      _shakeIntensity = 0.0;
      _speedUpFlashOpacity = 0.0;
      _lastPaddleColor =
          widget.mode == GameMode.duo ? AppColors.blue : AppColors.red;
      _resetBall(1);
    });
  }

  double _predictBallXAtY(double targetY) {
    double simX = _ballX;
    double simY = _ballY;
    double simVx = _vx;
    double simVy = _vy;

    if (simVy >= 0) {
      return _arenaW / 2;
    }

    const double minX = 15 + _ballRadius;
    const double maxX = _arenaW - 15 - _ballRadius;
    int stepCount = 0;

    while (simY > targetY && stepCount < 600) {
      stepCount++;
      simX += simVx * 1.5;
      simY += simVy * 1.5;
      if (simX <= minX) {
        simX = minX;
        simVx = -simVx;
      } else if (simX >= maxX) {
        simX = maxX;
        simVx = -simVx;
      }
    }
    return simX;
  }

  void _updateAi(double dt) {
    final double maxPaddleX = _arenaW - _basePaddleW - 18.0;
    const double minPaddleX = 18.0;
    const double centerOffset = _basePaddleW / 2;
    const double idleCenterX = (_arenaW - _basePaddleW) / 2; // 147.0

    // Fatigue factor: scales above 7 consecutive hits (rallies of 8+)
    final double fatigue =
        math.max(0.0, (_consecutiveHits - 7) * 0.06).clamp(0.0, 0.35);

    double targetX = idleCenterX;
    double maxSpeed = 3.0 * dt;
    double deadzone = 8.0;
    bool shouldTrackBall = false;

    if (_vy < 0) {
      // Ball is traveling upward toward the AI paddle
      switch (widget.aiDifficulty) {
        case AiDifficulty.easy:
          // Reaction Delay: Reacts only after ball passes the center line (50% height)
          final double reactionY = _arenaH * (0.50 - fatigue * 0.08);
          if (_ballY <= reactionY) {
            shouldTrackBall = true;
            // Tracks current ball X with large target offset, without predicting wall bounces
            targetX = _ballX - centerOffset + _aiTargetOffset;
            // Slow max speed cap so fast angled shots easily beat it
            maxSpeed = (3.0 - fatigue * 0.5).clamp(2.2, 3.0) * dt;
            deadzone = 12.0; // Broad deadzone avoids micro-pixel jitter
          }
          break;

        case AiDifficulty.medium:
          // Reacts slightly before center line (~64% height)
          final double reactionY = _arenaH * (0.64 - fatigue * 0.10);
          if (_ballY <= reactionY) {
            shouldTrackBall = true;
            // Moderate tracking with basic lead, but no wall bounce prediction
            targetX = (_ballX + _vx * 5.0) - centerOffset + _aiTargetOffset;
            // Moderate max speed cap: beatable with sharp angled shots or speed scaling
            maxSpeed = (4.8 - fatigue * 0.8).clamp(3.8, 4.8) * dt;
            deadzone = 6.0;
          }
          break;

        case AiDifficulty.hard:
          // Early reaction (~86% height)
          final double reactionY = _arenaH * (0.86 - fatigue * 0.12);
          if (_ballY <= reactionY) {
            shouldTrackBall = true;
            // Predicts wall bounces accurately
            final double predictedX = _predictBallXAtY(_topPaddleY);
            targetX = predictedX - centerOffset + _aiTargetOffset;
            // Fast speed cap, but strictly capped below ball speed on sharp angles
            // and reduced by fatigue so sharp bank shots and long rallies can beat it
            maxSpeed = (6.6 - fatigue * 1.0).clamp(5.2, 6.6) * dt;
            deadzone = 2.5;
          }
          break;
      }
    }

    if (!shouldTrackBall) {
      // Ball is moving away toward player, or hasn't crossed the reaction threshold yet.
      // AI gently recenters toward the middle of the court.
      targetX = idleCenterX;
      switch (widget.aiDifficulty) {
        case AiDifficulty.easy:
          maxSpeed = 1.4 * dt;
          deadzone = 10.0;
          break;
        case AiDifficulty.medium:
          maxSpeed = 2.2 * dt;
          deadzone = 6.0;
          break;
        case AiDifficulty.hard:
          maxSpeed = 3.2 * dt;
          deadzone = 3.0;
          break;
      }
    }

    targetX = targetX.clamp(minPaddleX, maxPaddleX);
    final double diff = targetX - _p1;
    if (diff.abs() > deadzone) {
      final double step = math.min(maxSpeed, diff.abs());
      _p1 += (diff > 0 ? 1 : -1) * step;
    }
    _p1 = _p1.clamp(minPaddleX, maxPaddleX);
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

    // Decay juice effects
    if (_shakeIntensity > 0) {
      _shakeIntensity = math.max(0.0, _shakeIntensity - 0.24 * dt);
    }
    if (_speedUpFlashOpacity > 0) {
      _speedUpFlashOpacity = math.max(0.0, _speedUpFlashOpacity - 0.035 * dt);
    }

    // Update particles
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= 0.045 * dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      }
    }

    // Keyboard support (fallback/desktop)
    final double move = 7.0 * dt;
    final double p2Width = _currentPaddleW;
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowLeft)) _p2 -= move;
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowRight)) _p2 += move;

    if (widget.mode == GameMode.duo) {
      if (_pressedKeys.contains(LogicalKeyboardKey.keyA)) _p1 -= move;
      if (_pressedKeys.contains(LogicalKeyboardKey.keyD)) _p1 += move;
      _p1 = _p1.clamp(18.0, _arenaW - _basePaddleW - 18.0);
    } else if (widget.mode == GameMode.vsAi) {
      _updateAi(dt);
    }

    _p2 = _p2.clamp(18.0, _arenaW - p2Width - 18.0);

    // Ball movement & trail sampling
    _ballTrail.add(Offset(_ballX, _ballY));
    if (_ballTrail.length > 8) {
      _ballTrail.removeAt(0);
    }

    _ballX += _vx * dt;
    _ballY += _vy * dt;

    // Wall bounces (left & right)
    if (_ballX <= 15 + _ballRadius) {
      _vx = _vx.abs();
      _ballX = 15 + _ballRadius;
      _spawnSparks(_ballX, _ballY, _lastPaddleColor, count: 8, direction: 1.0);
      _triggerShake(2.5);
      _feedback(wallBounce: true);
    } else if (_ballX >= _arenaW - 15 - _ballRadius) {
      _vx = -_vx.abs();
      _ballX = _arenaW - 15 - _ballRadius;
      _spawnSparks(_ballX, _ballY, _lastPaddleColor, count: 8, direction: -1.0);
      _triggerShake(2.5);
      _feedback(wallBounce: true);
    }

    if (widget.mode == GameMode.solo) {
      // Top wall bounce
      if (_ballY <= 22 + _ballRadius) {
        _vy = _vy.abs();
        _ballY = 22 + _ballRadius;
        _spawnSparks(_ballX, _ballY, AppColors.red,
            count: 10, isVertical: true, direction: 1.0);
        _triggerShake(3.0);
        _feedback(wallBounce: true);
      }

      // Solo paddle collision
      final bool hitBottom = _vy > 0 &&
          _ballY + _ballRadius >= _soloPaddleY &&
          _ballY - _ballRadius <= _soloPaddleY + 15 &&
          _ballX >= _p2 &&
          _ballX <= _p2 + p2Width;

      if (hitBottom) {
        _ballY = _soloPaddleY - _ballRadius;
        _consecutiveHits += 1;
        _maxRally = math.max(_maxRally, _consecutiveHits);
        _score += 1;

        // Speed scaling every 5 hits
        if (_consecutiveHits % 5 == 0) {
          _vy = -math.min(_vy.abs() * 1.08 + 0.15, 11.5);
          _vx *= 1.06;
          _speedUpFlashOpacity = 1.0;
          _triggerShake(5.0);
        } else {
          _vy = -math.min(_vy.abs() + 0.13, 10.5);
          _triggerShake(3.5);
        }

        _vx += ((_ballX - (_p2 + p2Width / 2)) / (p2Width / 2)) * 1.3;
        _lastPaddleColor = AppColors.red;
        _spawnSparks(_ballX, _soloPaddleY, AppColors.red,
            count: 14, isVertical: true, direction: -1.0);
        _feedback(impact: true);
      }

      if (_ballY > _arenaH + _ballRadius) {
        _gameOver = true;
        _triggerShake(9.0);
        _feedback(pointScored: true);
        _saveGame();
      }
    } else {
      // Duo or VS AI mode
      final Color p1Color =
          widget.mode == GameMode.vsAi ? AppColors.purple : AppColors.red;
      final Color p2Color = AppColors.blue;

      final bool hitTop = _vy < 0 &&
          _ballY - _ballRadius <= _topPaddleY + _paddleH &&
          _ballY + _ballRadius >= _topPaddleY &&
          _ballX >= _p1 &&
          _ballX <= _p1 + _basePaddleW;

      final bool hitBottom = _vy > 0 &&
          _ballY + _ballRadius >= _bottomPaddleY &&
          _ballY - _ballRadius <= _bottomPaddleY + _paddleH &&
          _ballX >= _p2 &&
          _ballX <= _p2 + _basePaddleW;

      if (hitTop) {
        _ballY = _topPaddleY + _paddleH + _ballRadius;
        _consecutiveHits += 1;
        _maxRally = math.max(_maxRally, _consecutiveHits);
        _vy = math.min(_vy.abs() + 0.12, 9.5);
        _vx +=
            ((_ballX - (_p1 + _basePaddleW / 2)) / (_basePaddleW / 2)) * 1.15;
        _lastPaddleColor = p1Color;
        _spawnSparks(_ballX, _topPaddleY + _paddleH, p1Color,
            count: 14, isVertical: true, direction: 1.0);
        _triggerShake(3.5);
        _feedback(impact: true);
      } else if (hitBottom) {
        _ballY = _bottomPaddleY - _ballRadius;
        _consecutiveHits += 1;
        _maxRally = math.max(_maxRally, _consecutiveHits);
        _vy = -math.min(_vy.abs() + 0.12, 9.5);
        _vx +=
            ((_ballX - (_p2 + _basePaddleW / 2)) / (_basePaddleW / 2)) * 1.15;
        _lastPaddleColor = p2Color;
        _spawnSparks(_ballX, _bottomPaddleY, p2Color,
            count: 14, isVertical: true, direction: -1.0);
        _triggerShake(3.5);
        _feedback(impact: true);
        if (widget.mode == GameMode.vsAi) {
          _generateAiOffset();
        }
      }

      // Point scored
      if (_ballY < -_ballRadius) {
        _bottomScore += 1;
        _triggerShake(8.0);
        _feedback(pointScored: true);
        if (_bottomScore >= _duelWinningScore ||
            _topScore >= _duelWinningScore) {
          _gameOver = true;
          _saveGame();
        } else {
          _resetBall(-1);
        }
      } else if (_ballY > _arenaH + _ballRadius) {
        _topScore += 1;
        _triggerShake(8.0);
        _feedback(pointScored: true);
        if (_bottomScore >= _duelWinningScore ||
            _topScore >= _duelWinningScore) {
          _gameOver = true;
          _saveGame();
        } else {
          _resetBall(1);
        }
      }
    }

    setState(() {});
  }

  // Mobile multi-touch input tracking with clean split-screen zones
  void _handlePointerDown(PointerDownEvent event) {
    if (_paused || _gameOver) return;
    final double x = event.localPosition.dx;
    final double y = event.localPosition.dy;

    setState(() {
      _started = true;
      _gameStartTime ??= DateTime.now();

      if (widget.mode == GameMode.duo) {
        if (y < _arenaH / 2) {
          _p1PointerId = event.pointer;
          _p1 = (x - _basePaddleW / 2)
              .clamp(18.0, _arenaW - _basePaddleW - 18.0);
        } else {
          _p2PointerId = event.pointer;
          _p2 = (x - _basePaddleW / 2)
              .clamp(18.0, _arenaW - _basePaddleW - 18.0);
        }
      } else {
        _p2PointerId = event.pointer;
        final double p2W = _currentPaddleW;
        _p2 = (x - p2W / 2).clamp(18.0, _arenaW - p2W - 18.0);
      }
    });
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_paused || _gameOver) return;
    final double x = event.localPosition.dx;

    setState(() {
      if (widget.mode == GameMode.duo) {
        if (event.pointer == _p1PointerId) {
          _p1 = (x - _basePaddleW / 2)
              .clamp(18.0, _arenaW - _basePaddleW - 18.0);
        } else if (event.pointer == _p2PointerId) {
          _p2 = (x - _basePaddleW / 2)
              .clamp(18.0, _arenaW - _basePaddleW - 18.0);
        } else {
          // If unmapped, route by zone
          if (event.localPosition.dy < _arenaH / 2) {
            _p1PointerId ??= event.pointer;
            _p1 = (x - _basePaddleW / 2)
                .clamp(18.0, _arenaW - _basePaddleW - 18.0);
          } else {
            _p2PointerId ??= event.pointer;
            _p2 = (x - _basePaddleW / 2)
                .clamp(18.0, _arenaW - _basePaddleW - 18.0);
          }
        }
      } else {
        final double p2W = _currentPaddleW;
        _p2 = (x - p2W / 2).clamp(18.0, _arenaW - p2W - 18.0);
      }
    });
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer == _p1PointerId) _p1PointerId = null;
    if (event.pointer == _p2PointerId) _p2PointerId = null;
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer == _p1PointerId) _p1PointerId = null;
    if (event.pointer == _p2PointerId) _p2PointerId = null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      _pressedKeys.add(event.logicalKey);
      if (event.logicalKey == LogicalKeyboardKey.space && !_started) {
        setState(() {
          _started = true;
          _gameStartTime ??= DateTime.now();
        });
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape &&
          _started &&
          !_gameOver) {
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
    final bool isDuo = widget.mode == GameMode.duo;
    final bool isVsAi = widget.mode == GameMode.vsAi;
    final double p2W = _currentPaddleW;

    final double shakeX = _shakeIntensity > 0
        ? (_random.nextDouble() * 2 - 1) * _shakeIntensity
        : 0.0;
    final double shakeY = _shakeIntensity > 0
        ? (_random.nextDouble() * 2 - 1) * _shakeIntensity
        : 0.0;

    final String modeTitle = switch (widget.mode) {
      GameMode.solo => 'SOLO RUN',
      GameMode.duo => 'LOCAL DUEL',
      GameMode.vsAi => 'VS AI · ${widget.aiDifficulty.label.toUpperCase()}',
    };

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
                  onPointerDown: _handlePointerDown,
                  onPointerMove: _handlePointerMove,
                  onPointerUp: _handlePointerUp,
                  onPointerCancel: _handlePointerCancel,
                  child: Transform.translate(
                    offset: Offset(shakeX, shakeY),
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

                          // Background "SPEED UP!" flash text
                          if (_speedUpFlashOpacity > 0.01)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Center(
                                  child: Opacity(
                                    opacity:
                                        _speedUpFlashOpacity.clamp(0.0, 1.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'SPEED UP!',
                                          style: AppTheme.display(
                                            fontSize: 34,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.red
                                                .withValues(alpha: 0.5),
                                            letterSpacing: 3.0,
                                          ),
                                        ),
                                        Text(
                                          'x$_consecutiveHits STREAK',
                                          style: AppTheme.display(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.amber
                                                .withValues(alpha: 0.6),
                                            letterSpacing: 2.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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

                          // Subtle touch-zone cues for 2P Local Duel (fading out once gameplay begins)
                          if (isDuo) ...[
                            Positioned(
                              top: 175,
                              left: 0,
                              right: 0,
                              child: IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: _started ? 0.0 : 0.85,
                                  duration: const Duration(milliseconds: 300),
                                  child: Center(
                                    child: Transform.rotate(
                                      angle: math.pi,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xCC0E1322),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: AppColors.red
                                                .withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.touch_app_rounded,
                                              size: 14,
                                              color: AppColors.red,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'P1 ZONE · SLIDE TO MOVE',
                                              style: AppTheme.display(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.red,
                                                letterSpacing: 1.2,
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
                            Positioned(
                              bottom: 175,
                              left: 0,
                              right: 0,
                              child: IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: _started ? 0.0 : 0.85,
                                  duration: const Duration(milliseconds: 300),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xCC0E1322),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppColors.blue
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.touch_app_rounded,
                                            size: 14,
                                            color: AppColors.blue,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'P2 ZONE · SLIDE TO MOVE',
                                            style: AppTheme.display(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.blue,
                                              letterSpacing: 1.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          // HUDs
                          if (isSolo) ...[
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
                            ),
                            // Solo streak indicator
                            if (_consecutiveHits >= 3)
                              Positioned(
                                top: 88,
                                left: 27,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC0F1422),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _consecutiveHits >= 10
                                          ? AppColors.amber
                                          : AppColors.red.withValues(alpha: 0.6),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (_consecutiveHits >= 10
                                                ? AppColors.amber
                                                : AppColors.red)
                                            .withValues(alpha: 0.3),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_fire_department_rounded,
                                        size: 14,
                                        color: _consecutiveHits >= 10
                                            ? AppColors.amber
                                            : AppColors.red,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'x$_consecutiveHits STREAK',
                                        style: AppTheme.display(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ] else ...[
                            // Duo or VS AI HUD: P1 score rotated 180° in Local Duel for the facing player
                            Positioned(
                              top: 108,
                              right: 26,
                              child: isDuo
                                  ? Transform.rotate(
                                      angle: math.pi,
                                      child: _ScoreBadge(
                                        label: 'P1',
                                        value: '$_topScore',
                                        accent: AppColors.red,
                                        minWidth: 60,
                                        height: 43,
                                        fontSize: 22,
                                      ),
                                    )
                                  : _ScoreBadge(
                                      label: isVsAi ? 'AI' : 'P1',
                                      value: '$_topScore',
                                      accent: isVsAi
                                          ? AppColors.purple
                                          : AppColors.red,
                                      minWidth: 60,
                                      height: 43,
                                      fontSize: 22,
                                    ),
                            ),
                            Positioned(
                              bottom: 48,
                              right: 26,
                              child: _ScoreBadge(
                                label: isVsAi ? 'YOU' : 'P2',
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
                                      isVsAi
                                          ? 'VS AI (${widget.aiDifficulty.label.toUpperCase()})'
                                          : 'DUEL',
                                      style: AppTheme.display(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w600,
                                        color: isVsAi
                                            ? AppColors.purple
                                            : const Color(0xFF59647E),
                                        letterSpacing: 1.28,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Top paddle (P1 or AI)
                            Positioned(
                              left: _p1,
                              top: _topPaddleY,
                              child: _Paddle(
                                width: _basePaddleW,
                                color:
                                    isVsAi ? AppColors.purple : AppColors.red,
                              ),
                            ),
                          ],

                          // Motion trail behind ball
                          CustomPaint(
                            size: const Size(_arenaW, _arenaH),
                            painter: _BallTrailPainter(
                              trail: _ballTrail,
                              ballRadius: _ballRadius,
                              color: _lastPaddleColor,
                            ),
                          ),

                          // Impact particles
                          CustomPaint(
                            size: const Size(_arenaW, _arenaH),
                            painter: _ParticlePainter(particles: _particles),
                          ),

                          // Live ball with tinted dynamic glow
                          Positioned(
                            left: _ballX - _ballRadius,
                            top: _ballY - _ballRadius,
                            child: Container(
                              width: _ballRadius * 2,
                              height: _ballRadius * 2,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _lastPaddleColor,
                                    blurRadius: 18,
                                    spreadRadius: 1.5,
                                  ),
                                  BoxShadow(
                                    color: _lastPaddleColor
                                        .withValues(alpha: 0.5),
                                    blurRadius: 36,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Bottom paddle (Solo or Duo/AI P2)
                          Positioned(
                            left: _p2,
                            top: isSolo ? _soloPaddleY : _bottomPaddleY,
                            child: _Paddle(
                              width: p2W,
                              color: isSolo ? AppColors.red : AppColors.blue,
                            ),
                          ),

                          // Overlays
                          if (!_started)
                            _GameOverlay(
                              eyebrow: 'READY?',
                              title: isSolo
                                  ? 'KEEP IT ALIVE'
                                  : (isVsAi
                                      ? 'BEAT THE BOT (${widget.aiDifficulty.label.toUpperCase()})'
                                      : 'FIRST TO DOMINATE'),
                              primaryLabel: 'TOUCH TO SERVE',
                              onPrimary: () => setState(() {
                                _started = true;
                                _gameStartTime ??= DateTime.now();
                              }),
                              hint: isSolo
                                  ? 'SLIDE TO MOVE'
                                  : (isVsAi
                                      ? 'SLIDE TO DEFEND · FIRST TO 5 WINS'
                                      : 'TOP HALF: P1 · BOTTOM HALF: P2'),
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
                              eyebrow: isSolo
                                  ? 'RUN COMPLETE'
                                  : (_bottomScore > _topScore
                                      ? 'VICTORY'
                                      : (_bottomScore == _topScore
                                          ? 'DRAW'
                                          : 'DEFEAT')),
                              title: isSolo
                                  ? 'GAME OVER'
                                  : (isVsAi
                                      ? (_bottomScore > _topScore
                                          ? 'YOU WIN!'
                                          : 'AI WINS')
                                      : (_bottomScore > _topScore
                                          ? 'P2 WINS!'
                                          : 'P1 WINS!')),
                              bigScore: isSolo
                                  ? '$_score'
                                  : '$_topScore–$_bottomScore',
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

                          // Header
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ArenaIconButton(
                                    icon: Icons.chevron_left_rounded,
                                    tooltip: 'Back home',
                                    onPressed: _exit,
                                  ),
                                  Text(
                                    modeTitle,
                                    style: AppTheme.display(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.onToggleSound != null) ...[
                                        ArenaIconButton(
                                          icon: widget.soundEnabled
                                              ? Icons.volume_up_rounded
                                              : Icons.volume_off_rounded,
                                          tooltip: 'Toggle sound',
                                          onPressed: widget.onToggleSound!,
                                        ),
                                        const SizedBox(width: 8),
                                      ],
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
      ),
    );
  }
}

class _Paddle extends StatelessWidget {
  final double width;
  final Color color;

  const _Paddle({
    required this.width,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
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
          width: math.min(36, width * 0.4),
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

class _BallTrailPainter extends CustomPainter {
  final List<Offset> trail;
  final double ballRadius;
  final Color color;

  const _BallTrailPainter({
    required this.trail,
    required this.ballRadius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (trail.isEmpty) return;
    final int count = trail.length;
    for (int i = 0; i < count; i++) {
      final double progress = (i + 1) / count;
      final double radius = ballRadius * (0.3 + 0.6 * progress);
      final double opacity = 0.45 * math.pow(progress, 2.0);

      final Paint glowPaint = Paint()
        ..color = color.withValues(alpha: opacity * 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(trail[i], radius * 1.4, glowPaint);

      final Paint corePaint = Paint()..color = color.withValues(alpha: opacity);
      canvas.drawCircle(trail[i], radius, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BallTrailPainter oldDelegate) => true;
}

class _ParticlePainter extends CustomPainter {
  final List<_ImpactParticle> particles;

  const _ParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final double alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      final Paint paint = Paint()
        ..color = p.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(p.x, p.y), p.size * alpha, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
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
