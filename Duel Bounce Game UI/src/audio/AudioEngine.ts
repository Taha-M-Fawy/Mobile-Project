/**
 * Self-contained, zero-dependency Web Audio API Sound & Music Engine for DUEL BOUNCE.
 * Synthesizes retro-cyberpunk arcade music (124+ BPM synthwave bassline & arpeggio)
 * and procedural arcade sound effects (paddle hit, wall bounce, scoring, game over).
 *
 * Android Mobile WebView Hardened:
 * - Synchronous creation/resumption inside trusted `touchend` and `click` handlers
 * - Audible hardware test-tone burst to force Android AudioTrack pipeline open
 * - Real-time status reporting for on-screen debug indicator
 */

export type AudioContextStateLabel = 'RUNNING' | 'SUSPENDED' | 'MUTED' | 'READY'

class AudioEngine {
  private ctx: AudioContext | null = null
  private masterGain: GainNode | null = null
  private sfxGain: GainNode | null = null
  private musicGain: GainNode | null = null
  private filterNode: BiquadFilterNode | null = null

  private _isMuted = false
  private isMusicPlaying = false
  private isDucked = false

  // Rhythmic scheduler state
  private timerId: number | null = null
  private currentStep = 0
  private nextNoteTime = 0
  private baseBpm = 124
  private currentBpm = 124
  private currentRally = 0

  private statusListeners: Array<(status: AudioContextStateLabel) => void> = []

  // 4-Bar Synthwave progression in A minor (A -> F -> C -> G)
  private readonly bassRoots = [55.0, 43.65, 65.41, 49.0]
  private readonly arpChords = [
    [220.0, 261.63, 329.63, 440.0], // Am (A3, C4, E4, A4)
    [174.61, 220.0, 261.63, 349.23], // F (F3, A3, C4, F4)
    [130.81, 164.81, 196.0, 261.63], // C (C3, E3, G3, C4)
    [196.0, 246.94, 293.66, 392.0],  // G (G3, B3, D4, G4)
  ]

  constructor() {
    try {
      const stored = localStorage.getItem('duel-bounce-sound')
      this._isMuted = stored === 'false'
    } catch {
      this._isMuted = false
    }

    if (typeof window !== 'undefined') {
      // Android Chromium strictly requires touchend or click for audio activation
      const unlockTrusted = () => {
        this.forceUnlockAndTestTone(false)
      }
      window.addEventListener('touchend', unlockTrusted, { passive: true })
      window.addEventListener('click', unlockTrusted, { passive: true })
      window.addEventListener('pointerdown', unlockTrusted, { passive: true })
      window.addEventListener('touchstart', unlockTrusted, { passive: true })
    }
  }

  private initContext(): boolean {
    if (typeof window === 'undefined') return false
    if (this.ctx && this.masterGain && this.sfxGain && this.musicGain) return true

    try {
      const AudioContextClass =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext
      if (!AudioContextClass) return false

      this.ctx = new AudioContextClass()

      this.ctx.onstatechange = () => {
        this.notifyStatusChange()
      }

      // Master output gain
      this.masterGain = this.ctx.createGain()
      this.masterGain.gain.setValueAtTime(this._isMuted ? 0 : 0.38, this.ctx.currentTime)
      this.masterGain.connect(this.ctx.destination)

      // SFX bus
      this.sfxGain = this.ctx.createGain()
      this.sfxGain.gain.setValueAtTime(0.38, this.ctx.currentTime)
      this.sfxGain.connect(this.masterGain)

      // Low-pass filter for warm analog synth arcade feel
      this.filterNode = this.ctx.createBiquadFilter()
      this.filterNode.type = 'lowpass'
      this.filterNode.frequency.setValueAtTime(850, this.ctx.currentTime)
      this.filterNode.Q.setValueAtTime(2.2, this.ctx.currentTime)
      this.filterNode.connect(this.masterGain)

      // Music bus
      this.musicGain = this.ctx.createGain()
      this.musicGain.gain.setValueAtTime(0.24, this.ctx.currentTime)
      this.musicGain.connect(this.filterNode)

      this.notifyStatusChange()
      return true
    } catch {
      return false
    }
  }

