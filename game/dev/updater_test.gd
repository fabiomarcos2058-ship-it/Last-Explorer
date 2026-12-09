extends Node
## Teste do atualizador sem rede: comparação de versões e comportamento sem endereço configurado.

func _ready() -> void:
	var ok := true
	for c in [["0.2.0", "0.1.0", true], ["0.1.0", "0.2.0", false], ["0.2.0", "0.2.0", false], ["1.0", "0.9.9", true], ["v0.10.0", "0.9.0", true], ["0.2.0.1", "0.2.0", true]]:
		var r := Updater.is_newer(c[0], c[1])
		print("is_newer(%s, %s) = %s" % [c[0], c[1], r])
		ok = ok and r == c[2]
	var up := Updater.new()
	add_child(up)
	var got := [""]
	up.check_failed.connect(func(why): got[0] = why)
	up.check()
	print("manifest_url='", Updater.manifest_url(), "'  sem endereco -> ", got[0])
	ok = ok and got[0] != ""
	print("versao atual=", up.current_version)
	print("RESULTADO: ", "OK" if ok else "FALHOU")
	get_tree().quit()