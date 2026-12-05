// ============================================================================
// Procedural Web Audio: Tropical surf, waterfall mist, sword, cannon & chimes
// ============================================================================
let AC, OUT, muted = false;
export let sfx = null;
const VOL = 0.65;

function mkAudio(ac) {
  const sr = ac.sampleRate;
  const N = (C, o, ...to) => { const n = new C(ac, o); for (const d of to) n.connect(d); if (n.start) n.start(); return n; };
  const G = (gain, ...to) => N(GainNode, { gain }, ...to);
  const BQ = (type, frequency, Q, ...to) => N(BiquadFilterNode, { type, frequency, Q }, ...to);

  const nb = new AudioBuffer({ length: sr * 4, numberOfChannels: 1, sampleRate: sr });
  const d = nb.getChannelData(0);
  for (let i = 0, b = 0; i < d.length; i++) { b = (b + 0.03 * (Math.random() * 2 - 1)) / 1.03; d[i] = b * 2.8; }

  const lim = N(DynamicsCompressorNode, { threshold: -8, knee: 6, ratio: 14, attack: 0.005, release: 0.25 }, ac.destination);
  const out = OUT = G(0, lim);

  const surfG = G(0.10, out);
  const surfF = BQ('lowpass', 380, 0.7, surfG);
  N(AudioBufferSourceNode, { buffer: nb, loop: true }, surfF);
  N(OscillatorNode, { frequency: 0.14 }, G(170, surfF.frequency));
  N(OscillatorNode, { frequency: 0.14 }, G(0.04, surfG.gain));

  out.gain.setTargetAtTime(VOL, ac.currentTime, 0.6);

  const tone = (f, dur, g = 0.08, type = 'triangle', f2 = 0) => {
    const t = ac.currentTime;
    const gn = G(0, out);
    const o = N(OscillatorNode, { type, frequency: f }, gn);
    if (f2) o.frequency.exponentialRampToValueAtTime(Math.max(30, f2), t + dur);
    gn.gain.setValueAtTime(0, t);
    gn.gain.linearRampToValueAtTime(g, t + 0.01);
    gn.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.stop(t + dur + 0.03);
  };

  return {
    chop()    { tone(185, 0.09, 0.09, 'square', 85); },
    hit()     { tone(290, 0.11, 0.11, 'sawtooth', 95); },
    cannon()  { tone(130, 0.45, 0.18, 'sawtooth', 36); tone(75, 0.55, 0.14, 'triangle', 30); },
    quest()   { [392, 493.88, 587.33, 783.99].forEach((f, i) => setTimeout(() => tone(f, 0.45, 0.06, 'sine'), i * 75)); },
    talk()    { tone(340 + Math.random() * 80, 0.05, 0.03, 'sine'); },
    warn()    { tone(210, 0.35, 0.11, 'sawtooth', 140); },
    flare()   { tone(520, 0.35, 0.12, 'triangle', 980); },
    burn()       { tone(240 + Math.random() * 140, 0.08, 0.04, 'sawtooth', 120); },
    crack()      { tone(160, 0.25, 0.16, 'square', 55); },
    thunder()    { tone(68, 0.8, 0.2, 'sawtooth', 26); },
    whoosh()     { tone(320, 0.28, 0.08, 'sine', 120); },
    pickup()     { tone(440, 0.14, 0.08, 'triangle', 720); setTimeout(() => tone(660, 0.18, 0.07, 'sine', 880), 65); },
    roar()       { tone(92, 0.9, 0.22, 'sawtooth', 32); tone(140, 0.75, 0.12, 'triangle', 48); },
    dawn()       { [293.66, 369.99, 440, 587.33].forEach((f, i) => setTimeout(() => tone(f, 0.8, 0.06, 'sine'), i * 110)); },
    nightStart() { tone(110, 0.7, 0.14, 'triangle', 55); },
  };
}

export function setMuted(val) {
  muted = !!val;
  if (OUT && AC) OUT.gain.setTargetAtTime(muted ? 0 : VOL, AC.currentTime, 0.08);
  return muted;
}

export function initAudio(startMuted = muted) {
  muted = !!startMuted;
  if (!AC) { AC = new AudioContext({ latencyHint: 'interactive' }); sfx = mkAudio(AC); }
  if (AC.state === 'suspended' && !document.hidden) AC.resume();
  if (OUT) OUT.gain.setTargetAtTime(muted ? 0 : VOL, AC.currentTime, 0.08);
}

export function toggleMute() {
  initAudio(muted);
  return setMuted(!muted);
}

document.addEventListener('visibilitychange', () => { if (AC) document.hidden ? AC.suspend() : AC.resume(); });
