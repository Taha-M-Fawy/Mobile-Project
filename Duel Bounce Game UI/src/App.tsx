import { useCallback, useEffect, useRef, useState } from 'react'
import { audioEngine, type AudioContextStateLabel } from './audio/AudioEngine'

type Screen = 'home' | 'solo' | 'duo' | 'vs-ai' | 'history'
type Match = {
  mode: string
  score: string
  date: string
  duration?: string
  maxRally?: number
  timestamp?: number
}
type GameMode = 'solo' | 'duo' | 'vs-ai'
type AiDifficulty = 'easy' | 'medium' | 'hard'

const W = 390
const H = 844
const BALL = 9
const BASE_PADDLE_W = 96
const SOLO_PADDLE_Y = 772
const TOP_PADDLE_Y = 78
const BOTTOM_PADDLE_Y = 766
const DUEL_WINNING_SCORE = 5

const icons = {
  sound: (
    <>
      <path d="M5 10h3l4-3v10l-4-3H5z" />
      <path d="M15 9.5c1.4 1.4 1.4 3.6 0 5" />
    </>
  ),
  muted: (
    <>
      <path d="M5 10h3l4-3v10l-4-3H5z" />
      <path d="m15 10 4 4m0-4-4 4" />
    </>
  ),
  trophy: (
    <>
      <path d="M8 5h8v4a4 4 0 0 1-8 0zM10 17h4M12 13v4M9 20h6" />
      <path d="M8 7H5v1a3 3 0 0 0 3 3m8-4h3v1a3 3 0 0 1-3 3" />
    </>
  ),
  back: <path d="m14.5 5-7 7 7 7" />,
  pause: (
    <>
      <path d="M8 7v10M16 7v10" />
    </>
  ),
  play: <polygon points="7 6 18 12 7 18 7 6" fill="currentColor" stroke="none" />,
  bot: (
    <>
      <rect x="4" y="8" width="16" height="12" rx="3" />
      <path d="M12 4v4M9 13v.01M15 13v.01M2 14h2M20 14h2" />
    </>
  ),
}

function Icon({ children }: { children: React.ReactNode }) {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      {children}
    </svg>
  )
}

function vibrate(pattern: number | number[]) {
  try {
    if (typeof navigator !== 'undefined' && navigator.vibrate) {
      navigator.vibrate(pattern)
    }
  } catch {
    // Haptics fallback
  }
}

declare global {
  interface Window {
    webkitAudioContext: typeof AudioContext
  }
}

function useStoredMatches() {
  const [matches, setMatches] = useState<Match[]>(() => {
    try {
      const raw = localStorage.getItem('duel-bounce-matches')
      const parsed: Match[] = raw ? JSON.parse(raw) : []
      return parsed.sort((a, b) => (b.timestamp || 0) - (a.timestamp || 0))
    } catch {
      return []
    }
  })

  const addMatch = useCallback((match: Match) => {
    setMatches((current) => {
      const updated = [match, ...current]
      updated.sort((a, b) => (b.timestamp || 0) - (a.timestamp || 0))
      const next = updated.slice(0, 20)
      try {
        localStorage.setItem('duel-bounce-matches', JSON.stringify(next))
      } catch {
        // Storage fallback
      }
      return next
    })
  }, [])

  return { matches, addMatch }
}

function ArenaEmblem() {
  return (
    <div className="arena-emblem" aria-hidden="true">
      <span className="emblem-paddle emblem-paddle--red" />
      <span className="emblem-trail trail-1" />
      <span className="emblem-trail trail-2" />
      <span className="emblem-trail trail-3" />
      <span className="emblem-ball" />
      <span className="emblem-paddle emblem-paddle--blue" />
    </div>
  )
}

function AudioStatusBadge() {
  const [status, setStatus] = useState<AudioContextStateLabel>(() => audioEngine.getAudioStatus())

  useEffect(() => {
    return audioEngine.subscribeStatus(setStatus)
  }, [])

  const label =
    status === 'RUNNING'
      ? 'AUDIO: ON (RUNNING)'
      : status === 'SUSPENDED'
        ? 'AUDIO: SUSPENDED'
        : status === 'MUTED'
          ? 'AUDIO: MUTED'
          : 'AUDIO: READY'

  const mod = status.toLowerCase()

  return <span className={`audio-status-pill audio-status-pill--${mod}`}>{label}</span>
}

function ArcadeButton({
  mode,
  difficulty,
  onClick,
}: {
  mode: GameMode
  difficulty?: AiDifficulty
  onClick: () => void
}) {
  const isSolo = mode === 'solo'
  const isDuo = mode === 'duo'

  const title = isSolo ? 'PLAY SOLO' : isDuo ? 'PLAY DUO' : 'PLAY VS AI'
  const subtitle = isSolo
    ? 'Endless high-score run'
    : isDuo
      ? '2P local split-screen'
      : `VS Smart Bot · ${(difficulty || 'medium').toUpperCase()}`

  const handleAction = (e: React.MouseEvent | React.TouchEvent) => {
    e.stopPropagation()
    audioEngine.forceUnlockAndTestTone(true)
    onClick()
  }

  return (
    <button
      className={`play-button play-button--${mode}`}
      onClick={handleAction}
      onTouchEnd={handleAction}
      type="button"
    >
      <span className="play-copy">
        <strong>{title}</strong>
        <small>{subtitle}</small>
      </span>
      <span className="play-icon" aria-hidden="true">
        {isSolo && (
          <svg viewBox="0 0 24 24" fill="currentColor">
            <path d="m9 7 7 5-7 5z" />
          </svg>
        )}
        {isDuo && (
          <svg viewBox="0 0 24 24" fill="currentColor">
            <circle cx="8" cy="9" r="2.5" />
            <circle cx="16" cy="9" r="2.5" />
            <path d="M4.5 17c.5-2.2 1.7-3.3 3.5-3.3s3 1.1 3.5 3.3m1-1.2c.6-1.4 1.7-2.1 3.5-2.1s3 1.1 3.5 3.3" />
          </svg>
        )}
        {mode === 'vs-ai' && <Icon>{icons.bot}</Icon>}
      </span>
    </button>
  )
}

