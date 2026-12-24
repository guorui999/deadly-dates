// 《七日情债：残光》升级版混合音频引擎：真实多轨 MP3 配乐/音效 + Web Audio 动态心跳与光束共鸣
window.DeadlyAudio = (() => {
  let ctx = null;
  let master = null;
  let enabled = true;
  let pinOsc = null;
  let pinGain = null;
  let hbTimer = 0;
  let isPlaying = false;
  let isPaused = false;
  let currentBgmKey = '';
  let bgmAudio = null;

  const BGM_URLS = {
    domestic: './assets/audio/bgm_domestic.mp3',
    tense: './assets/audio/bgm_tense.mp3',
    abyss: './assets/audio/bgm_abyss.mp3'
  };

  const SFX_URLS = {
    flash_burst: './assets/audio/sfx_flash_burst.mp3',
    perfect_counter: './assets/audio/sfx_perfect_counter.mp3',
    mirror_seal: './assets/audio/sfx_mirror_seal.mp3',
    jumpscare: './assets/audio/sfx_jumpscare.mp3'
  };

  const sfxPool = {};

  function ensure() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return false;
      ctx = new AC();
      master = ctx.createGain();
      master.gain.value = enabled ? 0.65 : 0.0;
      master.connect(ctx.destination);

      pinGain = ctx.createGain();
      pinGain.gain.value = 0.0;
      pinOsc = ctx.createOscillator();
      pinOsc.type = 'sine';
      pinOsc.frequency.value = 920;
      pinOsc.connect(pinGain);
      pinGain.connect(master);
      pinOsc.start();
    }
    if (ctx.state === 'suspended') {
      ctx.resume().catch(() => {});
    }
    return true;
  }

  function playSfxFile(key, volume = 0.72) {
    if (!enabled) return;
    const url = SFX_URLS[key];
    if (!url) return;
    try {
      const a = new Audio(url);
      a.volume = volume;
      a.play().catch(() => {});
      sfxPool[key] = a;
    } catch (_) {}
  }

  function startAmbience(day = 1) {
    ensure();
    isPlaying = true;
    const key = day >= 6 ? 'abyss' : (day >= 4 ? 'tense' : 'domestic');
    if (bgmAudio && currentBgmKey === key) {
      bgmAudio.volume = enabled ? 0.42 : 0.0;
      if (bgmAudio.paused) bgmAudio.play().catch(() => {});
      return;
    }
    if (bgmAudio) {
      try { bgmAudio.pause(); } catch (_) {}
    }
    currentBgmKey = key;
    bgmAudio = new Audio(BGM_URLS[key]);
    bgmAudio.loop = true;
    bgmAudio.volume = enabled ? 0.42 : 0.0;
    bgmAudio.play().catch(() => {});
  }

  function stopAmbience() {
    isPlaying = false;
    if (bgmAudio) {
      try { bgmAudio.pause(); } catch (_) {}
    }
    if (ctx && pinGain) {
      pinGain.gain.setTargetAtTime(0.0, ctx.currentTime, 0.12);
    }
  }

  function setEnabled(on) {
    enabled = !!on;
    if (master && ctx) {
      master.gain.setTargetAtTime(enabled ? 0.65 : 0.0, ctx.currentTime, 0.08);
    }
    if (bgmAudio) {
      bgmAudio.volume = enabled ? 0.42 : 0.0;
    }
  }

  function setPaused(p) {
    isPaused = !!p;
    if (bgmAudio && enabled) bgmAudio.volume = isPaused ? 0.10 : 0.42;
    if (ctx && pinGain && isPaused) pinGain.gain.setTargetAtTime(0.0, ctx.currentTime, 0.06);
  }

  function updateRealtime(dt, tension, pinned) {
    if (!ctx || !enabled || !isPlaying || isPaused || ctx.state !== 'running') return;
    const t = Math.max(0, Math.min(1, tension));
    const now = ctx.currentTime;
    if (pinGain) {
      pinGain.gain.setTargetAtTime(pinned ? 0.036 : 0.0, now, 0.08);
      if (pinned) pinOsc.frequency.setTargetAtTime(880 + Math.sin(now * 24) * 38, now, 0.04);
    }
    if (bgmAudio && enabled) {
      bgmAudio.volume = 0.36 + t * 0.18;
    }
    if (t > 0.22) {
      hbTimer -= dt;
      if (hbTimer <= 0) {
        _heartbeat(0.10 + t * 0.22);
        hbTimer = Math.max(0.34, 1.12 - t * 0.76);
      }
    } else {
      hbTimer = 0.2;
    }
  }

  function _heartbeat(vol) {
    const now = ctx.currentTime;
    [0, 0.17].forEach((offset, idx) => {
      const o = ctx.createOscillator();
      const g = ctx.createGain();
      o.type = 'sine';
      o.frequency.setValueAtTime(idx === 0 ? 64 : 52, now + offset);
      o.frequency.exponentialRampToValueAtTime(28, now + offset + 0.14);
      g.gain.setValueAtTime(vol * (idx === 0 ? 1.0 : 0.72), now + offset);
      g.gain.exponentialRampToValueAtTime(0.0001, now + offset + 0.16);
      o.connect(g);
      g.connect(master);
      o.start(now + offset);
      o.stop(now + offset + 0.18);
    });
  }

  function tone(freq, dur = 0.15, type = 'sine', vol = 0.08, endFreq = null) {
    if (!enabled || !ensure() || ctx.state !== 'running') return;
    const now = ctx.currentTime;
    const o = ctx.createOscillator();
    const g = ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(freq, now);
    o.frequency.exponentialRampToValueAtTime(Math.max(25, endFreq || freq * 0.65), now + dur);
    g.gain.setValueAtTime(vol, now);
    g.gain.exponentialRampToValueAtTime(0.0001, now + dur);
    o.connect(g);
    g.connect(master);
    o.start(now);
    o.stop(now + dur + 0.02);
  }

  return {
    wake: ensure,
    startAmbience,
    stopAmbience,
    setEnabled,
    setPaused,
    updateRealtime,
    playBattery: () => { tone(523.25, 0.14, 'sine', 0.08, 783.99); setTimeout(() => tone(1046.5, 0.24, 'triangle', 0.07, 1174.66), 70); },
    playClue: () => { tone(660, 0.22, 'sine', 0.09, 880); setTimeout(() => tone(987, 0.32, 'triangle', 0.07, 1046), 75); },
    playFlashBurst: (perfect = false) => { playSfxFile(perfect ? 'perfect_counter' : 'flash_burst', 0.82); },
    playMirrorSeal: () => { playSfxFile('mirror_seal', 0.78); },
    playTrap: () => { tone(140, 0.35, 'sawtooth', 0.14, 48); },
    playUnlock: () => { [440, 554.37, 659.25].forEach((f, i) => setTimeout(() => tone(f, 0.38, 'triangle', 0.08, f * 1.02), i * 95)); },
    playChoice: () => { tone(392, 0.14, 'triangle', 0.07, 440); },
    playStep: (sprint) => { tone(sprint ? 120 : 88, 0.055, 'triangle', sprint ? 0.04 : 0.022, 42); },
    playJumpscare: () => { playSfxFile('jumpscare', 0.88); },
    playDawnWin: () => { [293.66, 369.99, 440.0, 587.33, 739.99].forEach((f, i) => setTimeout(() => tone(f, 1.8, 'sine', 0.08, f * 1.005), i * 160)); }
  };
})();
