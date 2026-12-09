"""Gera texturas auxiliares procedurais (decalques, cookie da lanterna, folhas) em PNG RGBA.

Uso: python tools/scripts/gen_textures.py game/assets/textures/generated
"""
import os, sys, struct, zlib
import numpy as np

rng = np.random.default_rng(7)


def write_png(path, rgba):
    rgba = np.clip(rgba, 0, 1)
    h, w, _ = rgba.shape
    data = (rgba * 255).astype(np.uint8)
    raw = b"".join(b"\x00" + data[y].tobytes() for y in range(h))
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def fbm(n, octaves=6, persistence=0.55, seed_shift=0):
    """Ruído fractal suave (value noise interpolado) n x n em [0,1]."""
    out = np.zeros((n, n))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = 2 ** (o + 2)
        grid = rng.random((cells + 1, cells + 1))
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
        v = (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy
        out += v * amp
        total += amp
        amp *= persistence
    return out / total


def radial(n):
    y, x = np.mgrid[0:n, 0:n]
    c = (n - 1) / 2
    return np.sqrt((x - c) ** 2 + (y - c) ** 2) / c


def main():
    out = os.path.abspath(sys.argv[1])
    N = 512

    # mancha de infiltração: anéis marrons com borda escura
    r = radial(N) + (fbm(N) - 0.5) * 0.5
    ring = np.exp(-((r % 0.22) - 0.2) ** 2 / 0.0006) * (r < 0.95)
    body = np.clip(1 - r, 0, 1) ** 0.7 * 0.55
    a = np.clip(body + ring * 0.5, 0, 1) * np.clip((1 - r) * 3, 0, 1)
    col = np.stack([0.33 + 0 * r, 0.24 + 0 * r, 0.13 + 0 * r], -1)
    write_png(os.path.join(out, "decal_water_stain.png"), np.dstack([col, a * 0.85]))

    # escorrimento de sujeira vertical (grime streaks)
    n2 = fbm(N, 5)
    y = np.linspace(0, 1, N)[:, None]
    streak = fbm(N, 3)[0:1, :].repeat(N, 0)
    streak = np.clip((streak - 0.45) * 4, 0, 1)
    a = streak * (1 - y) ** 0.6 * (0.6 + 0.4 * n2)
    edge = np.clip(np.minimum(np.linspace(0, 1, N), np.linspace(1, 0, N)) * 6, 0, 1)[None, :]
    a *= edge
    col = np.stack([0.12 + 0 * a, 0.10 + 0 * a, 0.08 + 0 * a], -1)
    write_png(os.path.join(out, "decal_grime.png"), np.dstack([col, np.clip(a, 0, 1) * 0.8]))

    # sujeira de piso (manchas escuras irregulares)
    n3 = fbm(N, 7)
    r = radial(N)
    a = np.clip((n3 - 0.42) * 3.0, 0, 1) * np.clip((1 - r) * 2.5, 0, 1)
    col = np.stack([0.16 + 0 * a, 0.13 + 0 * a, 0.10 + 0 * a], -1)
    write_png(os.path.join(out, "decal_floor_dirt.png"), np.dstack([col, a * 0.9]))

    # mofo esverdeado/preto
    n4 = fbm(N, 8, 0.6)
    a = np.clip((n4 - 0.48) * 5, 0, 1) * np.clip((1 - radial(N)) * 2, 0, 1)
    col = np.stack([0.06 + 0.05 * n4, 0.08 + 0.06 * n4, 0.05 + 0 * n4], -1)
    write_png(os.path.join(out, "decal_mold.png"), np.dstack([col, a * 0.9]))

    # rachaduras: caminhadas aleatórias ramificadas
    img = np.zeros((N, N))
    def crack(x, yy, ang, length, width, depth):
        for _ in range(int(length)):
            ang += rng.normal(0, 0.25)
            x += np.cos(ang) * 1.5
            yy += np.sin(ang) * 1.5
            xi, yi = int(x), int(yy)
            if 1 <= xi < N - 2 and 1 <= yi < N - 2:
                w = max(1, int(width))
                img[yi - w // 2: yi + w // 2 + 1, xi - w // 2: xi + w // 2 + 1] = 1
            width *= 0.997
            if depth < 3 and rng.random() < 0.012:
                crack(x, yy, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.2), length * 0.4, width * 0.7, depth + 1)
    for _ in range(3):
        crack(N / 2, N / 2, rng.uniform(0, 6.28), 260, 3, 0)
    col = np.stack([0.05 + 0 * img, 0.045 + 0 * img, 0.04 + 0 * img], -1)
    write_png(os.path.join(out, "decal_cracks.png"), np.dstack([col, img * 0.95]))

    # folhas secas espalhadas no chão
    img = np.zeros((N, N, 4))
    for _ in range(240):
        cx, cy = rng.uniform(20, N - 20, 2)
        L = rng.uniform(8, 20)
        W = L * rng.uniform(0.35, 0.55)
        ang = rng.uniform(0, np.pi)
        yy, xx = np.mgrid[int(cy - L):int(cy + L), int(cx - L):int(cx + L)]
        dx, dy = xx - cx, yy - cy
        u = dx * np.cos(ang) + dy * np.sin(ang)
        v = -dx * np.sin(ang) + dy * np.cos(ang)
        mask = (u / L) ** 2 + (v / W) ** 2 < 1
        ok = (yy >= 0) & (yy < N) & (xx >= 0) & (xx < N) & mask
        tone = rng.uniform(0.6, 1.1)
        c = np.array([0.36, 0.22, 0.10]) * tone if rng.random() < 0.8 else np.array([0.28, 0.25, 0.12]) * tone
        img[yy[ok], xx[ok], :3] = c * (0.85 + 0.3 * rng.random())
        img[yy[ok], xx[ok], 3] = 1
    write_png(os.path.join(out, "decal_leaves.png"), img)

    # pichação: traços de spray grossos com overspray
    for k, base in enumerate([(0.85, 0.15, 0.1), (0.1, 0.25, 0.8), (0.95, 0.85, 0.2)]):
        img = np.zeros((N, N))
        x, yy = N * 0.15, N * 0.5
        ang = 0.0
        for s in range(900):
            ang += rng.normal(0, 0.35)
            if rng.random() < 0.01:
                x, yy = rng.uniform(N * 0.1, N * 0.85), rng.uniform(N * 0.25, N * 0.75)
            x = np.clip(x + np.cos(ang) * 2.5, 20, N - 20)
            yy = np.clip(yy + np.sin(ang) * 2.5, 60, N - 60)
            r0 = 9
            ys, xs = np.mgrid[-r0:r0 + 1, -r0:r0 + 1]
            d = np.sqrt(xs ** 2 + ys ** 2) / r0
            blob = np.clip(1 - d, 0, 1) ** 0.5
            yi, xi = int(yy), int(x)
            img[yi - r0:yi + r0 + 1, xi - r0:xi + r0 + 1] = np.maximum(img[yi - r0:yi + r0 + 1, xi - r0:xi + r0 + 1], blob)
        noise = fbm(N, 6)
        a = np.clip(img * 1.4, 0, 1) * (0.75 + 0.25 * noise)
        col = np.stack([np.full((N, N), base[0]), np.full((N, N), base[1]), np.full((N, N), base[2])], -1)
        write_png(os.path.join(out, f"decal_graffiti_{k}.png"), np.dstack([col, a]))

    # cookie da lanterna: hotspot + anel + imperfeições do refletor
    M = 256
    r = radial(M)
    ang = np.arctan2(*np.mgrid[-1:1:M * 1j, -1:1:M * 1j])
    hot = np.exp(-(r / 0.28) ** 2) * 1.0
    spill = np.clip(1 - r, 0, 1) ** 1.3 * 0.45
    ringl = np.exp(-((r - 0.42) / 0.05) ** 2) * 0.22
    # sem raios radiais (ficavam marcados na parede); só manchas suaves de refletor velho
    v = np.clip((hot + spill + ringl) * (0.97 + 0.05 * fbm(M, 4)), 0, 1) * (r < 1)
    write_png(os.path.join(out, "flashlight_cookie.png"), np.dstack([v, v, v, np.ones_like(v)]))

    # folhagem (cartão com várias folhas, alpha) para árvores procedurais
    img = np.zeros((N, N, 4))
    for _ in range(170):
        cx, cy = rng.uniform(30, N - 30, 2)
        L = rng.uniform(16, 30)
        W = L * rng.uniform(0.35, 0.5)
        ang = rng.uniform(0, np.pi * 2)
        yy, xx = np.mgrid[int(cy - L):int(cy + L), int(cx - L):int(cx + L)]
        dx, dy = xx - cx, yy - cy
        u = dx * np.cos(ang) + dy * np.sin(ang)
        v = -dx * np.sin(ang) + dy * np.cos(ang)
        shape = (u / L) ** 2 + (v / (W * (1 - 0.6 * (u / L) ** 2 + 0.01))) ** 2
        mask = (shape < 1) & (np.abs(u) < L)
        ok = (yy >= 0) & (yy < N) & (xx >= 0) & (xx < N) & mask
        g = rng.uniform(0.7, 1.15)
        vein = np.clip(1 - np.abs(v[ok]) / 1.2, 0, 1) * 0.15
        img[yy[ok], xx[ok], 0] = (0.16 * g) + vein
        img[yy[ok], xx[ok], 1] = (0.24 * g) + vein
        img[yy[ok], xx[ok], 2] = (0.08 * g) + vein * 0.5
        img[yy[ok], xx[ok], 3] = 1
    write_png(os.path.join(out, "foliage_leaves.png"), img)

    # poeira/partícula suave
    M = 64
    r = radial(M)
    v = np.clip(1 - r, 0, 1) ** 2
    write_png(os.path.join(out, "dust_particle.png"), np.dstack([np.ones_like(v), np.ones_like(v), np.ones_like(v), v]))
    print("textures ok", out)


if __name__ == "__main__":
    main()
