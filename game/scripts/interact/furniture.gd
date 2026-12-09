class_name Furniture
extends Node3D
## Móveis interativos construídos proceduralmente: cômoda com gavetas e armário com portas.
## As gavetas/portas são AnimatableBody3D com o script Drawer/Door.

var kind: String = "dresser"   # dresser | wardrobe | desk
var mat: String = "wood_dark"
var furn_id: String = ""
var contents: Array = []       # [{drawer=i, id, name, desc, model}]


func setup(id: String, k: String, m: String = "wood_dark", items: Array = []) -> Furniture:
	furn_id = id
	kind = k
	mat = m
	contents = items
	return self


func _ready() -> void:
	var kit := BuildKit.new(self, hash(furn_id))
	kit.group = "int_furn"
	kit.grime = false
	match kind:
		"dresser":
			var w := 1.1
			var d := 0.5
			var h := 0.95
			kit.box(Vector3(-w / 2, 0, -d / 2), Vector3(-w / 2 + 0.03, h, d / 2), mat, "wood")
			kit.box(Vector3(w / 2 - 0.03, 0, -d / 2), Vector3(w / 2, h, d / 2), mat, "wood")
			kit.box(Vector3(-w / 2, h - 0.03, -d / 2 - 0.02), Vector3(w / 2, h, d / 2 + 0.01), mat, "wood")
			kit.box(Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, h, -d / 2 + 0.02), mat, "wood")
			kit.box(Vector3(-w / 2 + 0.03, 0, -d / 2), Vector3(w / 2 - 0.03, 0.08, d / 2), mat, "wood")
			# tampo com sobra e friso, rodapé recortado e pés torneados (antes: caixa lisa)
			kit.box(Vector3(-w / 2 - 0.025, h, -d / 2 - 0.01), Vector3(w / 2 + 0.025, h + 0.025, d / 2 + 0.035), mat, "none", false, 0.9)
			kit.box(Vector3(-w / 2 - 0.01, h - 0.045, d / 2), Vector3(w / 2 + 0.01, h - 0.03, d / 2 + 0.02), mat, "none", false, 0.8)
			for sx in [-1.0, 1.0]:
				kit.cylinder(Vector3(sx * (w / 2 - 0.05), -0.0, d / 2 - 0.05), 0.03, 0.05, "wood_dark", 8, true)
			kit.box(Vector3(-w / 2 + 0.08, 0.02, d / 2 - 0.005), Vector3(w / 2 - 0.08, 0.075, d / 2 + 0.012), mat, "none", false, 0.75)
			kit.finalize()
			var n := 4
			var dh := (h - 0.12) / n
			for i in n:
				var dr := Drawer.new()
				dr.drawer_id = "%s_d%d" % [furn_id, i]
				dr.size = Vector3(w - 0.07, dh - 0.02, d - 0.05)
				dr.mat = mat
				dr.position = Vector3(0, 0.09 + i * dh, 0.0)
				add_child(dr)
				for it in contents:
					if int(it.get("drawer", -1)) == i:
						dr.add_item(it)
		"wardrobe":
			var w2 := 1.0
			var d2 := 0.55
			var h2 := 1.95
			kit.box(Vector3(-w2 / 2, 0, -d2 / 2), Vector3(-w2 / 2 + 0.03, h2, d2 / 2), mat, "wood")
			kit.box(Vector3(w2 / 2 - 0.03, 0, -d2 / 2), Vector3(w2 / 2, h2, d2 / 2), mat, "wood")
			kit.box(Vector3(-w2 / 2, h2 - 0.03, -d2 / 2), Vector3(w2 / 2, h2 + 0.04, d2 / 2 + 0.02), mat, "wood")
			kit.box(Vector3(-w2 / 2, 0, -d2 / 2), Vector3(w2 / 2, h2, -d2 / 2 + 0.02), mat, "wood")
			kit.box(Vector3(-w2 / 2 + 0.03, 0, -d2 / 2), Vector3(w2 / 2 - 0.03, 0.06, d2 / 2), mat, "wood")
			kit.box(Vector3(-w2 / 2 + 0.03, 1.55, -d2 / 2), Vector3(w2 / 2 - 0.03, 1.57, d2 / 2 - 0.02), mat, "wood")
			kit.box(Vector3(-w2 / 2 + 0.05, 1.42, -0.01), Vector3(w2 / 2 - 0.05, 1.44, 0.01), "rust", "none", false)
			# cornija em degraus no topo e rodapé saliente
			kit.box(Vector3(-w2 / 2 - 0.03, h2 + 0.04, -d2 / 2 - 0.01), Vector3(w2 / 2 + 0.03, h2 + 0.07, d2 / 2 + 0.05), mat, "none", false, 0.9)
			kit.box(Vector3(-w2 / 2 - 0.05, h2 + 0.07, -d2 / 2 - 0.01), Vector3(w2 / 2 + 0.05, h2 + 0.1, d2 / 2 + 0.07), mat, "none", false, 0.85)
			kit.box(Vector3(-w2 / 2 - 0.015, 0.0, d2 / 2), Vector3(w2 / 2 + 0.015, 0.055, d2 / 2 + 0.03), mat, "none", false, 0.75)
			kit.finalize()
			for s in [-1.0, 1.0]:
				var door := Door.new()
				var dw := w2 / 2 - 0.035
				door.setup("%s_door%d" % [furn_id, int(s)], dw, h2 - 0.1, {style = "cabinet", leaf_mat = mat, thickness = 0.025, open_angle = 105.0, swing = s, label_name = "armário"})
				door.position = Vector3(s * (w2 / 2 - 0.03), 0.06, d2 / 2)
				door.rotation.y = 0.0 if s < 0 else PI
				if s > 0:
					door.position.z = d2 / 2
				add_child(door)
			for it in contents:
				var pk := Pickup.new()
				pk.setup(it.id, it.name, it.desc, it.get("model", ""), it.get("note", ""))
				pk.position = Vector3(0, 1.6, 0)
				add_child(pk)
		"desk":
			var w3 := 1.3
			var d3 := 0.65
			var h3 := 0.76
			kit.box(Vector3(-w3 / 2, h3 - 0.04, -d3 / 2), Vector3(w3 / 2, h3, d3 / 2), mat, "wood")
			kit.box(Vector3(-w3 / 2, 0, -d3 / 2), Vector3(-w3 / 2 + 0.45, h3 - 0.04, d3 / 2 - 0.02), mat, "wood")
			kit.box(Vector3(w3 / 2 - 0.04, 0, -d3 / 2), Vector3(w3 / 2, h3 - 0.04, d3 / 2 - 0.02), mat, "wood")
			kit.box(Vector3(-w3 / 2, 0.2, -d3 / 2), Vector3(w3 / 2, h3 - 0.04, -d3 / 2 + 0.02), mat, "wood")
			kit.finalize()
			for i in 3:
				var dr2 := Drawer.new()
				dr2.drawer_id = "%s_d%d" % [furn_id, i]
				dr2.size = Vector3(0.4, 0.2, d3 - 0.06)
				dr2.mat = mat
				dr2.position = Vector3(-w3 / 2 + 0.225, 0.05 + i * 0.22, 0.0)
				add_child(dr2)
				for it in contents:
					if int(it.get("drawer", -1)) == i:
						dr2.add_item(it)
