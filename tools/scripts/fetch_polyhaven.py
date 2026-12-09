"""Baixa texturas PBR e modelos glTF do Poly Haven (CC0) e registra créditos.

Uso:  python -I tools/scripts/fetch_polyhaven.py <raiz_do_projeto_godot>
Saída:
  game/assets/textures/polyhaven/<id>/<id>_{diff,nor_gl,arm}_2k.jpg
  game/assets/models/polyhaven/<id>/<id>_1k.gltf (+ bin + texturas)
  docs/CREDITS_polyhaven.json
"""
import json, os, sys, urllib.request, concurrent.futures as cf

API = "https://api.polyhaven.com"
UA = {"User-Agent": "LastExplorer-asset-fetcher/1.0"}

TEXTURES = {
    # paredes internas
    "peeling_painted_wall": "Reboco com tinta descascando (corredores do banco)",
    "worn_plaster_wall": "Reboco gasto creme",
    "worn_cracked_plaster": "Reboco rachado",
    "damaged_plaster": "Reboco danificado / buracos",
    "decrepit_wallpaper": "Papel de parede deteriorado",
    "painted_brick": "Tijolo pintado (porões)",
    "concrete_block_wall": "Bloco de concreto (beco / porão)",
    # fachadas
    "red_brick_03": "Tijolo vermelho (pilares do banco)",
    "yellow_bricks": "Tijolo bege (fachada do edifício arcade)",
    "worn_brick_wall": "Tijolo velho",
    "white_sandstone_blocks_02": "Pedra clara (frisos / cornijas)",
    # pisos
    "old_wood_floor": "Assoalho antigo",
    "wood_floor_worn": "Assoalho gasto",
    "concrete_floor_worn_001": "Piso de concreto gasto",
    "damaged_concrete_floor": "Concreto danificado",
    "worn_tile_floor": "Piso de ladrilho gasto",
    "old_linoleum_flooring_01": "Linóleo velho",
    "dirty_carpet": "Carpete sujo",
    "marble_tiles": "Mármore (hall do banco)",
    # madeira / metal
    "dark_wooden_planks": "Madeira escura (portas, corrimãos)",
    "wood_peeling_paint_weathered": "Madeira com tinta descascando",
    "weathered_planks": "Tábuas/compensado tapando aberturas",
    "rusty_metal_02": "Metal enferrujado",
    "rusty_painted_metal": "Metal pintado enferrujado (cofres, portas)",
    "metal_plate": "Chapa metálica",
    "painted_metal_shutter": "Porta de enrolar pintada",
    # exterior
    "asphalt_02": "Asfalto",
    "dirty_concrete": "Calçada de concreto suja",
    "sparse_grass": "Grama rala (terrenos baldios)",
    "forest_floor": "Chão de floresta",
    "gravel_floor": "Cascalho",
    "bark_brown_02": "Casca de árvore",
}

