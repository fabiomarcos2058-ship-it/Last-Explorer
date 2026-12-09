# Créditos e licenças de assets

Todo asset de terceiros usado no jogo está listado aqui, com autor, licença e origem. A lista de assets da Poly Haven é gerada a partir de `docs/CREDITS_polyhaven.json` (registrado no momento do download por `tools/scripts/fetch_polyhaven.py`).

## Resumo

| Origem | Itens | Licença |
|---|---|---|
| Poly Haven: texturas PBR | 32 | CC0 1.0 (domínio público) |
| Poly Haven: modelos 3D | 89 | CC0 1.0 (domínio público) |
| Mapas alfa da Poly Haven mesclados (`tools/scripts/fix_alpha_models.py`) | 13 materiais | CC0 1.0, derivados dos originais |
| Árvore otimizada no Blender (`assets/models/custom/tree_small_02_opt.glb`) | 1 | CC0 1.0, derivada de *tree_small_02* da Poly Haven |
| Texturas geradas por código (`assets/textures/generated`: decalques, pichações, poeira, cookie da lanterna, folhas) | 12 | Feitas para este projeto (`tools/scripts/gen_textures.py`) |
| Sons (ambiente, passos, terror, efeitos) | 48 | Sintetizados para este projeto (`tools/scripts/gen_audio.py`) |
| Fonte da interface | 1 | Fonte padrão embutida no Godot (distribuída com o motor) |

Não há assets de Sketchfab, CGTrader nem OpenGameArt nesta versão: tudo o que era necessário existia em CC0 na Poly Haven, o que elimina exigências de atribuição e restrições comerciais. Ao adicionar assets dessas fontes, registre-os aqui com a licença exata (CC-BY exige crédito; licenças *editorial* ou *NoAI* não servem).

Godot Engine: licença MIT, © Juan Linietsky, Ariel Manzur e colaboradores. Blender, FFmpeg, Inno Setup (instalador) e rcedit (ícone do executável) foram usados apenas como ferramentas e não são distribuídos com o jogo.

## Texturas (Poly Haven)