function Home({
  best,
  sound,
  difficulty,
  onDifficultyChange,
  onSound,
  onHistory,
  onPlay,
}: {
  best: number
  sound: boolean
  difficulty: AiDifficulty
  onDifficultyChange: (d: AiDifficulty) => void
  onSound: () => void
  onHistory: () => void
  onPlay: (mode: GameMode) => void
}) {
  const handleToggleSound = (e?: React.MouseEvent | React.TouchEvent) => {
    if (e) e.stopPropagation()
    audioEngine.forceUnlockAndTestTone(true)
    onSound()
  }

  return (
    <div className="screen home">
      <div className="technical-grid" />
      <header className="utility-bar">
        <span className="mode-badge">
          <b />
          01 · HOME
        </span>
        <div className="utility-actions">
          <AudioStatusBadge />
          <button
            className="icon-button"
            onClick={handleToggleSound}
            onTouchEnd={handleToggleSound}
            aria-label="Toggle sound"
          >
            <Icon>{sound ? icons.sound : icons.muted}</Icon>
          </button>
          <button className="icon-button" onClick={onHistory} aria-label="Open match history">
            <Icon>{icons.trophy}</Icon>
          </button>
        </div>
      </header>

      <main className="home-content">
        <ArenaEmblem />
        <div className="title-block">
          <span>ARCADE PADDLE ARENA</span>
          <h1>
            <b>DUEL</b>
            <b>BOUNCE</b>
          </h1>
          <p>Fast reflexes. Zero mercy.</p>
        </div>

        <div className="play-actions">
          <ArcadeButton mode="solo" onClick={() => onPlay('solo')} />
          <ArcadeButton mode="duo" onClick={() => onPlay('duo')} />
          <ArcadeButton mode="vs-ai" difficulty={difficulty} onClick={() => onPlay('vs-ai')} />
          <div className="difficulty-selector">
            {(['easy', 'medium', 'hard'] as const).map((diff) => (
              <button
                key={diff}
                className={`difficulty-pill ${difficulty === diff ? 'active' : ''}`}
                onClick={() => onDifficultyChange(diff)}
                type="button"
              >
                {diff.toUpperCase()}
              </button>
            ))}
          </div>
        </div>

        <div className="stats-card">
          <div className="best-score">
            <span className="trophy-mark">
              <Icon>{icons.trophy}</Icon>
            </span>
            <span>
              <small>BEST SCORE</small>
              <strong>{best}</strong>
            </span>
          </div>
          <button onClick={onHistory}>
            MATCH HISTORY <b>›</b>
          </button>
        </div>
      </main>

      <footer className="home-footer">
        <span />
        <p>READY PLAYER?</p>
        <span />
      </footer>
    </div>
  )
}

interface Spark {
  id: number
  x: number
  y: number
  vx: number
  vy: number
  life: number
  maxLife: number
  size: number
  color: string
}

function formatDuration(ms: number) {
  const totalSeconds = Math.floor(ms / 1000)
  const minutes = Math.floor(totalSeconds / 60)
  const seconds = totalSeconds % 60
  return `${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`
}