MODELS = [
    # móveis
    "ArmChair_01", "WoodenChair_01", "SchoolChair_01", "SchoolDesk_01", "WoodenTable_01",
    "metal_office_desk", "drawer_cabinet", "old_bed_frame", "vintage_cabinet_01",
    "painted_wooden_cabinet", "wooden_bookshelf_worn", "Sofa_01", "ClassicNightstand_01",
    "steel_frame_shelves_01", "worn_metal_rack", "plastic_monobloc_chair_01", "wheelchair_01",
    "metal_stool_01", "CashRegister_01",
    # objetos / entulho
    "cardboard_box_01", "Barrel_01", "metal_trash_can", "trashbag", "plastic_crate_01",
    "wooden_crate_01", "can_rusted", "old_tyre", "vintage_suitcase", "cement_bag",
    "plastic_bottle_gallon", "wooden_bucket_01", "Television_01", "vintage_radio_transceiver",
    "book_encyclopedia_set_01", "clipboard", "wooden_ladder", "plastic_broom",
    "spray_paint_bottles", "street_rat", "old_gas_mask", "medical_box", "wall_clock",
    "binder_notebook", "office_notepads", "vintage_video_camera", "vintage_flashlight",
    "rusted_wheel_rim_01",
    # infraestrutura / iluminação
    "street_lamp_01", "street_lamp_02", "modular_electricity_poles", "modular_chainlink_fence",
    "modular_electric_cables", "modular_pipes", "modular_industrial_pipes_01",
    "modular_airduct_rectangular_01", "hanging_industrial_lamp", "mounted_fluorescent_lights",
    "pull_chain_light_socket", "industrial_wall_sconce", "fire_hydrant", "utility_box_01",
    "power_box_01", "exterior_aircon_unit", "water_manhole_cover", "concrete_road_barrier",
    "fire_alarm", "security_camera_01", "rollershutter_door", "covered_car", "Chandelier_01",
    "modular_fire_escape",
    # natureza
    "tree_small_02", "pine_tree_01", "fir_tree_01", "shrub_01", "shrub_02", "shrub_03",
    "shrub_04", "grass_medium_01", "grass_medium_02", "weed_plant_02", "nettle_plant",
    "dead_tree_trunk", "tree_stump_01", "moss_01", "fern_02", "rock_moss_set_01",
    "root_cluster_01", "dandelion_01",
]


def get_json(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode("utf-8"))


def download(url, dest):
    if os.path.exists(dest) and os.path.getsize(dest) > 0:
        return
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=300) as r, open(dest + ".part", "wb") as f:
        while True:
            b = r.read(1 << 16)
            if not b:
                break
            f.write(b)
    os.replace(dest + ".part", dest)


def fetch_texture(root, tid):
    files = get_json(f"{API}/files/{tid}")
    out = os.path.join(root, "assets", "textures", "polyhaven", tid)
    for key, mapname in (("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("arm", "arm")):
        node = files.get(key, {}).get("2k", {}).get("jpg")
        if node is None and key == "Diffuse":
            node = files.get("diffuse", {}).get("2k", {}).get("jpg")
        if node:
            download(node["url"], os.path.join(out, f"{tid}_{mapname}_2k.jpg"))
    return tid


def fetch_model(root, mid):
    files = get_json(f"{API}/files/{mid}")
    g = files["gltf"]["1k"]["gltf"]
    out = os.path.join(root, "assets", "models", "polyhaven", mid)
    download(g["url"], os.path.join(out, os.path.basename(g["url"])))
    for rel, node in g.get("include", {}).items():
        download(node["url"], os.path.join(out, rel.replace("/", os.sep)))
    return mid


def main():
    root = os.path.abspath(sys.argv[1])
    credits = {}
    jobs = []
    with cf.ThreadPoolExecutor(max_workers=6) as ex:
        for t in TEXTURES:
            jobs.append(("texture", t, ex.submit(fetch_texture, root, t)))
        for m in MODELS:
            jobs.append(("model", m, ex.submit(fetch_model, root, m)))
        for kind, aid, fut in jobs:
            try:
                fut.result()
                info = get_json(f"{API}/info/{aid}")
                credits[aid] = {
                    "type": kind,
                    "name": info.get("name", aid),
                    "authors": list(info.get("authors", {}).keys()),
                    "license": "CC0 1.0",
                    "source": f"https://polyhaven.com/a/{aid}",
                    "use": TEXTURES.get(aid, ""),
                }
                print("ok", kind, aid, flush=True)
            except Exception as e:  # registra e segue
                print("FAIL", kind, aid, repr(e), flush=True)
    docs = os.path.join(os.path.dirname(root), "docs")
    os.makedirs(docs, exist_ok=True)
    with open(os.path.join(docs, "CREDITS_polyhaven.json"), "w", encoding="utf-8") as f:
        json.dump(credits, f, indent=2, ensure_ascii=False)


if __name__ == "__main__":
    main()
