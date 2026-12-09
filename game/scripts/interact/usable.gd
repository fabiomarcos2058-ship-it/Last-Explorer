class_name Usable
extends StaticBody3D
## Objeto interagível genérico: um texto de ação ([E] ...) e uma função chamada ao interagir.
## O texto pode ser fixo ou vir de uma função (para mudar conforme o estado).

var prompt: String = ""
var prompt_fn: Callable
var action: Callable
var size := Vector3(0.4, 0.4, 0.4)
var offset := Vector3.ZERO


func setup(pr: String, cb: Callable, sz: Vector3 = Vector3(0.4, 0.4, 0.4), off: Vector3 = Vector3.ZERO) -> Usable:
	prompt = pr
	action = cb
	size = sz
	offset = off
	return self


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = offset
	add_child(cs)


func get_prompt() -> String:
	if prompt_fn.is_valid():
		return prompt_fn.call()
	return prompt


func interact(p: Node) -> void:
	if action.is_valid():
		action.call(p)
