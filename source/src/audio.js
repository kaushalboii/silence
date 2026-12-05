// ============================================================================
// Procedural Web Audio: midnight rain, clock tick, timeline scrub & witness SFX
// ============================================================================
let AC, OUT, muted = false;
let sfxNode = null;
const VOL = 0.7;

function mkSound(ac) {
  const sr = ac.sampleRate;
  const N = (C, o, ...to) => {
    const n = new C(ac, o);
    for (const d of to) n.connect(d);
    if (n.start) n.start();
    return n;
  };
  const G = (gain, ...to) => N(GainNode, { gain }, ...to);
  const BQ = (type, frequency, Q, ...to) => N(BiquadFilterNode, { type, frequency, Q }, ...to);

  const mkNoise = (secs, f) => {
    const n = (sr * secs) | 0;
    const b = new AudioBuffer({ length: n, numberOfChannels: 2, sampleRate: sr });
    f(b.getChannelData(0), n); f(b.getChannelData(1), n);
    return b;
  };

  const rainBuf = mkNoise(8, (d, n) => {
    for (let i = 0, b = 0; i < n; i++) {
      b = (b + 0.03 * (Math.random() * 2 - 1)) / 1.03;
      d[i] = b * 2.8;
    }
  });
  const ir = mkNoise(3.2, (d, n) => {
    for (let i = 0, b = 0; i < n; i++) {
      const t = i / sr;
      b += (Math.random() * 2 - 1 - b) * 0.08;
      d[i] = b * exp(-t * 1.9) * (1 - i / n);
    }
  });

  const lim = N(DynamicsCompressorNode, { threshold: -8, knee: 6, ratio: 14, attack: 0.004, release: 0.3 }, ac.destination);
  const out = OUT = G(0, lim);
  const wet = N(ConvolverNode, { buffer: ir }, out);

  // Rain outside + moody room drone
  N(AudioBufferSourceNode, { buffer: rainBuf, loop: true }, BQ('bandpass', 720, 0.5, G(0.14, out, G(0.35, wet))));
  [55, 82.41, 110].forEach((f, i) => N(OscillatorNode, { type: i ? 'sine' : 'triangle', frequency: f }, G(0.018 - i * 0.003, out)));

  out.gain.setTargetAtTime(VOL, ac.currentTime, 0.8);

  const tone = (freq, dur, gain = 0.08, type = 'sine', pan = 0) => {
    const t = ac.currentTime;
    const p = N(StereoPannerNode, { pan: clamp(pan, -0.9, 0.9) }, out, G(0.8, wet));
    const g = G(0, p);
    const o = N(OscillatorNode, { type, frequency: freq }, g);
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(gain, t + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.stop(t + dur + 0.04);
  };

  return {
    tick(scrub = false) {
      tone(scrub ? 1280 : 880, 0.045, scrub ? 0.035 : 0.025, 'triangle');
    },
    scan(sense) {
      const base = { VISUAL: 523.25, STEP: 146.83, THERMAL: 392, SOUND: 659.25, SHADOW: 220, LOCK: 784 }[sense] || 440;
      tone(base, 0.55, 0.075, 'sine');
      tone(base * 1.5, 0.75, 0.04, 'triangle');
    },
    pulse(sense) {
      const f = { SOUND: 587.33, LOCK: 987.77, STEP: 110, THERMAL: 329.63 }[sense] || 440;
      tone(f, 0.24, 0.045, 'sine');
    },
    footstep() {
      tone(78 + Math.random() * 16, 0.055, 0.022, 'triangle');
    },
    torch() {
      tone(1040, 0.035, 0.03, 'sine');
    },
    solved() {
      [293.66, 369.99, 440, 587.33].forEach((f, i) => setTimeout(() => tone(f, 1.3, 0.07, 'sine'), i * 90));
    },
    wrong() {
      tone(138, 0.35, 0.09, 'sawtooth');
      tone(110, 0.45, 0.08, 'triangle');
    },
  };
}

function initAudio() {
  if (!AC) { AC = new AudioContext({ latencyHint: 'interactive' }); sfxNode = mkSound(AC); }
  if (AC.state === 'suspended' && !document.hidden) AC.resume();
}
const muteAudio = () => {
  muted = !muted;
  if (OUT && AC) OUT.gain.setTargetAtTime(muted ? 0 : VOL, AC.currentTime, 0.08);
};
document.addEventListener('visibilitychange', () => { if (AC) document.hidden ? AC.suspend() : AC.resume(); });