function Game({
  mode,
  difficulty,
  sound,
  onToggleSound,
  onExit,
  onComplete,
}: {
  mode: GameMode
  difficulty: AiDifficulty
  sound: boolean
  onToggleSound: () => void
  onExit: () => void
  onComplete: (match: Match) => void
}) {
  const isSolo = mode === 'solo'
  const isVsAi = mode === 'vs-ai'
  const isDuo = mode === 'duo'

  const [score, setScore] = useState(0)
  const [duoScore, setDuoScore] = useState([0, 0])
  const [streak, setStreak] = useState(0)
  const [speedUpFlash, setSpeedUpFlash] = useState(0)
  const [paused, setPaused] = useState(false)
  const [started, setStarted] = useState(false)
  const [gameOver, setGameOver] = useState(false)
  const [render, setRender] = useState({ x: W / 2, y: H / 2, p1: 147, p2: 147 })
  const [lastPaddleColor, setLastPaddleColor] = useState(isSolo ? '#ff3b5c' : '#2e9bff')
  const [trail, setTrail] = useState<Array<{ x: number; y: number }>>([])
  const [sparks, setSparks] = useState<Spark[]>([])
  const [shake, setShake] = useState({ x: 0, y: 0 })

  const gameStartTime = useRef<number | null>(null)
  const maxRally = useRef<number>(0)
  const p1TouchId = useRef<number | null>(null)
  const p2TouchId = useRef<number | null>(null)

  const data = useRef({
    x: W / 2,
    y: H / 2,
    vx: 2.6,
    vy: 4.1,
    p1: 147,
    p2: 147,
    streak: 0,
    shakeAmount: 0,
    aiTargetOffset: 0,
    lastPaddleColor: isSolo ? '#ff3b5c' : '#2e9bff',
  })
  const sparksRef = useRef<Spark[]>([])
  const sparkIdCounter = useRef(0)
  const keys = useRef(new Set<string>())
  const saved = useRef(false)

  const triggerShake = (amount: number) => {
    data.current.shakeAmount = Math.max(data.current.shakeAmount, amount)
  }

  const triggerSparks = (x: number, y: number, color: string, count = 12) => {
    const next: Spark[] = []
    for (let i = 0; i < count; i++) {
      const angle = Math.random() * Math.PI * 2
      const speed = Math.random() * 4 + 1.5
      const life = Math.random() * 0.35 + 0.2
      next.push({
        id: sparkIdCounter.current++,
        x,
        y,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed,
        life,
        maxLife: life,
        size: Math.random() * 2.5 + 2,
        color: i % 2 === 0 ? color : (i % 3 === 0 ? '#ffffff' : '#ffb800'),
      })
    }
    sparksRef.current = [...sparksRef.current, ...next]
  }

  const generateAiOffset = useCallback(() => {
    if (mode !== 'vs-ai') return
    const fatigue = Math.min(0.6, Math.max(0, (data.current.streak - 7) * 0.08))
    const fatigueMultiplier = 1.0 + fatigue
    const sign = Math.random() > 0.5 ? 1 : -1

    if (difficulty === 'easy') {
      const magnitude = (20 + Math.random() * 38) * fatigueMultiplier
      data.current.aiTargetOffset = sign * magnitude
    } else if (difficulty === 'medium') {
      const magnitude = Math.random() * 28 * fatigueMultiplier
      data.current.aiTargetOffset = sign * magnitude
    } else {
      const edgeAttempt = Math.random() < 0.32
      const base = edgeAttempt ? 16 + Math.random() * 12 : Math.random() * 10
      data.current.aiTargetOffset = sign * base * fatigueMultiplier
    }
  }, [difficulty, mode])

  const resetBall = useCallback(
    (direction = 1) => {
      data.current.x = W / 2
      data.current.y = H / 2
      data.current.vx = (Math.random() > 0.5 ? 1 : -1) * 2.6
      data.current.vy = direction * 4
      data.current.streak = 0
      setStreak(0)
      if (direction < 0) {
        generateAiOffset()
      } else {
        data.current.aiTargetOffset = 0
      }
    },
    [generateAiOffset]
  )

  const saveGame = useCallback(() => {
    if (saved.current) return
    saved.current = true
    let result = ''
    let modeLabel = 'Solo'
    if (mode === 'solo') {
      result = `${score}`
      modeLabel = 'Solo'
    } else if (mode === 'vs-ai') {
      result = `${duoScore[0]}–${duoScore[1]}`
      modeLabel = `VS AI • ${difficulty.charAt(0).toUpperCase() + difficulty.slice(1)}`
    } else {
      result = `${duoScore[0]}–${duoScore[1]}`
      modeLabel = 'Duo'
    }

    const elapsed = gameStartTime.current ? Date.now() - gameStartTime.current : 0
    const duration = formatDuration(elapsed)

    onComplete({
      mode: modeLabel,
      score: result,
      date: new Date().toLocaleDateString('en-US', { month: 'short', day: 'numeric' }).toUpperCase(),
      duration,
      maxRally: maxRally.current,
      timestamp: Date.now(),
    })
  }, [difficulty, duoScore, mode, onComplete, score])

  const exit = () => {
    if (started) saveGame()
    audioEngine.stopMusic()
    onExit()
  }

  const restart = () => {
    setScore(0)
    setDuoScore([0, 0])
    setStreak(0)
    maxRally.current = 0
    gameStartTime.current = null
    setSpeedUpFlash(0)
    setGameOver(false)
    setStarted(false)
    saved.current = false
    data.current.p1 = 147
    data.current.p2 = 147
    data.current.streak = 0
    data.current.shakeAmount = 0
    p1TouchId.current = null
    p2TouchId.current = null
    resetBall()
    setRender({ ...data.current })
    sparksRef.current = []
    setSparks([])
    audioEngine.stopMusic()
    audioEngine.setRally(0)
  }

  // Background music ducking on pause/game-over and teardown
  useEffect(() => {
    if (!started || gameOver || paused) {
      audioEngine.duckMusic(true)
    } else {
      audioEngine.duckMusic(false)
    }
  }, [started, paused, gameOver])

  useEffect(() => {
    return () => {
      audioEngine.stopMusic()
    }
  }, [])

  useEffect(() => {
    const down = (event: KeyboardEvent) => {
      if (['ArrowLeft', 'ArrowRight', 'a', 'd'].includes(event.key)) event.preventDefault()
      keys.current.add(event.key.toLowerCase())
      if (event.code === 'Space') {
        if (!gameStartTime.current) gameStartTime.current = Date.now()
        setStarted(true)
        audioEngine.unlock()
        audioEngine.startMusic()
      }
      if (event.key === 'Escape' && !gameOver) setPaused((p) => !p)
    }
    const up = (event: KeyboardEvent) => keys.current.delete(event.key.toLowerCase())
    window.addEventListener('keydown', down)
    window.addEventListener('keyup', up)
    return () => {
      window.removeEventListener('keydown', down)
      window.removeEventListener('keyup', up)
    }
  }, [gameOver])

  const currentPaddleW = isSolo
    ? Math.max(64, Math.min(BASE_PADDLE_W, BASE_PADDLE_W - Math.floor(score / 6) * 4))
    : BASE_PADDLE_W

  useEffect(() => {
    if (!started || paused || gameOver) return
    let frame = 0
    let previous = performance.now()

    const predictBallX = (targetY: number) => {
      let simX = data.current.x
      let simY = data.current.y
      let simVx = data.current.vx
      const simVy = data.current.vy
      if (simVy >= 0) return W / 2
      let stepCount = 0
      while (simY > targetY && stepCount < 600) {
        stepCount++
        simX += simVx * 1.5
        simY += simVy * 1.5
        if (simX <= 15 + BALL) {
          simX = 15 + BALL
          simVx = -simVx
        } else if (simX >= W - 15 - BALL) {
          simX = W - 15 - BALL
          simVx = -simVx
        }
      }
      return simX
    }

    const loop = (now: number) => {
      const dt = Math.min((now - previous) / 16.67, 1.8)
      previous = now
      const d = data.current
      const move = 7 * dt
      const p2W = isSolo
        ? Math.max(64, Math.min(BASE_PADDLE_W, BASE_PADDLE_W - Math.floor(score / 6) * 4))
        : BASE_PADDLE_W

      // Screen shake decay
      if (d.shakeAmount > 0) {
        d.shakeAmount = Math.max(0, d.shakeAmount - 0.22 * dt)
        setShake({
          x: (Math.random() * 2 - 1) * d.shakeAmount,
          y: (Math.random() * 2 - 1) * d.shakeAmount,
        })
      } else {
        setShake({ x: 0, y: 0 })
      }

      // Speed up cue decay
      setSpeedUpFlash((f) => (f > 0.01 ? Math.max(0, f - 0.035 * dt) : 0))

      // Update particles
      for (let i = sparksRef.current.length - 1; i >= 0; i--) {
        const p = sparksRef.current[i]
        p.x += p.vx * dt
        p.y += p.vy * dt
        p.life -= 0.045 * dt
        if (p.life <= 0) sparksRef.current.splice(i, 1)
      }
      setSparks([...sparksRef.current])

      // Fallback keyboard controls
      if (keys.current.has('arrowleft')) d.p2 -= move
      if (keys.current.has('arrowright')) d.p2 += move

      if (mode === 'duo') {
        if (keys.current.has('a')) d.p1 -= move
        if (keys.current.has('d')) d.p1 += move
      } else if (mode === 'vs-ai') {
        // Tuned human-like AI controller
        const centerOffset = BASE_PADDLE_W / 2
        const idleCenterX = (W - BASE_PADDLE_W) / 2
        const fatigue = Math.min(0.35, Math.max(0, (d.streak - 7) * 0.06))

        let targetX = idleCenterX
        let maxSpeed = 3.0 * dt
        let deadzone = 8.0
        let shouldTrack = false

        if (d.vy < 0) {
          if (difficulty === 'easy') {
            // Reaction delay: only react after crossing center line
            const reactionY = H * (0.5 - fatigue * 0.08)
            if (d.y <= reactionY) {
              shouldTrack = true
              targetX = d.x - centerOffset + d.aiTargetOffset
              maxSpeed = Math.max(2.2, Math.min(3.0, 3.0 - fatigue * 0.5)) * dt
              deadzone = 12.0
            }
          } else if (difficulty === 'medium') {
            // Reaction threshold slightly before center line
            const reactionY = H * (0.64 - fatigue * 0.1)
            if (d.y <= reactionY) {
              shouldTrack = true
              targetX = d.x + d.vx * 5.0 - centerOffset + d.aiTargetOffset
              maxSpeed = Math.max(3.8, Math.min(4.8, 4.8 - fatigue * 0.8)) * dt
              deadzone = 6.0
            }
          } else {
            // Hard: early reaction, wall bounce prediction, capped speed
            const reactionY = H * (0.86 - fatigue * 0.12)
            if (d.y <= reactionY) {
              shouldTrack = true
              const predictedX = predictBallX(TOP_PADDLE_Y)
              targetX = predictedX - centerOffset + d.aiTargetOffset
              maxSpeed = Math.max(5.2, Math.min(6.6, 6.6 - fatigue * 1.0)) * dt
              deadzone = 2.5
            }
          }
        }

        if (!shouldTrack) {
          targetX = idleCenterX
          if (difficulty === 'easy') {
            maxSpeed = 1.4 * dt
            deadzone = 10.0
          } else if (difficulty === 'medium') {
            maxSpeed = 2.2 * dt
            deadzone = 6.0
          } else {
            maxSpeed = 3.2 * dt
            deadzone = 3.0
          }
        }

        targetX = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, targetX))
        const diff = targetX - d.p1
        if (Math.abs(diff) > deadzone) {
          const step = Math.min(maxSpeed, Math.abs(diff))
          d.p1 += (diff > 0 ? 1 : -1) * step
        }
      }

      d.p1 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, d.p1))
      d.p2 = Math.max(18, Math.min(W - p2W - 18, d.p2))

      // Ball trail sampling
      setTrail((t) => [...t, { x: d.x, y: d.y }].slice(-8))

      d.x += d.vx * dt
      d.y += d.vy * dt

      // Wall bounces
      if (d.x <= 15 + BALL) {
        d.vx = Math.abs(d.vx)
        d.x = 15 + BALL
        audioEngine.playWallBounce()
        vibrate(10)
        triggerShake(2.5)
        triggerSparks(d.x, d.y, d.lastPaddleColor, 8)
      } else if (d.x >= W - 15 - BALL) {
        d.vx = -Math.abs(d.vx)
        d.x = W - 15 - BALL
        audioEngine.playWallBounce()
        vibrate(10)
        triggerShake(2.5)
        triggerSparks(d.x, d.y, d.lastPaddleColor, 8)
      }

      if (mode === 'solo') {
        if (d.y <= 22 + BALL) {
          d.vy = Math.abs(d.vy)
          audioEngine.playWallBounce()
          vibrate(12)
          triggerShake(2.8)
          triggerSparks(d.x, d.y, '#ff3b5c', 10)
        }
        const hitBottom =
          d.vy > 0 &&
          d.y + BALL >= SOLO_PADDLE_Y &&
          d.y - BALL <= SOLO_PADDLE_Y + 15 &&
          d.x >= d.p2 &&
          d.x <= d.p2 + p2W
        if (hitBottom) {
          d.y = SOLO_PADDLE_Y - BALL
          d.streak += 1
          maxRally.current = Math.max(maxRally.current, d.streak)
          setStreak(d.streak)
          audioEngine.playPaddleHit(d.streak)
          audioEngine.setRally(d.streak)

          // Speed scaling every 5 hits
          if (d.streak % 5 === 0) {
            d.vy = -Math.min(Math.abs(d.vy) * 1.08 + 0.15, 11.5)
            d.vx *= 1.06
            setSpeedUpFlash(1.0)
            triggerShake(5.0)
          } else {
            d.vy = -Math.min(Math.abs(d.vy) + 0.13, 10.5)
            triggerShake(3.5)
          }

          d.vx += ((d.x - (d.p2 + p2W / 2)) / (p2W / 2)) * 1.3
          d.lastPaddleColor = '#ff3b5c'
          setLastPaddleColor('#ff3b5c')
          setScore((value) => value + 1)
          vibrate(20)
          triggerSparks(d.x, SOLO_PADDLE_Y, '#ff3b5c', 14)
        }
        if (d.y > H + BALL) {
          setGameOver(true)
          audioEngine.playGameOver()
          vibrate([40, 60, 80])
          triggerShake(9.0)
          saveGame()
        }
      } else {
        const topPaddleColor = mode === 'vs-ai' ? '#a855f7' : '#ff3b5c'
        const bottomPaddleColor = '#2e9bff'

        const hitTop =
          d.vy < 0 &&
          d.y - BALL <= TOP_PADDLE_Y + 12 &&
          d.y + BALL >= TOP_PADDLE_Y &&
          d.x >= d.p1 &&
          d.x <= d.p1 + BASE_PADDLE_W
        const hitBottom =
          d.vy > 0 &&
          d.y + BALL >= BOTTOM_PADDLE_Y &&
          d.y - BALL <= BOTTOM_PADDLE_Y + 12 &&
          d.x >= d.p2 &&
          d.x <= d.p2 + BASE_PADDLE_W

        if (hitTop) {
          d.y = TOP_PADDLE_Y + 12 + BALL
          d.vy = Math.min(Math.abs(d.vy) + 0.12, 9.5)
          d.vx += ((d.x - (d.p1 + BASE_PADDLE_W / 2)) / (BASE_PADDLE_W / 2)) * 1.15
          d.lastPaddleColor = topPaddleColor
          setLastPaddleColor(topPaddleColor)
          d.streak += 1
          maxRally.current = Math.max(maxRally.current, d.streak)
          audioEngine.playPaddleHit(d.streak)
          audioEngine.setRally(d.streak)
          vibrate(20)
          triggerShake(3.5)
          triggerSparks(d.x, TOP_PADDLE_Y + 12, topPaddleColor, 14)
        } else if (hitBottom) {
          d.y = BOTTOM_PADDLE_Y - BALL
          d.vy = -Math.min(Math.abs(d.vy) + 0.12, 9.5)
          d.vx += ((d.x - (d.p2 + BASE_PADDLE_W / 2)) / (BASE_PADDLE_W / 2)) * 1.15
          d.lastPaddleColor = bottomPaddleColor
          setLastPaddleColor(bottomPaddleColor)
          d.streak += 1
          maxRally.current = Math.max(maxRally.current, d.streak)
          if (mode === 'vs-ai') {
            generateAiOffset()
          }
          audioEngine.playPaddleHit(d.streak)
          audioEngine.setRally(d.streak)
          vibrate(20)
          triggerShake(3.5)
          triggerSparks(d.x, BOTTOM_PADDLE_Y, bottomPaddleColor, 14)
        }

        if (d.y < -BALL) {
          setDuoScore(([top, bottom]) => {
            const nextBottom = bottom + 1
            if (nextBottom >= DUEL_WINNING_SCORE || top >= DUEL_WINNING_SCORE) {
              setGameOver(true)
              audioEngine.playGameOver()
              saveGame()
            } else {
              audioEngine.playScorePoint()
              resetBall(-1)
            }
            return [top, nextBottom]
          })
          vibrate([30, 40])
          triggerShake(8.0)
        } else if (d.y > H + BALL) {
          setDuoScore(([top, bottom]) => {
            const nextTop = top + 1
            if (top + 1 >= DUEL_WINNING_SCORE || bottom >= DUEL_WINNING_SCORE) {
              setGameOver(true)
              audioEngine.playGameOver()
              saveGame()
            } else {
              audioEngine.playScorePoint()
              resetBall(1)
            }
            return [nextTop, bottom]
          })
          vibrate([30, 40])
          triggerShake(8.0)
        }
      }

      setRender({ x: d.x, y: d.y, p1: d.p1, p2: d.p2 })
      frame = requestAnimationFrame(loop)
    }

    frame = requestAnimationFrame(loop)
    return () => cancelAnimationFrame(frame)
  }, [difficulty, gameOver, mode, paused, resetBall, saveGame, score, sound, started])

  // Multi-touch tracking with clean split-screen zones
  const handleTouchStart = (event: React.TouchEvent<HTMLDivElement>) => {
    const rect = event.currentTarget.getBoundingClientRect()
    const midY = rect.top + rect.height / 2

    for (let i = 0; i < event.changedTouches.length; i++) {
      const touch = event.changedTouches[i]
      const x = ((touch.clientX - rect.left) / rect.width) * W
      if (mode === 'duo') {
        if (touch.clientY < midY) {
          p1TouchId.current = touch.identifier
          data.current.p1 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, x - BASE_PADDLE_W / 2))
        } else {
          p2TouchId.current = touch.identifier
          data.current.p2 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, x - BASE_PADDLE_W / 2))
        }
      } else {
        p2TouchId.current = touch.identifier
        data.current.p2 = Math.max(18, Math.min(W - currentPaddleW - 18, x - currentPaddleW / 2))
      }
    }
    if (!gameStartTime.current) gameStartTime.current = Date.now()
    setStarted(true)
    audioEngine.unlock()
    audioEngine.startMusic()
  }

  const handleTouchMove = (event: React.TouchEvent<HTMLDivElement>) => {
    const rect = event.currentTarget.getBoundingClientRect()
    for (let i = 0; i < event.changedTouches.length; i++) {
      const touch = event.changedTouches[i]
      const x = ((touch.clientX - rect.left) / rect.width) * W
      if (mode === 'duo') {
        if (touch.identifier === p1TouchId.current) {
          data.current.p1 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, x - BASE_PADDLE_W / 2))
        } else if (touch.identifier === p2TouchId.current) {
          data.current.p2 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, x - BASE_PADDLE_W / 2))
        }
      } else {
        data.current.p2 = Math.max(18, Math.min(W - currentPaddleW - 18, x - currentPaddleW / 2))
      }
    }
  }

  const handleTouchEnd = (event: React.TouchEvent<HTMLDivElement>) => {
    for (let i = 0; i < event.changedTouches.length; i++) {
      const touch = event.changedTouches[i]
      if (touch.identifier === p1TouchId.current) p1TouchId.current = null
      if (touch.identifier === p2TouchId.current) p2TouchId.current = null
    }
  }

  // Pointer event fallback for mouse/desktop test environments
  const movePointer = (event: React.PointerEvent<HTMLDivElement>) => {
    const rect = event.currentTarget.getBoundingClientRect()
    const x = ((event.clientX - rect.left) / rect.width) * W - currentPaddleW / 2
    const y = ((event.clientY - rect.top) / rect.height) * H
    const clamped = Math.max(18, Math.min(W - currentPaddleW - 18, x))
    if (mode === 'solo' || mode === 'vs-ai' || y > H / 2) {
      data.current.p2 = clamped
    } else {
      data.current.p1 = Math.max(18, Math.min(W - BASE_PADDLE_W - 18, x))
    }
    if (!gameStartTime.current) gameStartTime.current = Date.now()
    setStarted(true)
    audioEngine.unlock()
    audioEngine.startMusic()
  }

  const topScoreAccent = isVsAi ? '#a855f7' : 'var(--red)'
  const modeTitle = isSolo
    ? 'SOLO RUN'
    : (isVsAi ? `VS AI · ${difficulty.toUpperCase()}` : 'LOCAL DUEL')

  return (
    <div
      className={`screen game game--${mode}`}
      style={{ transform: `translate(${shake.x}px, ${shake.y}px)` }}
      onTouchStart={handleTouchStart}
      onTouchMove={handleTouchMove}
      onTouchEnd={handleTouchEnd}
      onTouchCancel={handleTouchEnd}
      onPointerDown={movePointer}
      onPointerMove={(event) => event.buttons === 1 && movePointer(event)}
    >
      <div className="game-grid" />

      {/* Speed Up flash indicator */}
      {speedUpFlash > 0.01 && (
        <div className="speed-up-cue" style={{ opacity: speedUpFlash }}>
          <h3>SPEED UP!</h3>
          <span>x{streak} STREAK</span>
        </div>
      )}

      {/* Subtle touch-zone cues for 2P Local Duel (fading once gameplay begins) */}
      {isDuo && !started && (
        <>
          <div className="touch-zone-cue touch-zone-cue--top">
            <span>P1 ZONE · SLIDE TO MOVE</span>
          </div>
          <div className="touch-zone-cue touch-zone-cue--bottom">
            <span>P2 ZONE · SLIDE TO MOVE</span>
          </div>
        </>
      )}

      <header className="game-header">
        <button onClick={(event) => { event.stopPropagation(); exit() }} aria-label="Back home">
          <Icon>{icons.back}</Icon>
        </button>
        <span>{modeTitle}</span>
        <div className="header-actions">
          <AudioStatusBadge />
          <button
            onClick={(event) => {
              event.stopPropagation()
              audioEngine.forceUnlockAndTestTone(true)
              onToggleSound()
            }}
            onTouchEnd={(event) => {
              event.stopPropagation()
              audioEngine.forceUnlockAndTestTone(true)
              onToggleSound()
            }}
            aria-label="Toggle sound"
          >
            <Icon>{sound ? icons.sound : icons.muted}</Icon>
          </button>
          <button
            onClick={(event) => {
              event.stopPropagation()
              if (!gameOver) setPaused((value) => !value)
            }}
            aria-label="Pause game"
          >
            <Icon>{paused ? icons.play : icons.pause}</Icon>
          </button>
        </div>
      </header>

      {isSolo ? (
        <>
          <div className="solo-hud">
            <small>SCORE</small>
            <strong>{score}</strong>
          </div>
          {streak >= 3 && (
            <div className={`streak-badge ${streak >= 10 ? 'streak-badge--high' : ''}`}>
              🔥 x{streak} STREAK
            </div>
          )}
        </>
      ) : (
        <>
          {/* P1 rotated 180° in Local Duel so opponent facing across table reads naturally */}
          <div
            className={`duo-hud duo-hud--top ${isDuo ? 'rotated-hud' : ''}`}
            style={{ color: topScoreAccent }}
          >
            <small>{isVsAi ? 'AI' : 'P1'}</small>
            <strong>{duoScore[0]}</strong>
          </div>
          <div className="duo-hud duo-hud--bottom">
            <small>{isVsAi ? 'YOU' : 'P2'}</small>
            <strong>{duoScore[1]}</strong>
          </div>
          <div className="duo-divider">
            <span>{isVsAi ? `VS AI (${difficulty.toUpperCase()})` : 'DUEL'}</span>
          </div>
          <div
            className={`game-paddle game-paddle--${isVsAi ? 'purple' : 'red'}`}
            style={{ left: render.p1, top: TOP_PADDLE_Y, width: BASE_PADDLE_W }}
          />
        </>
      )}

      {/* Motion trail behind ball */}
      {trail.map((pos, i) => {
        const progress = (i + 1) / trail.length
        const size = BALL * 2 * (0.3 + 0.6 * progress)
        const opacity = 0.45 * Math.pow(progress, 2)
        return (
          <div
            key={i}
            className="ball-trail-dot"
            style={{
              left: pos.x,
              top: pos.y,
              width: size,
              height: size,
              backgroundColor: lastPaddleColor,
              opacity,
              boxShadow: `0 0 10px ${lastPaddleColor}`,
            }}
          />
        )
      })}

      {/* Impact sparks */}
      {sparks.map((p) => {
        const alpha = Math.max(0, Math.min(1, p.life / p.maxLife))
        return (
          <div
            key={p.id}
            className="impact-spark"
            style={{
              left: p.x,
              top: p.y,
              width: p.size * alpha,
              height: p.size * alpha,
              backgroundColor: p.color,
              opacity: alpha,
              boxShadow: `0 0 6px ${p.color}`,
            }}
          />
        )
      })}

      {/* Live ball with tinted glow */}
      <div
        className="live-ball"
        style={{
          left: render.x - BALL,
          top: render.y - BALL,
          boxShadow: `-4px 0 18px ${lastPaddleColor}, 4px 0 18px ${lastPaddleColor}`,
        }}
      />

      {/* Bottom paddle */}
      <div
        className={`game-paddle game-paddle--${isSolo ? 'red' : 'blue'}`}
        style={{
          left: render.p2,
          top: isSolo ? SOLO_PADDLE_Y : BOTTOM_PADDLE_Y,
          width: currentPaddleW,
        }}
      />

      {!started && (
        <div
          className="game-overlay"
          onClick={(event) => {
            event.stopPropagation()
            audioEngine.forceUnlockAndTestTone(false)
            if (!gameStartTime.current) gameStartTime.current = Date.now()
            setStarted(true)
            audioEngine.startMusic()
          }}
          onTouchEnd={(event) => {
            event.stopPropagation()
            audioEngine.forceUnlockAndTestTone(false)
            if (!gameStartTime.current) gameStartTime.current = Date.now()
            setStarted(true)
            audioEngine.startMusic()
          }}
          onPointerDown={(event) => {
            event.stopPropagation()
            audioEngine.forceUnlockAndTestTone(false)
            if (!gameStartTime.current) gameStartTime.current = Date.now()
            setStarted(true)
            audioEngine.startMusic()
          }}
        >
          <span>READY?</span>
          <h2>
            {isSolo
              ? 'KEEP IT ALIVE'
              : (isVsAi ? `BEAT THE BOT (${difficulty.toUpperCase()})` : 'FIRST TO DOMINATE')}
          </h2>
          <button type="button">TOUCH TO SERVE</button>
          <p>
            {isSolo
              ? 'SLIDE TO MOVE'
              : (isVsAi
                  ? 'SLIDE TO DEFEND · FIRST TO 5 WINS'
                  : 'TOP HALF: P1 · BOTTOM HALF: P2')}
          </p>
        </div>
      )}

      {paused && (
        <div className="game-overlay">
          <span>TIME OUT</span>
          <h2>PAUSED</h2>
          <button type="button" onClick={(event) => { event.stopPropagation(); setPaused(false) }}>RESUME</button>
        </div>
      )}

      {gameOver && (
        <div className="game-overlay game-over">
          <span>
            {isSolo
              ? 'RUN COMPLETE'
              : (duoScore[1] > duoScore[0] ? 'VICTORY' : 'DEFEAT')}
          </span>
          <h2>
            {isSolo
              ? 'GAME OVER'
              : (isVsAi
                  ? (duoScore[1] > duoScore[0] ? 'YOU WIN!' : 'AI WINS')
                  : (duoScore[1] > duoScore[0] ? 'P2 WINS!' : 'P1 WINS!'))}
          </h2>
          <strong>{isSolo ? score : `${duoScore[0]}–${duoScore[1]}`}</strong>
          <button
            type="button"
            onClick={(event) => {
              event.stopPropagation()
              saveGame()
              restart()
            }}
          >
            PLAY AGAIN
          </button>
          <button
            type="button"
            className="text-button"
            onClick={(event) => {
              event.stopPropagation()
              saveGame()
              onExit()
            }}
          >
            BACK HOME
          </button>
        </div>
      )}
    </div>
  )
}

