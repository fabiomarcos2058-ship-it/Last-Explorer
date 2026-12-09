# Corrige modelos Poly Haven (glTF 1k) cujas texturas difusas vieram em JPG (sem alfa):
# baixa o mapa difuso em PNG + mapa de alfa/opacidade (CC0, api.polyhaven.com), junta com ffmpeg
# (alphamerge) e aponta o glTF para o PNG, trocando BLEND por MASK (alpha scissor: mais barato,
# sem problemas de ordenação e com sombras). Materiais de vidro ficam como estão.
# Uso: python -I tools/scripts/fix_alpha_models.py <raiz_do_projeto>
import json, os, subprocess, sys, urllib.request

ROOT = sys.argv[1]
MODELS = os.path.join(ROOT, "game", "assets", "models", "polyhaven")
CACHE = os.path.join(ROOT, "downloads", "alpha_fix")
FFMPEG = os.path.join(ROOT, "tools", "ffmpeg", "ffmpeg.exe")
FFPROBE = os.path.join(ROOT, "tools", "ffmpeg", "ffprobe.exe")
UA = {"User-Agent": "LastExplorer-asset-fetch/1.0"}


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.loads(r.read().decode("utf-8"))


def download(url, dst):
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        return dst
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r, open(dst, "wb") as f:
        f.write(r.read())
    return dst


def has_alpha(path):
    out = subprocess.run([FFPROBE, "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=pix_fmt",
                          "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip()
    return "a" in out.replace("gray", "")  # rgba, ya8, ...


fixed = []
for asset in sorted(os.listdir(MODELS)):
    gpath = os.path.join(MODELS, asset, f"{asset}_1k.gltf")
    if not os.path.exists(gpath):
        continue
    with open(gpath, "r", encoding="utf-8") as f:
        g = json.load(f)
    targets = []
    for mi, m in enumerate(g.get("materials", [])):
        if "alphaMode" not in m or "glass" in m.get("name", "").lower():
            continue
        bct = m.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        if bct is None:
            continue
        img_i = g["textures"][bct["index"]]["source"]
        targets.append((mi, img_i))
    if not targets:
        continue
    files = get_json(f"https://api.polyhaven.com/files/{asset}")
    changed = False
    for mi, img_i in targets:
        uri = g["images"][img_i]["uri"]
        base = os.path.basename(uri)                        # <asset>_<part>_diff_1k.jpg
        stem = base.rsplit("_1k", 1)[0]                     # <asset>_<part>_diff
        key = stem[len(asset) + 1:] if stem.startswith(asset + "_") else stem
        # chaves possíveis na API
        diff_keys = [key, "Diffuse", "diff"]
        dk = next((k for k in diff_keys if k in files and "png" in files[k].get("1k", {})), None)
        if dk is None:
            print("sem PNG difuso:", asset, key)
            continue
        part = key[:-len("diff")] if key.endswith("diff") else ""
        alpha_keys = [part + "alpha", part + "opacity", "alpha", "Alpha", "opacity", "Opacity"]
        ak = next((k for k in alpha_keys if k in files and "png" in files[k].get("1k", {})), None)
        cache_dir = os.path.join(CACHE, asset)
        diff_png = download(files[dk]["1k"]["png"]["url"], os.path.join(cache_dir, f"{stem}_1k.png"))
        out_png = os.path.join(os.path.dirname(gpath), os.path.dirname(uri), f"{stem}_1k.png")
        if has_alpha(diff_png):
            src_desc = "difuso RGBA"
            subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-i", diff_png, "-pix_fmt", "rgba", out_png], check=True)
        elif ak is not None:
            alpha_png = download(files[ak]["1k"]["png"]["url"], os.path.join(cache_dir, f"{asset}_{ak}_1k.png"))
            src_desc = "difuso + " + ak
            subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-i", diff_png, "-i", alpha_png, "-filter_complex",
                            "[1:v]format=gray,scale=iw:ih[a];[0:v][a]alphamerge,format=rgba", out_png], check=True)
        else:
            print("sem alfa disponível:", asset, key)
            continue
        g["images"][img_i]["uri"] = os.path.dirname(uri) + "/" + os.path.basename(out_png)
        g["images"][img_i].pop("mimeType", None)
        mat = g["materials"][mi]
        mat["alphaMode"] = "MASK"
        mat["alphaCutoff"] = 0.45
        changed = True
        fixed.append(f"{asset}: {mat.get('name')} <- {src_desc}")
    if changed:
        with open(gpath, "w", encoding="utf-8") as f:
            json.dump(g, f, indent=1)

print("\n".join(fixed))
print("total:", len(fixed))
