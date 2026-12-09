class_name FlickerLight
extends Node
## Faz uma luz falhar de forma irregular (lâmpadas velhas, postes com defeito).

var light: Light3D
var base_energy := 1.0
var _t := 0.0
var _state_t := 0.0
var _on := true


func _ready() -> void:
	if light:
		base_energy = light.light_energy


func _process(delta: float) -> void:
	if light == null or not is_instance_valid(light):
		return
	_state_t -= delta
	if _state_t <= 0.0:
		_on = randf() > 0.25
		_state_t = randf_range(0.03, 0.25) if randf() < 0.6 else randf_range(1.0, 4.0)
	_t += delta
	light.light_energy = base_energy * (1.0 if _on else randf_range(0.0, 0.15))
