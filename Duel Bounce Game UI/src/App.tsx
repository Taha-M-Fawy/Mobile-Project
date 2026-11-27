import { useCallback, useEffect, useRef, useState } from 'react'

type Screen = 'home' | 'solo' | 'duo' | 'history'
type Match = { mode: 'Solo' | 'Duo'; score: string; date: string }
type GameMode = 'solo' | 'duo'

const W = 390
const H = 844
const BALL = 9
const PADDLE_W = 96
const SOLO_PADDLE_Y = 772
const TOP_PADDLE_Y = 78
const BOTTOM_PADDLE_Y = 766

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
}

function Icon({ children }: { children: React.ReactNode }) {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      {children}
    </svg>
  )
}

function useStoredMatches() {
  const [matches, setMatches] = useState<Match[]>(() => {
    try {
      return JSON.parse(localStorage.getItem('duel-bounce-matches') || '[]')
    } catch {
      return []
    }
  })

  const addMatch = useCallback((match: Match) => {
    setMatches((current) => {
      const next = [match, ...current].slice(0, 20)
      localStorage.setItem('duel-bounce-matches', JSON.stringify(next))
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

function ArcadeButton({
  mode,
  onClick,
}: {
  mode: GameMode
  onClick: () => void
}) {
  const solo = mode === 'solo'
  return (
    <button className={`play-button play-button--${mode}`} onClick={onClick} type="button">
      <span className="play-copy">
        <strong>PLAY {solo ? 'SOLO' : 'DUO'}</strong>
        <small>{solo ? 'Endless high-score run' : '2P local split-screen'}</small>
      </span>
      <span className="play-icon" aria-hidden="true">
        {solo ? (
          <svg viewBox="0 0 24 24">
            <path d="m9 7 7 5-7 5z" />
          </svg>
        ) : (
          <svg viewBox="0 0 24 24">
            <circle cx="8" cy="9" r="2.5" />
            <circle cx="16" cy="9" r="2.5" />
            <path d="M4.5 17c.5-2.2 1.7-3.3 3.5-3.3s3 1.1 3.5 3.3m1-1.2c.6-1.4 1.7-2.1 3.5-2.1s3 1.1 3.5 3.3" />
          </svg>
        )}
      </span>
    </button>
  )
}

function Home({
  best,
  sound,
  onSound,
  onHistory,
  onPlay,
}: {
  best: number
  sound: boolean
  onSound: () => void
  onHistory: () => void
  onPlay: (mode: GameMode) => void
}) {
  return (
    <div className="screen home">
      <div className="technical-grid" />
      <header className="utility-bar">
        <span className="mode-badge">
          <b />
          01 · HOME
        </span>
        <div className="utility-actions">
          <button className="icon-button" onClick={onSound} aria-label="Toggle sound">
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

function beep(enabled: boolean, frequency = 240) {
  if (!enabled) return
  try {
    const AudioContextClass = window.AudioContext || window.webkitAudioContext
    const context = new AudioContextClass()
    const oscillator = context.createOscillator()
    const gain = context.createGain()
    oscillator.frequency.value = frequency
    gain.gain.setValueAtTime(0.045, context.currentTime)
    gain.gain.exponentialRampToValueAtTime(0.001, context.currentTime + 0.07)
    oscillator.connect(gain).connect(context.destination)
    oscillator.start()
    oscillator.stop(context.currentTime + 0.07)
  } catch {
    // Audio is enhancement-only; gameplay continues when unavailable.
  }
}

declare global {
  interface Window {
    webkitAudioContext: typeof AudioContext
  }
}

function Game({
  mode,
  sound,
  onExit,
  onComplete,
}: {
  mode: GameMode
  sound: boolean
  onExit: () => void
  onComplete: (match: Match) => void
}) {
  const [score, setScore] = useState(0)
  const [duoScore, setDuoScore] = useState([0, 0])
  const [paused, setPaused] = useState(false)
  const [started, setStarted] = useState(false)
  const [gameOver, setGameOver] = useState(false)
  const [render, setRender] = useState({ x: W / 2, y: H / 2, p1: 147, p2: 147 })
  const data = useRef({ x: W / 2, y: H / 2, vx: 2.6, vy: 4.1, p1: 147, p2: 147 })
  const keys = useRef(new Set<string>())
  const saved = useRef(false)

  const resetBall = useCallback((direction = 1) => {
    data.current.x = W / 2
    data.current.y = H / 2
    data.current.vx = (Math.random() > 0.5 ? 1 : -1) * 2.6
    data.current.vy = direction * 4
  }, [])

  const saveGame = useCallback(() => {
    if (saved.current) return
    saved.current = true
    const result = mode === 'solo' ? `${score}` : `${duoScore[0]}–${duoScore[1]}`
    onComplete({
      mode: mode === 'solo' ? 'Solo' : 'Duo',
      score: result,
      date: new Date().toLocaleDateString('en-US', { month: 'short', day: 'numeric' }).toUpperCase(),
    })
  }, [duoScore, mode, onComplete, score])

  const exit = () => {
    if (started) saveGame()
    onExit()
  }

  const restart = () => {
    setScore(0)
    setDuoScore([0, 0])
    setGameOver(false)
    setStarted(false)
    saved.current = false
    data.current.p1 = 147
    data.current.p2 = 147
    resetBall()
    setRender({ ...data.current })
  }

  useEffect(() => {
    const down = (event: KeyboardEvent) => {
      if (['ArrowLeft', 'ArrowRight', 'a', 'd'].includes(event.key)) event.preventDefault()
      keys.current.add(event.key.toLowerCase())
      if (event.code === 'Space') setStarted(true)
    }
    const up = (event: KeyboardEvent) => keys.current.delete(event.key.toLowerCase())
    window.addEventListener('keydown', down)
    window.addEventListener('keyup', up)
    return () => {
      window.removeEventListener('keydown', down)
      window.removeEventListener('keyup', up)
    }
  }, [])

  useEffect(() => {
    if (!started || paused || gameOver) return
    let frame = 0
    let previous = performance.now()
    const loop = (now: number) => {
      const dt = Math.min((now - previous) / 16.67, 1.8)
      previous = now
      const d = data.current
      const move = 7 * dt

      if (keys.current.has('arrowleft')) d.p2 -= move
      if (keys.current.has('arrowright')) d.p2 += move
      if (mode === 'duo' && keys.current.has('a')) d.p1 -= move
      if (mode === 'duo' && keys.current.has('d')) d.p1 += move
      d.p1 = Math.max(18, Math.min(W - PADDLE_W - 18, d.p1))
      d.p2 = Math.max(18, Math.min(W - PADDLE_W - 18, d.p2))

      d.x += d.vx * dt
      d.y += d.vy * dt
      if (d.x <= 15 + BALL || d.x >= W - 15 - BALL) {
        d.vx *= -1
        d.x = Math.max(15 + BALL, Math.min(W - 15 - BALL, d.x))
        beep(sound, 180)
      }

      if (mode === 'solo') {
        if (d.y <= 22 + BALL) {
          d.vy = Math.abs(d.vy)
          beep(sound, 190)
        }
        const hitBottom =
          d.vy > 0 &&
          d.y + BALL >= SOLO_PADDLE_Y &&
          d.y - BALL <= SOLO_PADDLE_Y + 15 &&
          d.x >= d.p2 &&
          d.x <= d.p2 + PADDLE_W
        if (hitBottom) {
          d.y = SOLO_PADDLE_Y - BALL
          d.vy = -Math.min(Math.abs(d.vy) + 0.13, 8)
          d.vx += ((d.x - (d.p2 + PADDLE_W / 2)) / (PADDLE_W / 2)) * 1.2
          setScore((value) => value + 1)
          beep(sound, 410)
        }
        if (d.y > H + BALL) {
          setGameOver(true)
          beep(sound, 90)
        }
      } else {
        const hitTop =
          d.vy < 0 &&
          d.y - BALL <= TOP_PADDLE_Y + 12 &&
          d.y + BALL >= TOP_PADDLE_Y &&
          d.x >= d.p1 &&
          d.x <= d.p1 + PADDLE_W
        const hitBottom =
          d.vy > 0 &&
          d.y + BALL >= BOTTOM_PADDLE_Y &&
          d.y - BALL <= BOTTOM_PADDLE_Y + 12 &&
          d.x >= d.p2 &&
          d.x <= d.p2 + PADDLE_W
        if (hitTop || hitBottom) {
          const paddle = hitTop ? d.p1 : d.p2
          d.y = hitTop ? TOP_PADDLE_Y + 12 + BALL : BOTTOM_PADDLE_Y - BALL
          d.vy = (hitTop ? 1 : -1) * Math.min(Math.abs(d.vy) + 0.12, 8)
          d.vx += ((d.x - (paddle + PADDLE_W / 2)) / (PADDLE_W / 2)) * 1.1
          beep(sound, hitTop ? 360 : 440)
        }
        if (d.y < -BALL) {
          setDuoScore(([top, bottom]) => [top, bottom + 1])
          resetBall(-1)
          beep(sound, 520)
        } else if (d.y > H + BALL) {
          setDuoScore(([top, bottom]) => [top + 1, bottom])
          resetBall(1)
          beep(sound, 320)
        }
      }
      setRender({ x: d.x, y: d.y, p1: d.p1, p2: d.p2 })
      frame = requestAnimationFrame(loop)
    }
    frame = requestAnimationFrame(loop)
    return () => cancelAnimationFrame(frame)
  }, [gameOver, mode, paused, resetBall, sound, started])

  const movePointer = (event: React.PointerEvent<HTMLDivElement>) => {
    const rect = event.currentTarget.getBoundingClientRect()
    const x = ((event.clientX - rect.left) / rect.width) * W - PADDLE_W / 2
    const y = ((event.clientY - rect.top) / rect.height) * H
    const clamped = Math.max(18, Math.min(W - PADDLE_W - 18, x))
    if (mode === 'solo' || y > H / 2) data.current.p2 = clamped
    else data.current.p1 = clamped
    setStarted(true)
  }

  return (
    <div
      className={`screen game game--${mode}`}
      onPointerDown={movePointer}
      onPointerMove={(event) => event.buttons === 1 && movePointer(event)}
    >
      <div className="game-grid" />
      <header className="game-header">
        <button onClick={(event) => { event.stopPropagation(); exit() }} aria-label="Back home">
          <Icon>{icons.back}</Icon>
        </button>
        <span>{mode === 'solo' ? 'SOLO RUN' : 'LOCAL DUEL'}</span>
        <button
          onClick={(event) => {
            event.stopPropagation()
            setPaused((value) => !value)
          }}
          aria-label="Pause game"
        >
          <Icon>{icons.pause}</Icon>
        </button>
      </header>

      {mode === 'solo' ? (
        <div className="solo-hud">
          <small>SCORE</small>
          <strong>{score}</strong>
        </div>
      ) : (
        <>
          <div className="duo-hud duo-hud--top"><small>P1</small><strong>{duoScore[0]}</strong></div>
          <div className="duo-hud duo-hud--bottom"><small>P2</small><strong>{duoScore[1]}</strong></div>
          <div className="duo-divider"><span>DUEL</span></div>
          <div className="player-label player-label--top">A / D</div>
          <div className="player-label player-label--bottom">← / →</div>
          <div className="game-paddle game-paddle--red" style={{ left: render.p1, top: TOP_PADDLE_Y }} />
        </>
      )}

      <div className="live-ball" style={{ left: render.x - BALL, top: render.y - BALL }} />
      <div
        className={`game-paddle game-paddle--${mode === 'solo' ? 'red' : 'blue'}`}
        style={{ left: render.p2, top: mode === 'solo' ? SOLO_PADDLE_Y : BOTTOM_PADDLE_Y }}
      />

      {!started && (
        <div className="game-overlay" onPointerDown={(event) => { event.stopPropagation(); setStarted(true) }}>
          <span>READY?</span>
          <h2>{mode === 'solo' ? 'KEEP IT ALIVE' : 'FIRST TO DOMINATE'}</h2>
          <button>TOUCH TO SERVE</button>
          <p>{mode === 'solo' ? 'DRAG OR USE ← →' : 'TOP: A/D  ·  BOTTOM: ←/→'}</p>
        </div>
      )}
      {paused && (
        <div className="game-overlay">
          <span>TIME OUT</span>
          <h2>PAUSED</h2>
          <button onClick={(event) => { event.stopPropagation(); setPaused(false) }}>RESUME</button>
        </div>
      )}
      {gameOver && (
        <div className="game-overlay game-over">
          <span>RUN COMPLETE</span>
          <h2>GAME OVER</h2>
          <strong>{score}</strong>
          <button onClick={(event) => { event.stopPropagation(); saveGame(); restart() }}>PLAY AGAIN</button>
          <button className="text-button" onClick={(event) => { event.stopPropagation(); saveGame(); onExit() }}>BACK HOME</button>
        </div>
      )}
    </div>
  )
}

function History({ matches, onBack }: { matches: Match[]; onBack: () => void }) {
  return (
    <div className="screen history">
      <header className="history-header">
        <button onClick={onBack} aria-label="Back home"><Icon>{icons.back}</Icon></button>
        <div><span>MATCH LOG</span><h1>Score History</h1></div>
        <i />
      </header>
      <main>
        <div className="history-title"><span>RECENT MATCHES</span><b>{String(matches.length).padStart(2, '0')} GAMES</b></div>
        {matches.length ? (
          <div className="match-list">
            {matches.map((match, index) => (
              <article key={`${match.date}-${index}`}>
                <span>{String(index + 1).padStart(2, '0')}</span>
                <div><strong>{match.mode}</strong><small>{match.date}</small></div>
                <b className={match.mode === 'Duo' ? 'duo-result' : ''}>{match.score}</b>
              </article>
            ))}
          </div>
        ) : (
          <div className="empty-state">
            <span className="trophy-mark"><Icon>{icons.trophy}</Icon></span>
            <h2>NO SCORES YET</h2>
            <p>Enter the arena and set your first record.</p>
            <button onClick={onBack}>PLAY NOW</button>
          </div>
        )}
      </main>
    </div>
  )
}

export default function App() {
  const [screen, setScreen] = useState<Screen>('home')
  const [sound, setSound] = useState(true)
  const { matches, addMatch } = useStoredMatches()
  const best = Math.max(100, ...matches.filter((m) => m.mode === 'Solo').map((m) => Number(m.score) || 0))

  return (
    <main className="app-shell">
      {screen === 'home' && (
        <Home
          best={best}
          sound={sound}
          onSound={() => setSound((value) => !value)}
          onHistory={() => setScreen('history')}
          onPlay={(mode) => setScreen(mode)}
        />
      )}
      {(screen === 'solo' || screen === 'duo') && (
        <Game mode={screen} sound={sound} onExit={() => setScreen('home')} onComplete={addMatch} />
      )}
      {screen === 'history' && <History matches={matches} onBack={() => setScreen('home')} />}
    </main>
  )
}
