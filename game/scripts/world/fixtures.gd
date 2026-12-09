class_name Fixtures
extends RefCounted
## Móveis fixos detalhados montados com o BuildKit (cozinha, armários de parede, geladeira antiga).
## Antes eram caixas lisas; agora têm rodapé recuado, portas com frestas, puxadores, tampo com
## borda de alumínio, frontão, torneira e geladeira com porta do congelador e puxador cromado.
## xf: transform local (origem = canto traseiro esquerdo no piso, frente voltada para +Z local).


static func _b(k: BuildKit, xf: Transform3D, mn: Vector3, mx: Vector3, mat: String, surface: String = "none", collide: bool = false, tint: float = 1.0) -> void:
	var c := (mn + mx) * 0.5
	var s := (mx - mn).abs()
	if s.x < 0.001 or s.y < 0.001 or s.z < 0.001:
		return
	k.box_xf(xf * Transform3D(Basis(), c), s, mat, surface, collide, tint)


## Bancada baixa com portas e gavetas. sink_at: posição (m, a partir da esquerda) da cuba, ou < 0.
static func kitchen_counter(k: BuildKit, xf: Transform3D, length: float, sink_at: float = -1.0, body_mat: String = "wood_painted", top_mat: String = "linoleum") -> void:
	var d := 0.6
	var h := 0.88
	var toe := 0.1
	var aged := k.rng.randf_range(0.82, 1.0)
	# corpo (com colisão) e rodapé recuado escuro
	_b(k, xf, Vector3(0, toe, 0), Vector3(length, h, d - 0.025), body_mat, "wood", true, aged)
	_b(k, xf, Vector3(0, 0, 0), Vector3(length, toe, d - 0.07), "wood_dark", "none", false, 0.5)
	var n: int = maxi(1, int(round(length / 0.5)))
	var w := length / n
	for i in n:
		var x0 := i * w + 0.004
		var x1 := (i + 1) * w - 0.004
		var t := aged * k.rng.randf_range(0.9, 1.05)
		# gaveta + porta, levemente salientes, com fresta entre elas
		_b(k, xf, Vector3(x0, h - 0.17, d - 0.025), Vector3(x1, h - 0.012, d), body_mat, "none", false, t)
		_b(k, xf, Vector3(x0, toe + 0.008, d - 0.025), Vector3(x1, h - 0.18, d), body_mat, "none", false, t)
		# fresta sombreada entre gaveta e porta
		_b(k, xf, Vector3(x0, h - 0.18, d - 0.026), Vector3(x1, h - 0.17, d - 0.024), "black")
		var mid := (x0 + x1) * 0.5
		_b(k, xf, Vector3(mid - 0.06, h - 0.1, d), Vector3(mid + 0.06, h - 0.085, d + 0.022), "metal_plate")
		var hx := x1 - 0.06 if i % 2 == 0 else x0 + 0.05
		_b(k, xf, Vector3(hx, h - 0.36, d), Vector3(hx + 0.012, h - 0.24, d + 0.022), "metal_plate")
	# tampo com sobra na frente, friso de alumínio (anos 50) e frontão
	_b(k, xf, Vector3(-0.015, h, 0), Vector3(length + 0.015, h + 0.032, d + 0.03), top_mat, "wood", true)
	_b(k, xf, Vector3(-0.016, h - 0.004, d + 0.028), Vector3(length + 0.016, h + 0.034, d + 0.036), "metal_plate")
	_b(k, xf, Vector3(0, h + 0.032, 0), Vector3(length, h + 0.13, 0.02), top_mat)
	if sink_at >= 0.0:
		# cuba de inox (aro + fundo afundado aparente) e torneira
		_b(k, xf, Vector3(sink_at - 0.36, h + 0.032, 0.1), Vector3(sink_at + 0.36, h + 0.04, 0.52), "metal_plate")
		_b(k, xf, Vector3(sink_at - 0.31, h + 0.04, 0.14), Vector3(sink_at + 0.31, h + 0.042, 0.48), "metal_plate", "none", false, 0.35)
		var base := xf * Vector3(sink_at, h + 0.032, 0.06)
		k.cylinder(base, 0.018, 0.26, "metal_plate", 8, true)
		_b(k, xf, Vector3(sink_at - 0.012, h + 0.26, 0.05), Vector3(sink_at + 0.012, h + 0.285, 0.26), "metal_plate")
		_b(k, xf, Vector3(sink_at - 0.014, h + 0.22, 0.245), Vector3(sink_at + 0.014, h + 0.285, 0.265), "metal_plate")
		for s in [-1.0, 1.0]:
			_b(k, xf, Vector3(sink_at + s * 0.09 - 0.02, h + 0.032, 0.04), Vector3(sink_at + s * 0.09 + 0.02, h + 0.07, 0.08), "metal_plate")


