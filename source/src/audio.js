// ============================================================================
// Sample-free Web Audio: Ocean waves, campfire, chops, blades, cannons & story
// ============================================================================
let AC, OUT, muted = false, sfx = null;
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

  // Rolling ocean surf
  const surfG = G(0.11, out);
  const surfF = BQ('lowpass', 360, 0.7, surfG);
  N(AudioBufferSourceNode, { buffer: nb, loop: true }, surfF);
  N(OscillatorNode, { frequency: 0.14 }, G(180, surfF.frequency));
  N(OscillatorNode, { frequency: 0.14 }, G(0.05, surfG.gain));

  out.gain.setTargetAtTime(VOL, ac.currentTime, 0.6);

  const tone = (f, dur, g = 0.08, type = 'triangle', f2 = 0) => {
    const t = ac.currentTime;
    const gn = G(0, out);
    const o = N(OscillatorNode, { type, frequency: f }, gn);
    if (f2) o.frequency.exponentialRampToValueAtTime(max(30, f2), t + dur);
    gn.gain.setValueAtTime(0, t);
    gn.gain.linearRampToValueAtTime(g, t + 0.01);
    gn.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.stop(t + dur + 0.03);
  };

  return {
    chop() { tone(190, 0.09, 0.09, 'square', 85); },
    hit() { tone(260, 0.11, 0.10, 'sawtooth', 90); },
    cannon() { tone(130, 0.45, 0.18, 'sawtooth', 36); tone(75, 0.55, 0.14, 'triangle', 30); },
    step() { tone(95 + Math.random() * 20, 0.04, 0.025, 'triangle', 60); },
    chime() { [440, 554.37, 659.25, 880].forEach((f, i) => setTimeout(() => tone(f, 0.35, 0.055, 'sine'), i * 65)); },
    warn() { tone(220, 0.25, 0.09, 'sawtooth', 160); },
  };
}

function initAudio() {
  if (!AC) { AC = new AudioContext({ latencyHint: 'interactive' }); sfx = mkAudio(AC); }
  if (AC.state === 'suspended' && !document.hidden) AC.resume();
}
function toggleMute() {
  initAudio();
  muted = !muted;
  if (OUT && AC) OUT.gain.setTargetAtTime(muted ? 0 : VOL, AC.currentTime, 0.08);
  return muted;
}
document.addEventListener('visibilitychange', () => { if (AC) document.hidden ? AC.suspend() : AC.resume(); });