function History({ matches, onBack }: { matches: Match[]; onBack: () => void }) {
  // Ensure matches strictly sorted from newest to oldest
  const sortedMatches = [...matches].sort((a, b) => (b.timestamp || 0) - (a.timestamp || 0))

  return (
    <div className="screen history">
      <header className="history-header">
        <button onClick={onBack} aria-label="Back home"><Icon>{icons.back}</Icon></button>
        <div><span>MATCH LOG</span><h1>Score History</h1></div>
        <i />
      </header>
      <main>
        <div className="history-title">
          <span>RECENT MATCHES</span>
          <b>{String(sortedMatches.length).padStart(2, '0')} GAMES</b>
        </div>
        {sortedMatches.length ? (
          <div className="match-list">
            {sortedMatches.map((match, index) => {
              const isAi = match.mode.includes('AI')
              const isDuo = match.mode === 'Duo'

              const metadata = [
                match.date,
                match.duration,
                match.maxRally ? `${match.maxRally} RALLY` : '',
              ].filter(Boolean).join(' · ')

              return (
                <article key={`${match.date}-${match.timestamp || index}`}>
                  <span>{String(index + 1).padStart(2, '0')}</span>
                  <div>
                    <strong>{match.mode}</strong>
                    <small>{metadata}</small>
                  </div>
                  <b>
                    {isDuo && match.score.includes('–') ? (
                      (() => {
                        const [p1, p2] = match.score.split('–')
                        return (
                          <>
                            <span className="score-p1">{p1}</span>
                            <span className="score-divider">–</span>
                            <span className="score-p2">{p2}</span>
                          </>
                        )
                      })()
                    ) : isAi && match.score.includes('–') ? (
                      (() => {
                        const [ai, player] = match.score.split('–')
                        return (
                          <>
                            <span className="score-ai">{ai}</span>
                            <span className="score-divider">–</span>
                            <span className="score-player">{player}</span>
                          </>
                        )
                      })()
                    ) : (
                      match.score
                    )}
                  </b>
                </article>
              )
            })}
          </div>
        ) : (
          <div className="empty-state">
            <span className="trophy-mark"><Icon>{icons.trophy}</Icon></span>
            <h2>NO SCORES YET</h2>
            <p>Enter the arena and set your first record.</p>
            <button onClick={onBack} type="button">PLAY NOW</button>
          </div>
        )}
      </main>
    </div>
  )
}

