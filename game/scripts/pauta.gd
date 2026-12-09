class_name Pauta
extends RefCounted
## "Pauta" de fotos: a lista de imagens que o explorador precisa trazer para o blog.
## Cada nova exploração sorteia 6 itens (1 do banco, 1 do Arcade, 1 da rua/casas, 1 do bosque,
## 1 livre e 1 anomalia). Completar tudo libera o item final, no fundo do túnel.
## Um item conta quando a descoberta "foto_<id>" existe (ver Player._check_photo_targets).

const ANOMALY := "anomalia"
const FINAL := "tunel_fim"

const CATALOG := {
	"banco_fachada": {area = "banco", title = "Fachada do banco", hint = "Os três arcos de tijolo do Banco Van Blarcom, vistos da rua."},
	"banco_escada": {area = "banco", title = "Poço da escada do banco", hint = "A escada de madeira escura no fundo do banco, vista do 2º pavimento."},
	"banco_cofre": {area = "banco", title = "Cofre do banco", hint = "A porta do cofre, no térreo do banco."},
	"banco_balcao": {area = "banco", title = "Balcão dos caixas", hint = "O balcão com grades, logo na entrada do banco."},
	"banco_teto": {area = "banco", title = "Teto desabado", hint = "Em algum lugar do 3º pavimento do banco, a chuva entra pelo telhado."},
	"banco_corredor_3": {area = "banco", title = "Corredor do 3º pavimento", hint = "O corredor comprido do último andar do banco."},
	"banco_porao": {area = "banco", title = "Porão do banco", hint = "A caldeira e as colunas de tijolo do porão do banco."},
	"arcade_atrio": {area = "arcade", title = "Átrio do Arcade", hint = "O átrio de quatro andares, do térreo do Edifício Arcade."},
	"arcade_galeria4": {area = "arcade", title = "Galeria do 4º pavimento", hint = "O átrio visto lá de cima, da galeria do último andar."},
	"arcade_cofre": {area = "arcade", title = "Cofre 2 do Arcade", hint = "A parede de caixas de depósito arrombadas, no subsolo do Arcade."},
	"arcade_porao": {area = "arcade", title = "Porão do Arcade", hint = "Os pilares e eletrodutos do porão do Arcade."},
	"arcade_escada_externa": {area = "arcade", title = "Escada do porão do Arcade", hint = "A escada de tijolo que desce até a porta de metal, na lateral do Arcade."},
	"casa2_camera": {area = "rua", title = "A câmera na cadeira", hint = "Uma filmadora apontada para a porta, no andar de cima de uma das casas da Rua 79."},
	"casas_rua79": {area = "rua", title = "Casas da Rua 79", hint = "As duas casas de madeira lado a lado, vistas da calçada."},
	"estac_carro": {area = "rua", title = "O carro do canto", hint = "O carro coberto por lona no estacionamento Ameritrust."},
	"placa_ameritrust": {area = "rua", title = "A placa dos estudantes", hint = "A placa velha do estacionamento Ameritrust."},
	"galpao": {area = "rua", title = "Galpão Cuyahoga Steel", hint = "O interior do galpão de aço, a leste da avenida."},
	"patio_conteineres": {area = "rua", title = "Pátio de contêineres", hint = "Os contêineres atrás do alambrado, no fim da rua leste."},
	"posto": {area = "rua", title = "Posto abandonado", hint = "As bombas do posto, a oeste da avenida."},
	"inicio_trilha": {area = "bosque", title = "Início da trilha", hint = "Onde a trilha de cascalho entra no bosque."},
	"ferrovia_parachoque": {area = "bosque", title = "Fim da linha", hint = "O para-choque de madeira no fim do ramal ferroviário."},
	"tunel": {area = "bosque", title = "Portal do túnel", hint = "O portal do túnel de 1909, seguindo os trilhos pelo bosque."},
	"motorhome": {area = "bosque", title = "O motorhome", hint = "Um motorhome largado no meio do mato, longe da trilha."},
}

const ANOMALY_INFO := {title = "Algo que não deveria estar lá", hint = "Fotografe uma anomalia. Às vezes a câmera vê o que você não vê: fotografe lugares escuros e confira cada foto."}
const FINAL_INFO := {title = "O fundo do túnel", hint = "O editor quer uma última foto: o desabamento no fundo do túnel do ramal. Vá até o fim e fotografe o entulho."}


static func generate(rng: RandomNumberGenerator) -> Array:
	var by_area := {}
	for id in CATALOG:
		var a: String = CATALOG[id].area
		if not by_area.has(a):
			by_area[a] = []
		by_area[a].append(id)
	var out: Array = []
	for a in ["banco", "arcade", "rua", "bosque"]:
		var l: Array = by_area[a]
		out.append(l[rng.randi() % l.size()])
	var rest: Array = []
	for id in CATALOG:
		if not out.has(id):
			rest.append(id)
	out.append(rest[rng.randi() % rest.size()])
	out.append(ANOMALY)
	return out


static func info(id: String) -> Dictionary:
	if id == ANOMALY:
		return ANOMALY_INFO
	if id == FINAL:
		return FINAL_INFO
	return CATALOG.get(id, {title = id, hint = ""})


static func is_done(id: String, discoveries: Dictionary) -> bool:
	if id == ANOMALY:
		return discoveries.has("foto_silhueta") or discoveries.has("foto_aparicao")
	return discoveries.has("foto_" + id)
