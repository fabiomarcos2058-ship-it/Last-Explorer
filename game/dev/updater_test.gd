extends Node
## Teste do atualizador: comparação de versões e leitura do manifesto (sem rede),
## incluindo a exigência do SHA-256. Com `-- net=1` também busca o manifesto real do GitHub.

func _ready() -> void:
	var ok := true
	for c in [["0.2.0", "0.1.0", true], ["0.1.0", "0.2.0", false], ["0.2.0", "0.2.0", false], ["1.0", "0.9.9", true], ["v0.10.0", "0.9.0", true], ["0.2.0.1", "0.2.0", true]]:
		var r := Updater.is_newer(c[0], c[1])
		print("is_newer(%s, %s) = %s" % [c[0], c[1], r])
		ok = ok and r == c[2]
	print("manifest_url='", Updater.manifest_url(), "'")
	var sha := "a".repeat(64)
	var cases := [
		[{version = "9.0.0", installer_url = "https://x/a.exe", sha256 = sha}, "nova"],
		[{version = "9.0.0", installer_url = "https://x/a.exe"}, "em dia"],          # sem hash: não oferece
		[{version = "9.0.0", installer_url = "http://x/a.exe", sha256 = sha}, "em dia"], # sem https
		[{version = "0.0.1", installer_url = "https://x/a.exe", sha256 = sha}, "em dia"],
	]
	for c in cases:
		var up := Updater.new()
		add_child(up)
		up._http = HTTPRequest.new()
		up.add_child(up._http)
		var got := [""]
		up.update_available.connect(func(_v, _n): got[0] = "nova")
		up.up_to_date.connect(func(): got[0] = "em dia")
		up.check_failed.connect(func(w): got[0] = "falha: " + w)
		up._on_manifest(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(c[0]).to_utf8_buffer())
		print("manifesto ", c[0], " -> ", got[0])
		ok = ok and got[0] == c[1]
		up.queue_free()
	print("versao atual=", Updater.new().current_version)
	if "net=1" in OS.get_cmdline_user_args():
		var up2 := Updater.new()
		add_child(up2)
		var res := [""]
		up2.update_available.connect(func(v, _n): res[0] = "nova " + v)
		up2.up_to_date.connect(func(): res[0] = "em dia (manifesto: %s)" % up2.latest_version)
		up2.check_failed.connect(func(w): res[0] = "falha: " + w)
		up2.check()
		for i in 100:
			if res[0] != "":
				break
			await get_tree().create_timer(0.1).timeout
		print("manifesto real -> ", res[0])
	print("RESULTADO: ", "OK" if ok else "FALHOU")
	get_tree().quit()