  /**
   * Status reporter for on-screen audio badge
   */
  public getAudioStatus(): AudioContextStateLabel {
    if (this._isMuted) return 'MUTED'
    if (!this.ctx) return 'READY'
    if (this.ctx.state === 'running') return 'RUNNING'
    if (this.ctx.state === 'suspended') return 'SUSPENDED'
    return 'READY'
  }

  public subscribeStatus(listener: (status: AudioContextStateLabel) => void): () => void {
    this.statusListeners.push(listener)
    listener(this.getAudioStatus())
    return () => {
      this.statusListeners = this.statusListeners.filter((l) => l !== listener)
    }
  }

  private notifyStatusChange(): void {
    const status = this.getAudioStatus()
    for (const listener of this.statusListeners) {
      try {
        listener(status)
      } catch {
        // Listener guard
      }
    }
  }

  /**
   * Forces AudioContext instantiation & resumption synchronously inside a user gesture
   * (specifically touchend or click on Android) and optionally plays an audible test tone.
   */
  public forceUnlockAndTestTone(playTone = true): void {
    if (!this.initContext()) return
    if (!this.ctx) return

    if (this.ctx.state === 'suspended') {
      this.ctx
        .resume()
        .then(() => {
          this.notifyStatusChange()
        })
        .catch(() => {})
    }

    if (playTone && !this._isMuted) {
      this.playTestBeep()
    }

    this.notifyStatusChange()
  }

