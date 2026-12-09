class_name ShadowFigure
extends Node3D
## Silhueta humana escura e imóvel. Construída com formas suaves (cápsulas/esfera) e material quase preto
## que absorve a luz da lanterna. Some em uma fração de segundo.

var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = Mats.get_mat("shadow_figure").duplicate()
	var parts := [
		# [mesh, pos, rot_z, scale]
		[_capsule(0.17, 0.9), Vector3(0, 1.12, 0), 0.0, Vector3(1.25, 1.0, 0.75)],   # tronco
		[_sphere(0.115), Vector3(0, 1.67, 0.01), 0.0, Vector3(0.92, 1.12, 1.0)],     # cabeça
		[_capsule(0.06, 0.25), Vector3(0, 1.52, 0), 0.0, Vector3.ONE],               # pescoço
		[_capsule(0.075, 0.95), Vector3(-0.1, 0.45, 0), 0.0, Vector3.ONE],           # pernas
		[_capsule(0.075, 0.95), Vector3(0.1, 0.45, 0), 0.0, Vector3.ONE],
		[_capsule(0.05, 0.72), Vector3(-0.27, 1.08, 0), 0.06, Vector3.ONE],          # braços
		[_capsule(0.05, 0.72), Vector3(0.27, 1.08, 0), -0.06, Vector3.ONE],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.position = p[1]
		mi.rotation.z = p[2]
		mi.scale = p[3]
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 8
	return s


func vanish() -> void:
	var t := create_tween()
	t.tween_property(_mat, "albedo_color:a", 0.0, 0.12)
	t.tween_callback(queue_free)
