"""Gera o ícone do Last Explorer (feixe de lanterna revelando um vão de porta com uma silhueta).

Uso: python tools/scripts/gen_icon.py <saida_png_256> <saida_ico>
O .ico contém 16, 24, 32, 48, 64, 128 e 256 px (cada tamanho renderizado direto, com supersampling).
"""
import struct, sys, zlib
import numpy as np


def render(n: int, ss: int = 4) -> np.ndarray:
    m = n * ss
    y, x = np.mgrid[0:m, 0:m].astype(np.float64)
    u = (x + 0.5) / m          # 0..1 esquerda->direita
    v = (y + 0.5) / m          # 0..1 cima->baixo
    rgb = np.zeros((m, m, 3))
    # fundo: quase preto, levemente azulado em cima
    rgb[:] = np.stack([0.035 + 0.02 * (1 - v), 0.038 + 0.025 * (1 - v), 0.05 + 0.04 * (1 - v)], -1)
    # feixe: cone vindo do canto inferior esquerdo apontando para o centro-direita
    ox, oy = 0.08, 1.02
    dx, dy = 0.62 - ox, 0.42 - oy
    L = np.hypot(dx, dy); dx /= L; dy /= L
    px, py = u - ox, v - oy
    along = px * dx + py * dy
    perp = np.abs(px * -dy + py * dx)
    width = 0.07 + along * 0.42
    beam = np.clip(1 - perp / np.maximum(width, 1e-6), 0, 1) ** 1.1 * (along > 0)
    beam *= np.exp(-np.maximum(along - 0.55, 0) * 2.2)
    hot = np.exp(-((u - 0.6) ** 2 + (v - 0.48) ** 2) / 0.075)       # mancha quente onde o feixe bate
    warm = np.array([1.0, 0.86, 0.62])
    light = beam[..., None] * 1.25 + hot[..., None] * 1.1
    # parede iluminada (reboco), com textura sutil
    rng = np.random.default_rng(3)
    noise = rng.random((m, m)) * 0.08
    wall = np.array([0.62, 0.58, 0.52])
    rgb = rgb + (wall * (0.85 + noise[..., None])) * light * warm
    # vão da porta (retângulo escuro com topo em arco) recortado na área iluminada
    cx, top, bot, hw = 0.62, 0.24, 0.86, 0.13
    arch = (np.abs(u - cx) < hw) & (v < bot) & ((v > top + hw) | (((u - cx) ** 2 + (v - (top + hw)) ** 2) < hw * hw))
    rgb[arch] = rgb[arch] * 0.16 + np.array([0.012, 0.012, 0.016])
    # silhueta dentro do vão: cabeça + ombros, só um pouco mais escura/levemente visível pelo contorno
    head = ((u - cx) ** 2 + (v - 0.5) ** 2) < 0.035 ** 2
    body = (np.abs(u - cx) < 0.06 + (v - 0.55) * 0.35) & (v > 0.545) & (v < bot)
    fig = (head | body) & arch
    rgb[fig] = np.array([0.0, 0.0, 0.0])
    rim = arch & ~fig & ((((u - cx) ** 2 + (v - 0.5) ** 2) < 0.042 ** 2) | ((np.abs(u - cx) < 0.068 + (v - 0.55) * 0.35) & (v > 0.54)))
    rgb[rim] += np.array([0.10, 0.085, 0.07])
    # moldura do vão
    frame = (np.abs(u - cx) < hw + 0.025) & (v < bot) & (v > top - 0.02) & ~arch
    frame &= ((np.abs(np.abs(u - cx) - hw - 0.012) < 0.013) & (v > top + hw)) | (np.abs(np.hypot(u - cx, v - top - hw) - hw - 0.012) < 0.013) & (v <= top + hw)
    rgb[frame] = rgb[frame] * 0.55
    # chão
    floor = v > bot
    rgb[floor] = rgb[floor] * 0.7 + np.array([0.02, 0.02, 0.02])
    # vinheta
    r2 = (u - 0.55) ** 2 + (v - 0.5) ** 2
    rgb *= np.clip(1.2 - r2 * 1.3, 0.3, 1.0)[..., None]
    # quadrado arredondado com alfa
    rad = 0.16
    qx = np.maximum(np.abs(u - 0.5) - (0.5 - rad), 0)
    qy = np.maximum(np.abs(v - 0.5) - (0.5 - rad), 0)
    alpha = (np.hypot(qx, qy) <= rad).astype(np.float64)
    # borda fina clara
    edge = (np.hypot(qx, qy) > rad - 0.012) & (alpha > 0)
    rgb[edge & (np.hypot(qx, qy) > 0)] += 0.05
    out = np.concatenate([np.clip(rgb, 0, 1) ** (1 / 1.0), alpha[..., None]], -1)
    out = out.reshape(n, ss, n, ss, 4).mean(axis=(1, 3))
    return (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)


def png_bytes(img: np.ndarray) -> bytes:
    h, w, _ = img.shape
    raw = b"".join(b"\x00" + img[i].tobytes() for i in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main() -> None:
    png_out, ico_out = sys.argv[1], sys.argv[2]
    sizes = [16, 24, 32, 48, 64, 128, 256]
    pngs = {s: png_bytes(render(s, 8 if s <= 64 else 4)) for s in sizes}
    with open(png_out, "wb") as f:
        f.write(pngs[256])
    header = struct.pack("<HHH", 0, 1, len(sizes))
    entries, data, off = b"", b"", 6 + 16 * len(sizes)
    for s in sizes:
        d = pngs[s]
        entries += struct.pack("<BBBBHHII", s % 256, s % 256, 0, 0, 1, 32, len(d), off)
        data += d
        off += len(d)
    with open(ico_out, "wb") as f:
        f.write(header + entries + data)
    print("ok", png_out, ico_out)


if __name__ == "__main__":
    main()
