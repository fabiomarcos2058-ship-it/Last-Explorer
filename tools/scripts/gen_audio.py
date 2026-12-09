"""Gera os efeitos sonoros e ambientes do jogo de forma procedural (licença própria do projeto).

Uso: python tools/scripts/gen_audio.py game/assets/audio
Todos os sons são sintetizados (ruído filtrado, ressonâncias, envelopes); nenhum som externo é usado.
"""
import os, sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(1337)


def save(path, x, sr=SR):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * 0.89
    data = (x * 32767).astype(np.int16)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())


def shaped_noise(n, curve):
    """Ruído branco moldado no domínio da frequência; curve(freqs)->ganho."""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= curve(np.maximum(f, 1.0))
    return np.fft.irfft(spec, n)


def bandpass(f0, q):
    return lambda f: 1.0 / (1.0 + (q * (f / f0 - f0 / f)) ** 2)


def lowpass(fc, order=2):
    return lambda f: 1.0 / (1.0 + (f / fc) ** (2 * order)) ** 0.5


def highpass(fc, order=2):
    return lambda f: 1.0 / (1.0 + (fc / f) ** (2 * order)) ** 0.5


def env_ad(n, a, d):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), np.exp(-(t - a) / max(d, 1e-4)))
    return e


def smooth_random(n, rate_hz, lo=0.0, hi=1.0):
    pts = max(4, int(n / SR * rate_hz) + 2)
    v = rng.uniform(lo, hi, pts)
    xs = np.linspace(0, n, pts)
    return np.interp(np.arange(n), xs, v)


def loopify(x, fade=SR):
    """Faz crossfade do fim no início para loop sem emenda."""
    head = x[:fade].copy()
    tail = x[-fade:].copy()
    w = np.linspace(0, 1, fade)
    out = x[:-fade].copy()
    out[:fade] = head * w + tail * (1 - w)
    return out


def resonant_hit(n, freqs, decays, amps, noise_amt=0.3, noise_lp=3000):
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, d, a in zip(freqs, decays, amps):
        x += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    x += noise_amt * shaped_noise(n, lowpass(noise_lp)) * env_ad(n, 0.001, 0.02)
    return x


def footstep(surface, i):
    n = int(SR * 0.35)
    if surface == "concrete":
        x = shaped_noise(n, lambda f: bandpass(900 + 150 * i, 1.2)(f) + 0.3 * highpass(3000)(f)) * env_ad(n, 0.002, 0.035)
        x += 0.5 * shaped_noise(n, lowpass(250)) * env_ad(n, 0.004, 0.05)
        # grit
        grit = shaped_noise(n, highpass(4000)) * env_ad(n, 0.01, 0.08) * 0.25
        x += grit * (rng.random(n) > 0.7)
    elif surface == "wood":
        x = resonant_hit(n, [110 + 9 * i, 240 + 13 * i, 520], [0.06, 0.04, 0.02], [1.0, 0.5, 0.2], 0.6, 2500)
        if i % 2 == 0:  # rangido ocasional
            t = np.arange(n) / SR
            creak = np.sin(2 * np.pi * (380 + 60 * np.sin(2 * np.pi * 7 * t)) * t) * env_ad(n, 0.05, 0.08) * 0.12
            x += creak * shaped_noise(n, lowpass(2000)) * 0.6 + creak * 0.4
    elif surface == "debris":
        x = np.zeros(n)
        for k in range(14):
            p = int(rng.uniform(0, 0.12) * SR)
            m = int(SR * 0.04)
            if p + m < n:
                x[p:p + m] += shaped_noise(m, bandpass(rng.uniform(1500, 6000), 2)) * env_ad(m, 0.0005, 0.006) * rng.uniform(0.3, 1)
        x += 0.6 * shaped_noise(n, lowpass(300)) * env_ad(n, 0.003, 0.04)
    elif surface == "grass":
        x = shaped_noise(n, lambda f: bandpass(2500, 0.7)(f)) * env_ad(n, 0.03, 0.09) * 0.7
        x += 0.4 * shaped_noise(n, lowpass(200)) * env_ad(n, 0.01, 0.05)
    elif surface == "metal":
        x = resonant_hit(n, [420 + 20 * i, 1130, 2390, 3710], [0.12, 0.08, 0.05, 0.03], [0.6, 0.5, 0.3, 0.2], 0.5, 5000)
    else:  # gravel / asphalt
        x = shaped_noise(n, bandpass(1800, 0.8)) * env_ad(n, 0.004, 0.05)
        x += 0.5 * shaped_noise(n, lowpass(300)) * env_ad(n, 0.003, 0.04)
    return x


