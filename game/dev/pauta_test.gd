extends Node
## Teste de lógica da pauta: godot --headless --path game res://dev/pauta_test.tscn

func _ready() -> void:
	var msgs: Array = []
	GameState.notify.connect(func(t): msgs.append(t))
	var ok := true
	for run in 20:
		GameState.new_game(4, 0)
		var pa: Array = GameState.pauta
		if pa.size() != 6 or pa[5] != Pauta.ANOMALY:
			ok = false
			printerr("tamanho/anomalia errado: ", pa)
		var seen := {}
		for id in pa:
			if seen.has(id):
				ok = false
				printerr("repetido: ", pa)
			seen[id] = true
	print("exemplo de pauta: ", GameState.pauta)
	for id in GameState.pauta:
		if GameState.pauta_final_unlocked():
			ok = false
			printerr("final liberado cedo")
		if id == Pauta.ANOMALY:
			GameState.discover("foto_aparicao", "x", "y", "Anomalia")
		else:
			GameState.discover("foto_" + str(id), "x", "y", "Fotografia")
	print("feitas: ", GameState.pauta_done_count(), "  final liberado: ", GameState.pauta_final_unlocked())
	ok = ok and GameState.pauta_final_unlocked() and not GameState.pauta_complete()
	GameState.discover("foto_tunel_fim", "x", "y", "Fotografia")
	ok = ok and GameState.pauta_complete()
	# salvar e carregar mantém a pauta
	var before: Array = GameState.pauta.duplicate()
	GameState.save_game(9)
	GameState.new_game(1, 0)
	GameState.load_game(9)
	ok = ok and GameState.pauta == before and GameState.pauta_complete()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path(9)))
	for m in msgs:
		if str(m).begins_with("Pauta") or str(m).begins_with("Nova"):
			print("  aviso: ", m)
	print("RESULTADO: ", "OK" if ok else "FALHOU")
	get_tree().quit(0 if ok else 1)