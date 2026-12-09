"""Sons de terror da fase 2 (escalada): susto, passos atrás, batidas próximas, coração, zumbido da
lanterna morrendo e apito de trem distante. Sintetizados, licença própria do projeto.

Uso: python tools/scripts/gen_audio_horror.py game/assets/audio
Reaproveita as funções de gen_audio.py, mas com semente própria (não altera os sons já gerados).
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_audio as ga

ga.rng = np.random.default_rng(4242)
SR = ga.SR


def lp(x, fc):
    return np.fft.irfft(np.fft.rfft(x) * ga.lowpass(fc)(np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)), len(x))


def room_tail(x, dur=1.6, amt=0.35):
    """Cauda de reverberação barata: ruído decaindo convolvido via FFT."""
    n = int(SR * dur)
    ir = ga.shaped_noise(n, ga.lowpass(2500)) * np.exp(-np.arange(n) / SR / (dur * 0.25))
    ir[0] = 0
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    y = y / (np.max(np.abs(y)) or 1) * np.max(np.abs(x))
    out = np.zeros(m)
    out[:len(x)] += x
    return out + y * amt


def main():
    out = os.path.abspath(sys.argv[1])
    j = lambda *p: os.path.join(out, *p)

    # susto: ataque metálico + cluster dissonante subindo + ruído
    n = int(SR * 2.8)
    t = np.arange(n) / SR
    hit = ga.resonant_hit(n, [73, 151, 311, 777, 1667], [0.9, 0.6, 0.4, 0.25, 0.15], [1, 0.8, 0.6, 0.4, 0.3], 1.4, 6000)
    cluster = sum(np.sin(2 * np.pi * f * (1 + 0.04 * t) * t) for f in (220, 233, 247, 466, 494)) * np.exp(-t / 1.4) * 0.35
    screech = ga.shaped_noise(n, ga.bandpass(3200, 3)) * ga.env_ad(n, 0.01, 0.5) * 0.5
    ga.save(j("horror", "sting.wav"), room_tail(hit + cluster + screech, 1.8, 0.4))

    # passos atrás (andando e acelerando), concreto
    steps = np.zeros(int(SR * 3.4))
    times = [0.0, 0.55, 1.05, 1.5, 1.88, 2.2, 2.48, 2.72]
    for k, p in enumerate(times):
        h = ga.footstep("concrete", k % 4) * (0.5 + 0.07 * k)
        s = int(p * SR)
        steps[s:s + len(h)] += h[:len(steps) - s]
    ga.save(j("horror", "steps_behind.wav"), room_tail(steps, 1.2, 0.3))

    # batidas na parede, perto (três, secas, com corpo)
    knock = np.zeros(int(SR * 2.4))
    for k, p in enumerate((0.0, 0.33, 0.62)):
        h = ga.resonant_hit(int(SR * 0.6), [88, 170, 395, 900], [0.12, 0.07, 0.03, 0.015], [1, 0.6, 0.3, 0.15], 1.0, 3500)
        s = int(p * SR)
        knock[s:s + len(h)] += h * (1.0 if k < 2 else 1.25)
    ga.save(j("horror", "knock_close.wav"), room_tail(knock, 1.0, 0.25))

    # batimento cardíaco (loop de 4 s, ~75 bpm)
    n = SR * 4
    hb = np.zeros(n)
    for b in np.arange(0, 4, 0.8):
        for off, a in ((0.0, 1.0), (0.18, 0.7)):
            s = int((b + off) * SR)
            h = ga.resonant_hit(int(SR * 0.25), [48, 62], [0.06, 0.04], [a, a * 0.6], 0.2, 200)
            hb[s:s + len(h)] += h[:n - s]
    ga.save(j("horror", "heartbeat.wav"), lp(hb, 160))

    # zumbido elétrico da lanterna morrendo
    n = int(SR * 1.2)
    t = np.arange(n) / SR
    buzz = (np.sign(np.sin(2 * np.pi * 120 * t)) * 0.3 + np.sin(2 * np.pi * 240 * t) * 0.2) * ga.smooth_random(n, 30, 0, 1) ** 2
    buzz *= np.minimum(1, (1.2 - t) / 0.4)
    ga.save(j("horror", "buzz.wav"), lp(buzz, 3000))

    # apito de trem ao longe (três tons, vibrato leve, muito filtrado)
    n = int(SR * 5.0)
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.5) * np.minimum(1, np.maximum(0, (4.2 - t)) / 1.2)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t)
    wh = sum(a * np.sin(2 * np.pi * f * vib * t) for f, a in ((311, 1.0), (370, 0.8), (466, 0.6)))
    wh += ga.shaped_noise(n, ga.bandpass(900, 2)) * 0.25
    ga.save(j("horror", "train_whistle.wav"), room_tail(lp(wh * env, 1100), 3.0, 0.6))
    print("audio horror ok:", out)


if __name__ == "__main__":
    main()