| Asset | Autor(es) | Licença | Uso no jogo |
|---|---|---|---|
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | Rob Tuytel | CC0 1.0 | Asfalto |
| [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel | CC0 1.0 | Casca de árvore |
| [Concrete Block Wall](https://polyhaven.com/a/concrete_block_wall) | Charlotte Baglioni | CC0 1.0 | Bloco de concreto (beco / porão) |
| [Concrete Floor Worn 001](https://polyhaven.com/a/concrete_floor_worn_001) | Dimitrios Savva, Rico Cilliers | CC0 1.0 | Piso de concreto gasto |
| [Damaged Concrete Floor](https://polyhaven.com/a/damaged_concrete_floor) | Rob Tuytel | CC0 1.0 | Concreto danificado |
| [Damaged Plaster](https://polyhaven.com/a/damaged_plaster) | Amal Kumar | CC0 1.0 | Reboco danificado / buracos |
| [Dark Wooden Planks](https://polyhaven.com/a/dark_wooden_planks) | Amal Kumar | CC0 1.0 | Madeira escura (portas, corrimãos) |
| [Decrepit Wallpaper](https://polyhaven.com/a/decrepit_wallpaper) | Rob Tuytel | CC0 1.0 | Papel de parede deteriorado |
| [Dirty Carpet](https://polyhaven.com/a/dirty_carpet) | Rohit Seervi | CC0 1.0 | Carpete sujo |
| [Dirty Concrete](https://polyhaven.com/a/dirty_concrete) | Rob Tuytel | CC0 1.0 | Calçada de concreto suja |
| [Forest Floor](https://polyhaven.com/a/forest_floor) | eye-candy.xyz | CC0 1.0 | Chão de floresta |
| [Gravel Floor](https://polyhaven.com/a/gravel_floor) | Jenelle van Heerden, Matterfield | CC0 1.0 | Cascalho |
| [Marble Tiles](https://polyhaven.com/a/marble_tiles) | Charlotte Baglioni | CC0 1.0 | Mármore (hall do banco) |
| [Metal Plate](https://polyhaven.com/a/metal_plate) | Rob Tuytel | CC0 1.0 | Chapa metálica |
| [Old Linoleum Flooring 01](https://polyhaven.com/a/old_linoleum_flooring_01) | Charlotte Baglioni | CC0 1.0 | Linóleo velho |
| [Old Wood Floor](https://polyhaven.com/a/old_wood_floor) | Guillaume Monsergent | CC0 1.0 | Assoalho antigo |
| [Painted Brick](https://polyhaven.com/a/painted_brick) | Amal Kumar | CC0 1.0 | Tijolo pintado (porões) |
| [Painted Metal Shutter](https://polyhaven.com/a/painted_metal_shutter) | Dario Barresi, Rico Cilliers, Charlotte Baglioni | CC0 1.0 | Porta de enrolar pintada |
| [Peeling Painted Wall](https://polyhaven.com/a/peeling_painted_wall) | Dimitrios Savva | CC0 1.0 | Reboco com tinta descascando (corredores do banco) |
| [Red Brick 03](https://polyhaven.com/a/red_brick_03) | Rob Tuytel | CC0 1.0 | Tijolo vermelho (pilares do banco) |
| [Rusty Metal 02](https://polyhaven.com/a/rusty_metal_02) | Rob Tuytel | CC0 1.0 | Metal enferrujado |
| [Rusty Painted Metal](https://polyhaven.com/a/rusty_painted_metal) | Amal Kumar | CC0 1.0 | Metal pintado enferrujado (cofres, portas) |
| [Sparse Grass](https://polyhaven.com/a/sparse_grass) | Amal Kumar | CC0 1.0 | Grama rala (terrenos baldios) |
| [Weathered Planks](https://polyhaven.com/a/weathered_planks) | Dario Barresi, Dimitrios Savva | CC0 1.0 | Tábuas/compensado tapando aberturas |
| [White Sandstone Blocks 02](https://polyhaven.com/a/white_sandstone_blocks_02) | Rob Tuytel | CC0 1.0 | Pedra clara (frisos / cornijas) |
| [Wood Floor Worn](https://polyhaven.com/a/wood_floor_worn) | Dimitrios Savva | CC0 1.0 | Assoalho gasto |
| [Wood Peeling Paint Weathered](https://polyhaven.com/a/wood_peeling_paint_weathered) | Rob Tuytel, Dimitrios Savva | CC0 1.0 | Madeira com tinta descascando |
| [Worn Brick Wall](https://polyhaven.com/a/worn_brick_wall) | Amal Kumar | CC0 1.0 | Tijolo velho |
| [Worn Cracked Plaster](https://polyhaven.com/a/worn_cracked_plaster) | Amal Kumar | CC0 1.0 | Reboco rachado |
| [Worn Plaster Wall](https://polyhaven.com/a/worn_plaster_wall) | Dimitrios Savva | CC0 1.0 | Reboco gasto creme |
| [Worn Tile Floor](https://polyhaven.com/a/worn_tile_floor) | Dimitrios Savva | CC0 1.0 | Piso de ladrilho gasto |
| [Yellow Bricks](https://polyhaven.com/a/yellow_bricks) | Rob Tuytel | CC0 1.0 | Tijolo bege (fachada do edifício arcade) |

## Modelos 3D (Poly Haven)

| Asset | Autor(es) | Licença | Uso no jogo |
|---|---|---|---|
| [Arm Chair 01](https://polyhaven.com/a/ArmChair_01) | Kirill Sannikov | CC0 1.0 |  |
| [Barrel_01](https://polyhaven.com/a/Barrel_01) | Jorge Camacho | CC0 1.0 |  |
| [Binder Notebook](https://polyhaven.com/a/binder_notebook) | DaDrood | CC0 1.0 |  |
| [Book Encyclopedia Set 01](https://polyhaven.com/a/book_encyclopedia_set_01) | John Malcolm | CC0 1.0 |  |
| [Can Rusted](https://polyhaven.com/a/can_rusted) | Rahul Chaudhary | CC0 1.0 |  |
| [Cardboard Box 01](https://polyhaven.com/a/cardboard_box_01) | Rahul Chaudhary | CC0 1.0 |  |
| [Cash Register 01](https://polyhaven.com/a/CashRegister_01) | Joe Seabuhr | CC0 1.0 |  |
| [Cement Bag](https://polyhaven.com/a/cement_bag) | PierreB3D | CC0 1.0 |  |
| [Chandelier 01](https://polyhaven.com/a/Chandelier_01) | Kirill Sannikov | CC0 1.0 |  |
| [Classic Nightstand 01](https://polyhaven.com/a/ClassicNightstand_01) | Kirill Sannikov | CC0 1.0 |  |
| [Clipboard](https://polyhaven.com/a/clipboard) | ProgrammerOnCoffee | CC0 1.0 |  |
| [Concrete Road Barrier](https://polyhaven.com/a/concrete_road_barrier) | Amal Kumar | CC0 1.0 |  |
| [Covered Car](https://polyhaven.com/a/covered_car) | MP | CC0 1.0 |  |
| [Dandelion 01](https://polyhaven.com/a/dandelion_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Dead Tree Trunk](https://polyhaven.com/a/dead_tree_trunk) | Rob Tuytel | CC0 1.0 |  |
| [Drawer Cabinet](https://polyhaven.com/a/drawer_cabinet) | Ulan Cabanilla | CC0 1.0 |  |
| [Exterior Aircon Unit](https://polyhaven.com/a/exterior_aircon_unit) | Monsta3D | CC0 1.0 |  |
| [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Fir Tree 01](https://polyhaven.com/a/fir_tree_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Fire Alarm](https://polyhaven.com/a/fire_alarm) | Slinc | CC0 1.0 |  |
| [Fire Hydrant](https://polyhaven.com/a/fire_hydrant) | Gonçalo Felício | CC0 1.0 |  |
| [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Grass Medium 02](https://polyhaven.com/a/grass_medium_02) | Rico Cilliers | CC0 1.0 |  |
| [Hanging Industrial Lamp](https://polyhaven.com/a/hanging_industrial_lamp) | Kuutti Siitonen | CC0 1.0 |  |
| [Industrial Wall Sconce](https://polyhaven.com/a/industrial_wall_sconce) | Ulan Cabanilla | CC0 1.0 |  |
| [Medical Box](https://polyhaven.com/a/medical_box) | Ulan Cabanilla | CC0 1.0 |  |
| [Metal Office Desk](https://polyhaven.com/a/metal_office_desk) | Ulan Cabanilla | CC0 1.0 |  |
| [Metal Stool 01](https://polyhaven.com/a/metal_stool_01) | Ulan Cabanilla | CC0 1.0 |  |
| [Metal Trash Can](https://polyhaven.com/a/metal_trash_can) | GurJas Studios | CC0 1.0 |  |
| [Modular Airduct Rectangular 01](https://polyhaven.com/a/modular_airduct_rectangular_01) | James Ray Cock | CC0 1.0 |  |
| [Modular Chainlink Fence](https://polyhaven.com/a/modular_chainlink_fence) | James Ray Cock, Amal Kumar | CC0 1.0 |  |
| [Modular Electric Cables](https://polyhaven.com/a/modular_electric_cables) | Kuutti Siitonen | CC0 1.0 |  |
| [Modular Electricity Poles](https://polyhaven.com/a/modular_electricity_poles) | James Ray Cock | CC0 1.0 |  |
| [Modular Fire Escape](https://polyhaven.com/a/modular_fire_escape) | Juniix | CC0 1.0 |  |
| [Modular Industrial Pipes 01](https://polyhaven.com/a/modular_industrial_pipes_01) | Jorge Camacho | CC0 1.0 |  |
| [Modular Pipes](https://polyhaven.com/a/modular_pipes) | Kuutti Siitonen | CC0 1.0 |  |
| [Moss 01](https://polyhaven.com/a/moss_01) | Rob Tuytel | CC0 1.0 |  |
| [Mounted Fluorescent Lights](https://polyhaven.com/a/mounted_fluorescent_lights) | Ulan Cabanilla | CC0 1.0 |  |
| [Nettle Plant](https://polyhaven.com/a/nettle_plant) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Office Notepads](https://polyhaven.com/a/office_notepads) | Ulan Cabanilla | CC0 1.0 |  |
| [Old Bed Frame](https://polyhaven.com/a/old_bed_frame) | Luca B | CC0 1.0 |  |
| [Old Gas Mask](https://polyhaven.com/a/old_gas_mask) | Michał Wiśniewski | CC0 1.0 |  |
| [Old Tyre](https://polyhaven.com/a/old_tyre) | MP | CC0 1.0 |  |
| [Painted Wooden Cabinet](https://polyhaven.com/a/painted_wooden_cabinet) | Kirill Sannikov | CC0 1.0 |  |
| [Pine Tree 01](https://polyhaven.com/a/pine_tree_01) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Plastic Bottle Gallon](https://polyhaven.com/a/plastic_bottle_gallon) | Rahul Chaudhary | CC0 1.0 |  |
| [Plastic Broom](https://polyhaven.com/a/plastic_broom) | L | CC0 1.0 |  |
| [Plastic Crate 01](https://polyhaven.com/a/plastic_crate_01) | PierreB3D | CC0 1.0 |  |
| [Plastic Monobloc Chair 01](https://polyhaven.com/a/plastic_monobloc_chair_01) | Kuutti Siitonen | CC0 1.0 |  |
| [Power Box 01](https://polyhaven.com/a/power_box_01) | Rico Cilliers, Yann Kervran | CC0 1.0 |  |
| [Pull Chain Light Socket](https://polyhaven.com/a/pull_chain_light_socket) | Josh Dean | CC0 1.0 |  |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | CC0 1.0 |  |
| [Rollershutter Door](https://polyhaven.com/a/rollershutter_door) | MP | CC0 1.0 |  |
| [Root Cluster 01](https://polyhaven.com/a/root_cluster_01) | Jenelle van Heerden, Rico Cilliers | CC0 1.0 |  |
| [Rusted Wheel Rim 01](https://polyhaven.com/a/rusted_wheel_rim_01) | John Hutcheson | CC0 1.0 |  |
| [School Chair 01](https://polyhaven.com/a/SchoolChair_01) | Ethan Place | CC0 1.0 |  |
| [School Desk 01](https://polyhaven.com/a/SchoolDesk_01) | Ethan Place | CC0 1.0 |  |
| [Security Camera 01](https://polyhaven.com/a/security_camera_01) | Alexander Otterbeck, Yann Kervran | CC0 1.0 |  |
| [Shrub 01](https://polyhaven.com/a/shrub_01) | Rico Cilliers | CC0 1.0 |  |
| [Shrub 02](https://polyhaven.com/a/shrub_02) | Rico Cilliers | CC0 1.0 |  |
| [Shrub 03](https://polyhaven.com/a/shrub_03) | Rico Cilliers | CC0 1.0 |  |
| [Shrub 04](https://polyhaven.com/a/shrub_04) | Rico Cilliers | CC0 1.0 |  |
| [Sofa 01](https://polyhaven.com/a/Sofa_01) | Kirill Sannikov | CC0 1.0 |  |
| [Spray Paint Bottles](https://polyhaven.com/a/spray_paint_bottles) | James Ray Cock | CC0 1.0 |  |
| [Steel Frame Shelves 01](https://polyhaven.com/a/steel_frame_shelves_01) | James Ray Cock | CC0 1.0 |  |
| [Street Lamp 01](https://polyhaven.com/a/street_lamp_01) | Josh Dean | CC0 1.0 |  |
| [Street Lamp 02](https://polyhaven.com/a/street_lamp_02) | Josh Dean | CC0 1.0 |  |
| [Street Rat](https://polyhaven.com/a/street_rat) | Sean Buckley | CC0 1.0 |  |
| [Television 01](https://polyhaven.com/a/Television_01) | Gabriel Radić | CC0 1.0 |  |
| [Trashbag](https://polyhaven.com/a/trashbag) | Benny Weimer | CC0 1.0 |  |
| [Tree Small 02](https://polyhaven.com/a/tree_small_02) | Rico Cilliers | CC0 1.0 |  |
| [Tree Stump 01](https://polyhaven.com/a/tree_stump_01) | Rob Tuytel | CC0 1.0 |  |
| [Utility Box 01](https://polyhaven.com/a/utility_box_01) | James Ray Cock | CC0 1.0 |  |
| [Vintage Cabinet 01](https://polyhaven.com/a/vintage_cabinet_01) | Rico Cilliers | CC0 1.0 |  |
| [Vintage Flashlight](https://polyhaven.com/a/vintage_flashlight) | Omar M. El-Safy | CC0 1.0 |  |
| [Vintage Radio Transceiver](https://polyhaven.com/a/vintage_radio_transceiver) | Mateusz Sadek | CC0 1.0 |  |
| [Vintage Suitcase](https://polyhaven.com/a/vintage_suitcase) | Maximilian Schuster | CC0 1.0 |  |
| [Vintage Video Camera](https://polyhaven.com/a/vintage_video_camera) | James Ray Cock, Jenelle van Heerden | CC0 1.0 |  |
| [Wall Clock](https://polyhaven.com/a/wall_clock) | PierreB3D | CC0 1.0 |  |
| [Water Manhole Cover](https://polyhaven.com/a/water_manhole_cover) | Raunox | CC0 1.0 |  |
| [Weed Plant 02](https://polyhaven.com/a/weed_plant_02) | Rob Tuytel, Rico Cilliers | CC0 1.0 |  |
| [Wheelchair 01](https://polyhaven.com/a/wheelchair_01) | Garreth Dean | CC0 1.0 |  |
| [Wooden Bookshelf Worn](https://polyhaven.com/a/wooden_bookshelf_worn) | Ulan Cabanilla | CC0 1.0 |  |
| [Wooden Bucket 01](https://polyhaven.com/a/wooden_bucket_01) | James Ray Cock | CC0 1.0 |  |
| [Wooden Chair 01](https://polyhaven.com/a/WoodenChair_01) | Jake Mobley | CC0 1.0 |  |
| [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) | James Ray Cock | CC0 1.0 |  |
| [Wooden Ladder](https://polyhaven.com/a/wooden_ladder) | Miroslav Turura | CC0 1.0 |  |
| [Wooden Table 01](https://polyhaven.com/a/WoodenTable_01) | Ethan Place | CC0 1.0 |  |
| [Worn Metal Rack](https://polyhaven.com/a/worn_metal_rack) | Luca B | CC0 1.0 |  |