export default function App() {
  const [screen, setScreen] = useState<Screen>('home')
  const [difficulty, setDifficulty] = useState<AiDifficulty>('medium')
  const [sound, setSound] = useState(() => !audioEngine.isMuted)
  const { matches, addMatch } = useStoredMatches()

  const toggleSound = () => {
    const nextMuted = audioEngine.toggleMute()
    setSound(!nextMuted)
  }

  // Fixed best score: accurate tracking without hardcoded 100
  const soloScores = matches.filter((m) => m.mode === 'Solo').map((m) => Number(m.score) || 0)
  const best = soloScores.length ? Math.max(...soloScores) : 0

  return (
    <main className="app-shell">
      {screen === 'home' && (
        <Home
          best={best}
          sound={sound}
          difficulty={difficulty}
          onDifficultyChange={setDifficulty}
          onSound={toggleSound}
          onHistory={() => setScreen('history')}
          onPlay={(mode) => setScreen(mode)}
        />
      )}
      {(screen === 'solo' || screen === 'duo' || screen === 'vs-ai') && (
        <Game
          mode={screen}
          difficulty={difficulty}
          sound={sound}
          onToggleSound={toggleSound}
          onExit={() => setScreen('home')}
          onComplete={addMatch}
        />
      )}
      {screen === 'history' && <History matches={matches} onBack={() => setScreen('home')} />}
    </main>
  )
}
