class_name LightToggle
extends StaticBody3D
## Interruptor/corrente de lâmpada que liga uma luz (gerador improvisado, etc.).

var light: Light3D
var toggle_id: String = ""
var on := false
var flicker := 0.0
var _base_energy := 1.0
var _glow: MeshInstance3D


func setup(id: String, l: Light3D, glow: MeshInstance3D = null, start_on: bool = false) -> LightToggle:
	toggle_id = id
	light = l
	_glow = glow
	on = start_on
	return self


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.25, 0.4, 0.25)
	cs.shape = bs
	add_child(cs)
	_base_energy = light.light_energy if light else 1.0
	on = bool(GameState.flags.get("light_" + toggle_id, on))
	_apply()


func _process(_d: float) -> void:
	if on and light and flicker > 0.0:
		light.light_energy = _base_energy * (1.0 if randf() > flicker * 0.08 else randf_range(0.0, 0.4))


func get_prompt() -> String:
	return "[E] Puxar corrente"


func interact(_p: Node) -> void:
	on = not on
	GameState.flags["light_" + toggle_id] = on
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/sfx/flashlight_click.wav")
	add_child(s)
	s.play()
	_apply()


func _apply() -> void:
	if light:
		light.visible = on
	if _glow:
		_glow.material_override = Mats.get_mat("lamp_glow_white" if on else "lamp_off")
