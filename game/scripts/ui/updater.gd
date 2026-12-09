class_name Updater
extends Node
## Verifica se existe versão nova do jogo e, se o jogador quiser, baixa e roda o instalador.
##
## Endereço do manifesto (JSON) — o primeiro que existir:
##   1. arquivo "update.cfg" ao lado do LastExplorer.exe:  [update] manifest_url="https://..."
##   2. configuração do projeto "last_explorer/update/manifest_url" (project.godot)
## Sem endereço configurado o atualizador não faz nada (nenhum acesso à rede).
##
## Formato do manifesto (ver installer/versao.json):
##   {"version": "0.2.1", "installer_url": "https://.../LastExplorer_Setup_0.2.1.exe", "sha256": "<64 hex>", "notes": "..."}
## A atualização só é oferecida com "sha256"; o instalador baixado só roda se o hash conferir.

signal update_available(version: String, notes: String)
signal up_to_date
signal check_failed(reason: String)
signal download_progress(ratio: float)
signal download_failed(reason: String)

var current_version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
var latest_version := ""
var installer_url := ""
var installer_sha256 := ""
var _http: HTTPRequest
var _dl: HTTPRequest
var _dl_path := ""


static func manifest_url() -> String:
	var cfg_path := OS.get_executable_path().get_base_dir().path_join("update.cfg")
	if FileAccess.file_exists(cfg_path):
		var cf := ConfigFile.new()
		if cf.load(cfg_path) == OK:
			var u := str(cf.get_value("update", "manifest_url", ""))
			if u != "":
				return u
	return str(ProjectSettings.get_setting("last_explorer/update/manifest_url", ""))


## a > b? (versões "1.2.3")
static func is_newer(a: String, b: String) -> bool:
	var pa := a.strip_edges().trim_prefix("v").split(".")
	var pb := b.strip_edges().trim_prefix("v").split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


func check() -> void:
	var url := manifest_url()
	if url == "" or not url.begins_with("https://"):
		check_failed.emit("sem endereço de atualização configurado")
		return
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	_http.request_completed.connect(_on_manifest)
	var err := _http.request(url, ["User-Agent: LastExplorer-Updater", "Cache-Control: no-cache"])
	if err != OK:
		check_failed.emit("falha ao iniciar a verificação (%d)" % err)


func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		check_failed.emit("sem resposta do servidor (%d / %d)" % [result, code])
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("version"):
		check_failed.emit("manifesto inválido")
		return
	latest_version = str(data.version)
	installer_url = str(data.get("installer_url", ""))
	installer_sha256 = str(data.get("sha256", "")).strip_edges().to_lower()
	# sem hash não oferece a atualização: o instalador baixado é executado, então precisa ser conferido
	if is_newer(latest_version, current_version) and installer_url.begins_with("https://") and installer_sha256.length() == 64:
		update_available.emit(latest_version, str(data.get("notes", "")))
	else:
		up_to_date.emit()


## Baixa o instalador para a pasta de dados do usuário e o executa; o jogo fecha em seguida.
func download_and_install() -> void:
	if installer_url == "":
		download_failed.emit("nenhuma atualização disponível")
		return
	var dir := OS.get_user_data_dir().path_join("updates")
	DirAccess.make_dir_recursive_absolute(dir)
	_dl_path = dir.path_join("LastExplorer_Setup_%s.exe" % latest_version.validate_filename())
	_dl = HTTPRequest.new()
	_dl.download_file = _dl_path
	_dl.use_threads = true
	add_child(_dl)
	_dl.request_completed.connect(_on_downloaded)
	var err := _dl.request(installer_url, ["User-Agent: LastExplorer-Updater"])
	if err != OK:
		download_failed.emit("falha ao iniciar o download (%d)" % err)
		return
	set_process(true)


func _process(_d: float) -> void:
	if is_instance_valid(_dl):
		var total := _dl.get_body_size()
		if total > 0:
			download_progress.emit(float(_dl.get_downloaded_bytes()) / float(total))


func _on_downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	set_process(false)
	_dl.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(_dl_path):
		download_failed.emit("download falhou (%d / %d)" % [result, code])
		return
	if FileAccess.get_sha256(_dl_path).to_lower() != installer_sha256:
		DirAccess.remove_absolute(_dl_path)
		download_failed.emit("o arquivo baixado não confere (SHA-256 diferente); não foi executado")
		return
	download_progress.emit(1.0)
	# o instalador (Inno Setup) fecha o jogo aberto, atualiza os arquivos e reabre o jogo no final
	var pid := OS.create_process(_dl_path, ["/SILENT", "/CLOSEAPPLICATIONS", "/RESTARTAPPLICATIONS"])
	if pid <= 0:
		download_failed.emit("não foi possível abrir o instalador baixado:\n" + _dl_path)
		return
	get_tree().quit()