## Armário de parede com portas, puxadores e acabamento inferior. y0 = altura da base.
static func wall_cabinets(k: BuildKit, xf: Transform3D, length: float, y0: float, h: float = 0.72, d: float = 0.34, mat: String = "wood_painted") -> void:
	var aged := k.rng.randf_range(0.82, 1.0)
	_b(k, xf, Vector3(0, y0, 0), Vector3(length, y0 + h, d - 0.02), mat, "wood", true, aged)
	var n: int = maxi(1, int(round(length / 0.45)))
	var w := length / n
	for i in n:
		var x0 := i * w + 0.004
		var x1 := (i + 1) * w - 0.004
		var t := aged * k.rng.randf_range(0.9, 1.05)
		# porta almofadada: quadro + almofada rebaixada
		_b(k, xf, Vector3(x0, y0 + 0.01, d - 0.02), Vector3(x1, y0 + h - 0.01, d), mat, "none", false, t)
		_b(k, xf, Vector3(x0 + 0.06, y0 + 0.07, d), Vector3(x1 - 0.06, y0 + h - 0.07, d + 0.006), mat, "none", false, t * 0.92)
		var kx := x1 - 0.05 if i % 2 == 0 else x0 + 0.05
		k.cylinder(xf * Vector3(kx, y0 + 0.08, d + 0.006), 0.012, 0.02, "metal_plate", 8, true)
	# moldura no topo e régua inferior
	_b(k, xf, Vector3(-0.015, y0 + h, -0.0), Vector3(length + 0.015, y0 + h + 0.04, d + 0.025), mat, "none", false, aged * 0.95)
	_b(k, xf, Vector3(0, y0 - 0.02, d - 0.04), Vector3(length, y0, d), mat, "none", false, aged * 0.9)


## Geladeira antiga (anos 50/60): corpo esmaltado, porta do congelador, puxadores cromados, pés.
static func old_fridge(k: BuildKit, xf: Transform3D, w: float = 0.72, d: float = 0.68, h: float = 1.62) -> void:
	var t := k.rng.randf_range(0.78, 0.92)
	_b(k, xf, Vector3(0.03, 0.0, 0.03), Vector3(w - 0.03, 0.08, d - 0.08), "black")
	_b(k, xf, Vector3(0, 0.08, 0), Vector3(w, h, d - 0.04), "paint_white", "metal", true, t)
	# tampo levemente arredondado (degraus finos simulam o raio da borda)
	_b(k, xf, Vector3(0.01, h, 0.01), Vector3(w - 0.01, h + 0.02, d - 0.05), "paint_white", "none", false, t)
	_b(k, xf, Vector3(0.03, h + 0.02, 0.03), Vector3(w - 0.03, h + 0.03, d - 0.07), "paint_white", "none", false, t)
	# portas: congelador em cima, principal embaixo, separadas por fresta escura
	var fy := h - 0.42
	_b(k, xf, Vector3(0.01, fy + 0.01, d - 0.04), Vector3(w - 0.01, h - 0.02, d), "paint_white", "none", false, t * 1.03)
	_b(k, xf, Vector3(0.01, 0.1, d - 0.04), Vector3(w - 0.01, fy - 0.01, d), "paint_white", "none", false, t * 1.03)
	_b(k, xf, Vector3(0.01, fy - 0.01, d - 0.041), Vector3(w - 0.01, fy + 0.01, d - 0.039), "black")
	# borracha da porta (contorno escuro) e puxadores verticais cromados
	for yy in [[0.1, fy - 0.01], [fy + 0.01, h - 0.02]]:
		_b(k, xf, Vector3(0.005, yy[0], d - 0.045), Vector3(0.012, yy[1], d - 0.005), "black")
	_b(k, xf, Vector3(w - 0.075, fy - 0.42, d), Vector3(w - 0.05, fy - 0.08, d + 0.045), "metal_plate")
	_b(k, xf, Vector3(w - 0.075, fy + 0.08, d), Vector3(w - 0.05, fy + 0.3, d + 0.045), "metal_plate")
	# plaqueta da marca
	_b(k, xf, Vector3(w * 0.5 - 0.08, fy - 0.12, d), Vector3(w * 0.5 + 0.08, fy - 0.08, d + 0.004), "metal_plate", "none", false, 1.2)
	# grade de ventilação no rodapé
	for i in 6:
		var gx := 0.1 + i * (w - 0.2) / 5.0
		_b(k, xf, Vector3(gx - 0.01, 0.02, d - 0.07), Vector3(gx + 0.01, 0.075, d - 0.06), "metal_plate", "none", false, 0.6)
