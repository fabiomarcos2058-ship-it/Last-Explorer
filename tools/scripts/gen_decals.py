"""Decalques v2 (mais naturais que os da 1ª versão): infiltração com linha de maré irregular,
mofo pontilhado, rachaduras finas e contínuas, folhas secas com forma de folha, pichações de texto
com contorno, overspray, escorridos e desgaste.

Uso: python tools/scripts/gen_decals.py game/assets/textures/generated <pasta_das_mascaras>
(as máscaras vêm de tools/scripts/gen_graffiti_masks.ps1)
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_textures import write_png  # noqa: E402

rng = np.random.default_rng(1909)
N = 512


def value_noise(n, cells, seed):
    r = np.random.default_rng(seed)
    grid = r.random((cells + 1, cells + 1))
    grid[-1, :] = grid[0, :]
    grid[:, -1] = grid[:, 0]
    xs = np.linspace(0, cells, n, endpoint=False)
    i = xs.astype(int)
    f = xs - i
    f = f * f * (3 - 2 * f)
    a = grid[np.ix_(i, i)]
    b = grid[np.ix_(i, i + 1)]
    c = grid[np.ix_(i + 1, i)]
    d = grid[np.ix_(i + 1, i + 1)]
    fy = f[:, None]
    fx = f[None, :]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(n, base=4, octaves=6, pers=0.55, seed=0):
    out = np.zeros((n, n))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += value_noise(n, base * 2 ** o, seed * 31 + o) * amp
        tot += amp
        amp *= pers
    return out / tot


def blur(img, sigma):
    """Desfoque gaussiano por FFT com margem (sem dar a volta nas bordas)."""
    if sigma <= 0:
        return img
    p = int(sigma * 3) + 2
    a = np.pad(img, p, mode="constant")
    h, w = a.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    g = np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))
    out = np.real(np.fft.ifft2(np.fft.fft2(a) * g))
    return out[p:-p, p:-p]


def coords(n):
    y, x = np.mgrid[0:n, 0:n].astype(float)
    return x / (n - 1) * 2 - 1, y / (n - 1) * 2 - 1


def rgba(col, a):
    h, w = a.shape
    c = np.zeros((h, w, 4))
    for k in range(3):
        c[..., k] = col[k] if np.isscalar(col[k]) else col[k]
    c[..., 3] = np.clip(a, 0, 1)
    return c


def water_stain(out):
    x, y = coords(N)
    w1 = fbm(N, 3, 6, 0.55, 11) - 0.5
    w2 = fbm(N, 3, 6, 0.55, 12) - 0.5
    xx, yy = x + w1 * 0.55, y + w2 * 0.55
    r = np.sqrt(xx ** 2 + (yy * 1.08) ** 2)
    r = r * (1 + (fbm(N, 6, 5, 0.6, 13) - 0.5) * 0.35)
    edge = 0.78
    inside = np.clip((edge - r) / 0.025, 0, 1)
    # linha de maré: borda interna nítida e escura, que esmaece para dentro
    tide = np.exp(-((r - edge + 0.018) / 0.022) ** 2) * inside
    tide2 = np.exp(-((r - edge * 0.72) / 0.03) ** 2) * (fbm(N, 5, 4, 0.5, 14) > 0.48)
    body = inside * (0.16 + 0.22 * fbm(N, 8, 5, 0.6, 15)) * np.clip(r / edge, 0.2, 1) ** 1.5
    a = np.clip(body + tide * 0.55 + tide2 * 0.18, 0, 1)
    tone = 0.85 + 0.3 * fbm(N, 10, 4, 0.5, 16)
    col = (0.40 * tone, 0.31 * tone, 0.19 * tone)
    write_png(os.path.join(out, "decal_water_stain.png"), rgba(col, a * 0.8))


def mold(out):
    x, y = coords(N)
    w = fbm(N, 3, 5, 0.55, 21) - 0.5
    r = np.sqrt((x + w * 0.6) ** 2 + (y + (fbm(N, 3, 5, 0.55, 22) - 0.5) * 0.6) ** 2)
    density = np.clip(1.0 - r / 0.85, 0, 1) ** 0.8
    spots = fbm(N, 24, 4, 0.55, 23)
    a = np.clip((spots - (0.62 - density * 0.25)) * 7, 0, 1) * np.clip(density * 3, 0, 1)
    # esporos soltos em volta
    dots = (rng.random((N, N)) < 0.004 * np.clip(1.2 - r, 0, 1)).astype(float)
    dots = np.clip(blur(dots, 0.9) * 6, 0, 1)
    a = np.clip(a + dots * 0.7 + density * 0.12 * fbm(N, 6, 4, 0.5, 24), 0, 1)
    g = fbm(N, 12, 3, 0.5, 25)
    col = (0.035 + 0.05 * g, 0.045 + 0.06 * g, 0.03 + 0.02 * g)
    write_png(os.path.join(out, "decal_mold.png"), rgba(col, a * 0.92))


def stamp_line(img, pts, width, strength=1.0):
    """Desenha polilinha antialiasada (carimbo gaussiano a cada 0.5 px)."""
    for (x0, y0, w0), (x1, y1, w1) in zip(pts[:-1], pts[1:]):
        L = max(1, int(np.hypot(x1 - x0, y1 - y0) * 2))
        for t in np.linspace(0, 1, L, endpoint=False):
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            ww = (w0 + (w1 - w0) * t) * width
            r = int(ww * 2 + 2)
            xi, yi = int(x), int(y)
            if r <= xi < N - r and r <= yi < N - r:
                ys, xs = np.mgrid[yi - r:yi + r + 1, xi - r:xi + r + 1]
                d = np.hypot(xs - x, ys - y)
                v = np.clip(ww * 0.5 + 0.7 - d, 0, 1) * strength
                img[yi - r:yi + r + 1, xi - r:xi + r + 1] = np.maximum(img[yi - r:yi + r + 1, xi - r:xi + r + 1], v)


def cracks(out):
    img = np.zeros((N, N))

    def walk(x, y, ang, length, w, depth):
        pts = [(x, y, w)]
        for i in range(int(length)):
            ang += rng.normal(0, 0.16)
            step = 3.0
            x += np.cos(ang) * step
            y += np.sin(ang) * step
            w *= 0.992
            pts.append((x, y, w))
            if depth < 3 and rng.random() < 0.03:
                walk(x, y, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.1), length * rng.uniform(0.25, 0.5), w * 0.6, depth + 1)
            if not (8 < x < N - 8 and 8 < y < N - 8):
                break
        stamp_line(img, pts, 1.0)

    for k in range(2):
        walk(N / 2 + rng.normal(0, 20), N / 2 + rng.normal(0, 20), rng.uniform(0, np.pi * 2), 90, 2.4, 0)
    shade = blur(img, 1.6)
    a = np.clip(img * 0.9 + shade * 0.35, 0, 1)
    write_png(os.path.join(out, "decal_cracks.png"), rgba((0.05, 0.045, 0.04), a))


def leaves(out):
    S = 2  # supersample
    M = N * S
    col = np.zeros((M, M, 3))
    alpha = np.zeros((M, M))
    x, y = coords(M)
    dens = np.clip(1.0 - np.sqrt(x ** 2 + y ** 2) / 0.9, 0, 1) * fbm(M, 3, 4, 0.5, 31)
    palette = [(0.42, 0.26, 0.11), (0.36, 0.2, 0.08), (0.5, 0.36, 0.15), (0.3, 0.22, 0.12),
               (0.55, 0.42, 0.2), (0.24, 0.16, 0.08), (0.38, 0.3, 0.12)]
    placed = 0
    tries = 0
    while placed < 170 and tries < 4000:
        tries += 1
        cx, cy = rng.uniform(40, M - 40, 2)
        if rng.random() > dens[int(cy), int(cx)] * 1.6:
            continue
        placed += 1
        L = rng.uniform(16, 34) * S / 2 * 2
        W = L * rng.uniform(0.32, 0.5)
        ang = rng.uniform(0, np.pi * 2)
        r = int(L + 4)
        ys, xs = np.mgrid[int(cy) - r:int(cy) + r, int(cx) - r:int(cx) + r]
        dx, dy = xs - cx, ys - cy
        u = (dx * np.cos(ang) + dy * np.sin(ang)) / L
        v = (-dx * np.sin(ang) + dy * np.cos(ang))
        t = np.clip((u + 1) / 2, 0, 1)
        curl = 0.25 * u ** 2 * rng.uniform(-1, 1) * L
        half = W * np.sin(np.pi * t) ** 0.75 * (1 + 0.15 * np.sin(u * 9 + rng.uniform(0, 6)))
        mask = (np.abs(v - curl) < half) & (np.abs(u) < 1)
        stem = (u < -0.95) & (u > -1.25) & (np.abs(v - curl) < 1.2 * S)
        m = (mask | stem)
        ok = m & (ys >= 0) & (ys < M) & (xs >= 0) & (xs < M)
        base = np.array(palette[rng.integers(len(palette))]) * rng.uniform(0.75, 1.1)
        vein = np.clip(1 - np.abs(v - curl) / (1.0 * S), 0, 1) * 0.25
        shade = 0.82 + 0.25 * (v - curl)[ok] / (W + 1e-3)
        c = base[None, :] * shade[:, None] * (1 - vein[ok][:, None])
        col[ys[ok], xs[ok]] = c
        alpha[ys[ok], xs[ok]] = 1
    # reduz o supersample
    col = col.reshape(N, S, N, S, 3).mean((1, 3))
    alpha = alpha.reshape(N, S, N, S).mean((1, 3))
    # sombra de contato suave
    sh = np.clip(blur(alpha, 3.0) * 0.5, 0, 0.5)
    a = np.maximum(alpha, sh)
    c = np.where(alpha[..., None] > 0.01, col / np.maximum(alpha[..., None], 1e-3), 0.02)
    write_png(os.path.join(out, "decal_leaves.png"), np.dstack([np.clip(c, 0, 1), a]))


def graffiti(out, mask_dir):
    styles = [  # (tinta, contorno, overspray)
        ((0.08, 0.08, 0.09), None, 0.30),
        ((0.82, 0.82, 0.8), (0.07, 0.07, 0.08), 0.20),
        ((0.62, 0.08, 0.06), None, 0.25),
    ]
    for k in range(3):
        p = os.path.join(mask_dir, f"tag_{k}.raw")
        m = np.fromfile(p, dtype=np.uint8).reshape(N, N).astype(float) / 255.0
        paint, outline, spray = styles[k]
        # escorridos: a partir da base das letras, tinta descendo
        drips = np.zeros((N, N))
        bottom = (m > 0.5) & (np.roll(m, -1, 0) < 0.5)
        ys, xs = np.nonzero(bottom)
        for j in rng.choice(len(ys), size=min(len(ys), 16), replace=False):
            y0, x0 = ys[j], xs[j]
            L = rng.uniform(15, 70)
            w = rng.uniform(1.3, 2.4)
            pts = [(x0 + 0.5, y0, w), (x0 + 0.5 + rng.normal(0, 0.6), min(N - 6, y0 + L), w * 0.7)]
            stamp_line(drips, pts, 1.0)
            ye = int(min(N - 6, y0 + L))
            stamp_line(drips, [(x0 + 0.5, ye, w * 1.6), (x0 + 0.5, ye + 1, w * 1.6)], 1.0)
        fill = np.clip(m + drips, 0, 1)
        halo = np.clip(blur(m, 7.0) * 1.2, 0, 1) * spray
        a = np.maximum(fill, halo)
        col = np.zeros((N, N, 3)) + np.array(paint)
        if outline is not None:
            ring = np.clip(blur(m, 2.2) * 2.2, 0, 1) - m
            ring = np.clip(ring, 0, 1)
            a = np.maximum(a, ring)
            col = col * (1 - ring[..., None]) + np.array(outline) * ring[..., None]
        # desgaste: tinta falhada na textura da parede e desbotada
        wear = fbm(N, 16, 5, 0.6, 40 + k)
        a = a * np.clip(0.55 + (wear - 0.3) * 1.4, 0.25, 1.0)
        col = col * (0.85 + 0.25 * fbm(N, 8, 3, 0.5, 50 + k))[..., None]
        write_png(os.path.join(out, f"decal_graffiti_{k}.png"), np.dstack([np.clip(col, 0, 1), np.clip(a * 0.95, 0, 1)]))


def floor_dirt(out):
    x, y = coords(N)
    r = np.sqrt((x + (fbm(N, 3, 4, 0.5, 61) - 0.5) * 0.6) ** 2 + (y + (fbm(N, 3, 4, 0.5, 62) - 0.5) * 0.6) ** 2)
    n = fbm(N, 6, 7, 0.6, 63)
    a = np.clip((n - 0.38) * 2.2, 0, 1) * np.clip((0.95 - r) * 2.2, 0, 1)
    grit = (rng.random((N, N)) < 0.01).astype(float)
    a = np.clip(a * 0.8 + blur(grit, 0.6) * 2.0 * np.clip(1 - r, 0, 1), 0, 1)
    t = fbm(N, 10, 3, 0.5, 64)
    col = (0.17 + 0.05 * t, 0.14 + 0.04 * t, 0.11 + 0.03 * t)
    write_png(os.path.join(out, "decal_floor_dirt.png"), rgba(col, a * 0.85))


if __name__ == "__main__":
    out = os.path.abspath(sys.argv[1])
    masks = os.path.abspath(sys.argv[2])
    water_stain(out)
    mold(out)
    cracks(out)
    leaves(out)
    floor_dirt(out)
    graffiti(out, masks)
    print("decals ok", out)
