extends Node
## Executar: godot --headless --path game res://dev/check.tscn  (compila todos os scripts com autoloads ativos)

func _ready() -> void:
	var files := []
	_collect("res://scripts", files)
	_collect("res://autoload", files)
	var bad := 0
	for f in files:
		var s: Script = load(f)
		if s == null or not s.can_instantiate():
			print("FALHOU: ", f)
			bad += 1
	print("Scripts verificados: %d, com erro: %d" % [files.size(), bad])
	get_tree().quit(1 if bad > 0 else 0)


func _collect(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)