  private playTestBeep(): void {
    if (!this.ctx || this._isMuted) return
    try {
      const now = this.ctx.currentTime
      const osc = this.ctx.createOscillator()
      const gain = this.ctx.createGain()

      osc.type = 'triangle'
      osc.frequency.setValueAtTime(540, now)
      osc.frequency.exponentialRampToValueAtTime(360, now + 0.08)

      gain.gain.setValueAtTime(0.35, now)
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.08)

      osc.connect(gain)
      gain.connect(this.ctx.destination)

      osc.start(now)
      osc.stop(now + 0.085)
    } catch {
      // Audio fallback
    }
  }

  public unlock(): void {
    this.forceUnlockAndTestTone(false)
  }

  public get isMuted(): boolean {
    return this._isMuted
  }

  public setMuted(muted: boolean): void {
    this._isMuted = muted
    try {
      localStorage.setItem('duel-bounce-sound', muted ? 'false' : 'true')
    } catch {
      // Storage fallback
    }

    if (this.ctx && this.masterGain) {
      try {
        const now = this.ctx.currentTime
        this.masterGain.gain.cancelScheduledValues(now)
        this.masterGain.gain.setValueAtTime(this.masterGain.gain.value, now)
        this.masterGain.gain.linearRampToValueAtTime(muted ? 0.0 : 0.38, now + 0.04)
      } catch {
        this.masterGain.gain.value = muted ? 0.0 : 0.38
      }
    }
    this.notifyStatusChange()
  }

  public toggleMute(): boolean {
    this.setMuted(!this._isMuted)
    return this._isMuted
  }

  // ==========================================
  // PROCEDURAL ARCADE BACKGROUND MUSIC
  // ==========================================

  public startMusic(): void {
    this.forceUnlockAndTestTone(false)
    if (!this.initContext() || !this.ctx) return

    if (this.isMusicPlaying) {
      this.duckMusic(false)
      return
    }

    this.isMusicPlaying = true
    this.isDucked = false
    this.currentStep = 0
    this.currentRally = 0
    this.currentBpm = this.baseBpm
    this.nextNoteTime = this.ctx.currentTime + 0.05

    if (this.musicGain) {
      const now = this.ctx.currentTime
      this.musicGain.gain.cancelScheduledValues(now)
      this.musicGain.gain.setValueAtTime(0.001, now)
      this.musicGain.gain.linearRampToValueAtTime(0.24, now + 0.25)
    }

    this.startScheduler()
    this.notifyStatusChange()
  }

  public stopMusic(): void {
    if (!this.isMusicPlaying) return
    this.isMusicPlaying = false

    if (this.timerId !== null) {
      window.clearInterval(this.timerId)
      this.timerId = null
    }

    if (this.ctx && this.musicGain) {
      try {
        const now = this.ctx.currentTime
        this.musicGain.gain.cancelScheduledValues(now)
        this.musicGain.gain.setValueAtTime(this.musicGain.gain.value, now)
        this.musicGain.gain.linearRampToValueAtTime(0.0001, now + 0.15)
      } catch {
        this.musicGain.gain.value = 0
      }
    }
    this.notifyStatusChange()
  }

  public duckMusic(duck: boolean): void {
    this.isDucked = duck
    if (!this.ctx || !this.musicGain) return

    try {
      const now = this.ctx.currentTime
      const target = duck ? 0.04 : 0.24
      this.musicGain.gain.cancelScheduledValues(now)
      this.musicGain.gain.setValueAtTime(this.musicGain.gain.value, now)
      this.musicGain.gain.linearRampToValueAtTime(target, now + 0.2)
    } catch {
      // Fallback
    }
  }

  public setRally(rally: number): void {
    this.currentRally = rally
    this.currentBpm = Math.min(154, this.baseBpm + Math.min(rally, 20) * 1.5)

    if (this.ctx && this.filterNode) {
      try {
        const cutoff = Math.min(1800, 850 + Math.min(rally, 20) * 45)
        this.filterNode.frequency.setTargetAtTime(cutoff, this.ctx.currentTime, 0.1)
      } catch {
        // Fallback
      }
    }
  }

  private startScheduler(): void {
    if (this.timerId !== null) return
    this.timerId = window.setInterval(() => {
      this.scheduleLoop()
    }, 25)
  }

  private scheduleLoop(): void {
    if (!this.ctx || !this.isMusicPlaying) return
    const scheduleAheadTime = 0.1

    while (this.nextNoteTime < this.ctx.currentTime + scheduleAheadTime) {
      this.scheduleStep(this.currentStep, this.nextNoteTime)
      const secondsPerBeat = 60.0 / this.currentBpm
      const secondsPer16th = secondsPerBeat / 4.0
      this.nextNoteTime += secondsPer16th
      this.currentStep = (this.currentStep + 1) % 64
    }
  }

  private scheduleStep(step: number, time: number): void {
    if (!this.ctx || !this.musicGain || this.isDucked) return

    const bar = Math.floor(step / 16)
    const stepInBar = step % 16
    const rootFreq = this.bassRoots[bar] || 55.0

    // 1. Driving Synthwave Bassline
    try {
      const isOctave = stepInBar % 2 === 1
      const freq = isOctave ? rootFreq * 2 : rootFreq

      const bassOsc = this.ctx.createOscillator()
      const bassGain = this.ctx.createGain()

      bassOsc.type = 'sawtooth'
      bassOsc.frequency.setValueAtTime(freq, time)

      const dur = 0.11
      bassGain.gain.setValueAtTime(isOctave ? 0.18 : 0.28, time)
      bassGain.gain.exponentialRampToValueAtTime(0.001, time + dur)

      bassOsc.connect(bassGain)
      bassGain.connect(this.musicGain)

      bassOsc.start(time)
      bassOsc.stop(time + dur + 0.02)
    } catch {
      // Guard
    }

    // 2. Cyberpunk Arpeggio Pulse
    if (stepInBar % 2 === 0) {
      try {
        const chord = this.arpChords[bar] || this.arpChords[0]
        const noteIndex = Math.floor(stepInBar / 2) % chord.length
        const arpFreq = chord[noteIndex]

        const arpOsc = this.ctx.createOscillator()
        const arpGain = this.ctx.createGain()

        arpOsc.type = 'triangle'
        arpOsc.frequency.setValueAtTime(arpFreq, time)

        const arpDur = 0.09
        arpGain.gain.setValueAtTime(0.08, time)
        arpGain.gain.exponentialRampToValueAtTime(0.001, time + arpDur)

        arpOsc.connect(arpGain)
        arpGain.connect(this.musicGain)

        arpOsc.start(time)
        arpOsc.stop(time + arpDur + 0.02)
      } catch {
        // Guard
      }
    }

    // 3. Sub-Kick Pulse
    if (stepInBar % 4 === 0) {
      try {
        const kickOsc = this.ctx.createOscillator()
        const kickGain = this.ctx.createGain()

        kickOsc.type = 'sine'
        kickOsc.frequency.setValueAtTime(110, time)
        kickOsc.frequency.exponentialRampToValueAtTime(32, time + 0.065)

        kickGain.gain.setValueAtTime(0.26, time)
        kickGain.gain.exponentialRampToValueAtTime(0.001, time + 0.075)

        kickOsc.connect(kickGain)
        kickGain.connect(this.musicGain)

        kickOsc.start(time)
        kickOsc.stop(time + 0.08)
      } catch {
        // Guard
      }
    }
  }

  // ==========================================
  // CRISP ARCADE SOUND EFFECTS (SFX)
  // ==========================================

  public playPaddleHit(streak = 0): void {
    if (this._isMuted) return
    this.forceUnlockAndTestTone(false)
    if (!this.initContext() || !this.ctx || !this.sfxGain) return

    try {
      const now = this.ctx.currentTime
      const baseFreq = 340.0
      const freq = baseFreq * (1.0 + Math.min(streak, 20) * 0.035)

      const osc = this.ctx.createOscillator()
      const gain = this.ctx.createGain()

      osc.type = 'triangle'
      osc.frequency.setValueAtTime(freq * 1.5, now)
      osc.frequency.exponentialRampToValueAtTime(freq, now + 0.065)

      gain.gain.setValueAtTime(0.35, now)
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.085)

      osc.connect(gain)
      gain.connect(this.sfxGain)

      osc.start(now)
      osc.stop(now + 0.09)
    } catch {
      // Safe fallback
    }
  }

  public playWallBounce(): void {
    if (this._isMuted) return
    this.forceUnlockAndTestTone(false)
    if (!this.initContext() || !this.ctx || !this.sfxGain) return

    try {
      const now = this.ctx.currentTime
      const osc = this.ctx.createOscillator()
      const gain = this.ctx.createGain()

      osc.type = 'sine'
      osc.frequency.setValueAtTime(140.0, now)
      osc.frequency.exponentialRampToValueAtTime(65.0, now + 0.045)

      gain.gain.setValueAtTime(0.22, now)
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.05)

      osc.connect(gain)
      gain.connect(this.sfxGain)

      osc.start(now)
      osc.stop(now + 0.055)
    } catch {
      // Safe fallback
    }
  }

  public playScorePoint(): void {
    if (this._isMuted) return
    this.forceUnlockAndTestTone(false)
    if (!this.initContext() || !this.ctx || !this.sfxGain) return

    try {
      const now = this.ctx.currentTime
      const tones = [
        { freq: 587.33, start: now, dur: 0.16 },
        { freq: 880.0, start: now + 0.07, dur: 0.22 },
      ]

      for (const tone of tones) {
        const osc = this.ctx.createOscillator()
        const gain = this.ctx.createGain()

        osc.type = 'triangle'
        osc.frequency.setValueAtTime(tone.freq, tone.start)

        gain.gain.setValueAtTime(0.28, tone.start)
        gain.gain.exponentialRampToValueAtTime(0.001, tone.start + tone.dur)

        osc.connect(gain)
        gain.connect(this.sfxGain)

        osc.start(tone.start)
        osc.stop(tone.start + tone.dur + 0.02)
      }
    } catch {
      // Safe fallback
    }
  }

  public playGameOver(): void {
    if (this._isMuted) return
    this.forceUnlockAndTestTone(false)
    if (!this.initContext() || !this.ctx || !this.sfxGain) return

    try {
      const now = this.ctx.currentTime
      const osc = this.ctx.createOscillator()
      const gain = this.ctx.createGain()

      osc.type = 'sawtooth'
      osc.frequency.setValueAtTime(460.0, now)
      osc.frequency.exponentialRampToValueAtTime(58.0, now + 0.55)

      gain.gain.setValueAtTime(0.32, now)
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.6)

      osc.connect(gain)
      gain.connect(this.sfxGain)

      osc.start(now)
      osc.stop(now + 0.62)
    } catch {
      // Safe fallback
    }
  }
}

export const audioEngine = new AudioEngine()
export default audioEngine