def creak(dur, base=300, wobble=40, rate=5):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = base + wobble * np.sin(2 * np.pi * rate * t) + 80 * smooth_random(n, 3, -1, 1)
    ph = 2 * np.cumsum(np.pi * f / SR)
    # trem de pulsos (atrito stick-slip) filtrado
    saw = (ph / (2 * np.pi)) % 1.0
    x = (saw - 0.5) * np.exp(-saw * 6)
    spec = np.fft.rfft(x)
    fr = np.fft.rfftfreq(n, 1 / SR)
    spec *= bandpass(900, 1.5)(np.maximum(fr, 1)) + 0.5 * bandpass(2400, 3)(np.maximum(fr, 1))
    x = np.fft.irfft(spec, n)
    e = np.minimum(1, t / 0.08) * np.minimum(1, (dur - t) / 0.15)
    return x * e * smooth_random(n, 6, 0.4, 1.0)


def main():
    out = os.path.abspath(sys.argv[1])
    j = lambda *p: os.path.join(out, *p)

    # --- ambientes (loops) ---
    n = SR * 24
    wind = shaped_noise(n, lambda f: lowpass(500, 1)(f) * highpass(40)(f))
    gust = smooth_random(n, 0.4, 0.15, 1.0) ** 2
    whistle = shaped_noise(n, bandpass(780, 18)) * smooth_random(n, 0.3, 0, 1) ** 4 * 0.15
    save(j("ambience", "wind_exterior.wav"), loopify(wind * gust + whistle))

    # noite: grilos + zumbido distante de trânsito
    t = np.arange(n) / SR
    crick = np.zeros(n)
    for k in range(6):
        fc = rng.uniform(3800, 4800)
        rate = rng.uniform(1.5, 3.0)
        gate = (np.sin(2 * np.pi * rate * t + k) > 0.6).astype(float)
        trill = (np.sin(2 * np.pi * 45 * t) > 0).astype(float)
        crick += np.sin(2 * np.pi * fc * t) * gate * trill * rng.uniform(0.05, 0.2) * smooth_random(n, 0.1, 0.3, 1)
    traffic = shaped_noise(n, lambda f: lowpass(180, 2)(f)) * smooth_random(n, 0.08, 0.3, 1.0)
    save(j("ambience", "night_exterior.wav"), loopify(crick * 0.5 + traffic * 1.2 + wind * gust * 0.3))

    # dia: pássaros distantes + vento + cidade
    birds = np.zeros(n)
    for k in range(30):
        p = int(rng.uniform(0, n - SR))
        m = int(SR * rng.uniform(0.08, 0.25))
        tt = np.arange(m) / SR
        f0 = rng.uniform(2500, 4500)
        chirp = np.sin(2 * np.pi * (f0 * tt + rng.uniform(-3000, 3000) * tt ** 2)) * np.sin(np.pi * tt / tt[-1])
        birds[p:p + m] += chirp * rng.uniform(0.05, 0.2)
    save(j("ambience", "day_exterior.wav"), loopify(birds + traffic * 1.0 + wind * gust * 0.5))

    # interior: tom de sala, zumbido grave, gotas distantes
    room = shaped_noise(n, lambda f: lowpass(220, 2)(f)) * 0.6
    hum = (np.sin(2 * np.pi * 60 * t) * 0.03 + np.sin(2 * np.pi * 120 * t) * 0.015) * smooth_random(n, 0.05, 0.2, 1)
    drips = np.zeros(n)
    for k in range(9):
        p = int(rng.uniform(0, n - SR))
        drips[p:p + int(SR * 0.3)] += resonant_hit(int(SR * 0.3), [rng.uniform(1200, 2200)], [0.03], [0.25], 0.05)
    save(j("ambience", "interior_room.wav"), loopify(room + hum + drips * 0.5 + wind * gust * 0.12))

    # porão: drone grave, gotejamento e canos
    drone = shaped_noise(n, bandpass(70, 3)) * smooth_random(n, 0.1, 0.4, 1.0)
    pipes = shaped_noise(n, bandpass(310, 25)) * smooth_random(n, 0.2, 0, 1) ** 3 * 0.4
    save(j("ambience", "basement.wav"), loopify(drone + pipes + drips * 1.2 + room * 0.5))

    # --- passos ---
    for s in ("concrete", "wood", "debris", "grass", "metal", "gravel"):
        for i in range(4):
            save(j("footsteps", f"{s}_{i}.wav"), footstep(s, i))

    # --- interação ---
    save(j("sfx", "door_open.wav"), np.concatenate([resonant_hit(int(SR * 0.12), [180, 420], [0.03, 0.02], [0.4, 0.2], 0.8, 4000), creak(1.1, 320, 60, 3)]))
    save(j("sfx", "door_open_b.wav"), np.concatenate([resonant_hit(int(SR * 0.1), [200, 470], [0.03, 0.02], [0.4, 0.2], 0.8, 4000), creak(0.8, 520, 90, 6)]))
    slam = resonant_hit(int(SR * 0.7), [85, 140, 330, 610], [0.18, 0.12, 0.06, 0.03], [1, 0.7, 0.3, 0.2], 1.0, 2500)
    save(j("sfx", "door_close.wav"), slam)
    save(j("sfx", "drawer_open.wav"), shaped_noise(int(SR * 0.5), bandpass(1400, 1.0)) * smooth_random(int(SR * 0.5), 40, 0.2, 1) * env_ad(int(SR * 0.5), 0.05, 0.25))
    save(j("sfx", "drawer_close.wav"), resonant_hit(int(SR * 0.35), [260, 700], [0.05, 0.03], [0.6, 0.3], 0.7, 3500))
    save(j("sfx", "pickup.wav"), resonant_hit(int(SR * 0.25), [900, 1500], [0.03, 0.02], [0.3, 0.2], 0.5, 6000))
    click_n = int(SR * 0.08)
    save(j("sfx", "flashlight_click.wav"), resonant_hit(click_n, [2900, 4100], [0.006, 0.004], [0.5, 0.4], 0.8, 9000))
    sh_n = int(SR * 0.35)
    shutter = resonant_hit(sh_n, [3200], [0.004], [0.4], 1.0, 9000)
    shutter[int(SR * 0.12):] += resonant_hit(sh_n - int(SR * 0.12), [2600], [0.005], [0.4], 1.0, 9000)
    save(j("sfx", "camera_shutter.wav"), shutter)
    save(j("sfx", "land.wav"), footstep("concrete", 0) * 1.0 + footstep("debris", 1) * 0.7)
    save(j("sfx", "locked.wav"), resonant_hit(int(SR * 0.3), [700, 1650, 2300], [0.04, 0.02, 0.02], [0.5, 0.3, 0.2], 0.6, 5000))

    # --- terror (sutil) ---
    knock = np.zeros(int(SR * 2.2))
    for k, p in enumerate((0.0, 0.42, 0.78)):
        h = resonant_hit(int(SR * 0.5), [95, 180, 410], [0.09, 0.05, 0.02], [1, 0.5, 0.2], 0.9, 1500)
        s = int(p * SR)
        knock[s:s + len(h)] += h
    save(j("horror", "knock_distant.wav"), knock)

    steps = np.zeros(int(SR * 4.5))
    for k in range(7):
        h = footstep("wood", k % 4)
        s = int((0.15 + k * 0.58) * SR)
        steps[s:s + len(h)] += h * (0.6 + 0.4 * np.sin(k))
    steps = np.fft.irfft(np.fft.rfft(steps) * lowpass(700)(np.maximum(np.fft.rfftfreq(len(steps), 1 / SR), 1)), len(steps))
    save(j("horror", "footsteps_above.wav"), steps)

    wn = int(SR * 2.6)
    tt = np.arange(wn) / SR
    formant = shaped_noise(wn, lambda f: bandpass(1100, 4)(f) + bandpass(2600, 5)(f) * 0.6 + highpass(5000)(f) * 0.3)
    syll = (np.sin(2 * np.pi * 3.2 * tt) * 0.5 + 0.5) ** 2 * np.minimum(1, tt / 0.3) * np.minimum(1, (tt[-1] - tt) / 0.6)
    save(j("horror", "whisper.wav"), formant * syll)

    bang = resonant_hit(int(SR * 2.5), [62, 143, 297, 820, 1310], [0.6, 0.5, 0.3, 0.2, 0.15], [1, 0.8, 0.5, 0.3, 0.2], 1.0, 1200)
    bang = np.fft.irfft(np.fft.rfft(bang) * lowpass(900)(np.maximum(np.fft.rfftfreq(len(bang), 1 / SR), 1)), len(bang))
    save(j("horror", "metal_bang_distant.wav"), bang)

    sn = int(SR * 3.0)
    st = np.arange(sn) / SR
    sting = sum(np.sin(2 * np.pi * f * st) for f in (55, 58.3, 110.5, 164)) * np.minimum(1, st / 1.5) * np.minimum(1, (3 - st) / 1.0)
    save(j("horror", "low_drone.wav"), sting + shaped_noise(sn, bandpass(90, 2)) * 0.5)

    bn = int(SR * 3.0)
    bt = np.arange(bn) / SR
    breath_env = np.clip(np.sin(2 * np.pi * 0.45 * bt), 0, 1) ** 1.5
    save(j("horror", "breath.wav"), shaped_noise(bn, lambda f: bandpass(700, 1.2)(f) + 0.5 * bandpass(1900, 2)(f)) * breath_env)

    rn = int(SR * 2.0)
    radio = shaped_noise(rn, bandpass(2000, 0.6)) * smooth_random(rn, 25, 0.2, 1) * 0.6
    rt = np.arange(rn) / SR
    radio += np.sin(2 * np.pi * 440 * rt) * (np.sin(2 * np.pi * 1.5 * rt) > 0.7) * 0.15
    save(j("horror", "radio_static.wav"), radio)

    save(j("horror", "door_creak_slow.wav"), creak(3.2, 240, 30, 1.2))
    save(j("horror", "door_slam_distant.wav"), np.fft.irfft(np.fft.rfft(slam) * lowpass(500)(np.maximum(np.fft.rfftfreq(len(slam), 1 / SR), 1)), len(slam)))
    print("audio ok:", out)


if __name__ == "__main__":
    main()
