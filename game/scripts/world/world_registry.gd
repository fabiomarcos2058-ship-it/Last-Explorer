class_name WorldRegistry
extends RefCounted
## Mapa do mundo. Para adicionar uma região: crie um script que estende Sector em
## scripts/sectors/, registre aqui com centro/extensão (meia-medida) e distância de carregamento.
## Coordenadas: X = leste, Z = sul (+Z) / norte (-Z) — a Avenida Superior corre ao longo de X em z = 0.

const SECTORS := [
	{id = "rua_oeste", name = "Avenida Superior (oeste)", script = "res://scripts/sectors/street_west.gd",
		center = Vector3(-90, 0, 2.5), extent = Vector3(70, 20, 42.5), load = 70.0},
	{id = "banco", name = "Banco Van Blarcom", script = "res://scripts/sectors/bank_building.gd",
		center = Vector3(-44, 0, 21), extent = Vector3(8, 15, 13), load = 75.0},
	{id = "rua_centro", name = "Avenida Superior (centro)", script = "res://scripts/sectors/street_center.gd",
		center = Vector3(40, 0, 2.5), extent = Vector3(60, 20, 42.5), load = 70.0},
	{id = "arcade", name = "Edifício Arcade", script = "res://scripts/sectors/arcade_building.gd",
		center = Vector3(61, 0, 27), extent = Vector3(23, 20, 16), load = 85.0},
	{id = "casas", name = "Casas da Rua 79", script = "res://scripts/sectors/houses.gd",
		center = Vector3(21, 0, -27), extent = Vector3(20, 12, 10), load = 60.0},
	{id = "rua_leste", name = "Avenida Superior (leste)", script = "res://scripts/sectors/street_east.gd",
		center = Vector3(135, 0, 2.5), extent = Vector3(35, 20, 42.5), load = 70.0},
	{id = "bosque", name = "Bosque do antigo ramal", script = "res://scripts/sectors/woods.gd",
		center = Vector3(165, 0, 60), extent = Vector3(125, 25, 105), load = 50.0},
]

## Áreas onde o chão das ruas não deve ser gerado (prédios com porão / escadas externas).
const FOOTPRINTS := [
	Rect2(-50.0, 10.0, 12.0, 22.0),   # banco
	Rect2(40.0, 12.0, 43.5, 30.0),    # arcade + poço da escada externa
	Rect2(5.0, -32.0, 9.0, 12.0),     # casa 1 (porão)
	Rect2(26.0, -32.0, 9.0, 12.0),    # casa 2 (porão)
]

## Centros (x) das entradas voltadas para a avenida: postes e lixo não podem ficar na frente.
const ENTRANCES_X := [60.0]   # arco central do Arcade

const WORLD_MIN := Vector2(-165, -45)
const WORLD_MAX := Vector2(290, 165)
