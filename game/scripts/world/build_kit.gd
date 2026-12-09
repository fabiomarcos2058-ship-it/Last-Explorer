class_name BuildKit
extends RefCounted
## Kit de construção arquitetônica. Gera geometria com UVs em escala real (metros / tile do material),
## cores de vértice para sujeira acumulada junto ao piso, colisões por tipo de superfície e oclusores.
## A geometria é agrupada por (grupo, material) => poucas draw calls por setor.

var root: Node3D
var group: String = "ext"
var floor_y: float = 0.0
var grime: bool = true
var rng := RandomNumberGenerator.new()
var decal_density: float = 1.0
var prop_density: float = 1.0

var _st: Dictionary = {}
var _mat_of: Dictionary = {}
var _group_of: Dictionary = {}
var _bodies: Dictionary = {}
var _occ_parent: Node3D


func _init(r: Node3D, seed_value: int = 1) -> void:
	root = r
	rng.seed = seed_value
	decal_density = float(Settings.get_v("decals", 1.0))
	prop_density = float(Settings.get_v("prop_density", 1.0))


# ======================================================================= primitivas

func _tool(mat: String) -> SurfaceTool:
	var key := group + "|" + mat
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
		_mat_of[key] = mat
		_group_of[key] = group
	return _st[key]


func _grime_color(y: float) -> Color:
	if not grime:
		return Color.WHITE
	var k := clampf((y - floor_y) / 1.3, 0.0, 1.0)
	var v := lerpf(0.6, 1.0, sqrt(k))
	return Color(v, v * 0.985, v * 0.96)


## Quad em espaço local do root. Corrige a ordem dos vértices para a face apontar para n.
func quad(mat: String, p: Array, n: Vector3, uv: Array, cols: Array = []) -> void:
	var st := _tool(mat)
	var a: Vector3 = p[0]
	var b: Vector3 = p[1]
	var c: Vector3 = p[2]
	var order := [0, 1, 2, 0, 2, 3]
	if (b - a).cross(c - a).dot(n) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.set_color(cols[i] if cols.size() == 4 else _grime_color((p[i] as Vector3).y))
		st.add_vertex(p[i])


## Caixa com transform arbitrário. UV planar por face em coordenadas "de mapeamento"
## (posição no mundo desrotacionada) => textura contínua entre peças vizinhas.
func box_xf(xf: Transform3D, size: Vector3, mat: String, surface: String = "", collide: bool = true, tint: float = 1.0) -> void:
	var h := size * 0.5
	var tile := Mats.tile(mat)
	var rot := xf.basis.orthonormalized()
	var inv := rot.inverse()
	var col_tint := Color(tint, tint, tint)
	for axis in 3:
		for s in [-1.0, 1.0]:
			var nl := Vector3.ZERO
			nl[axis] = s
			var u_ax := (axis + 1) % 3
			var v_ax := (axis + 2) % 3
			var corners := []
			for cu in [-1.0, 1.0]:
				for cv in [-1.0, 1.0]:
					var lp := Vector3.ZERO
					lp[axis] = s * h[axis]
					lp[u_ax] = cu * h[u_ax]
					lp[v_ax] = cv * h[v_ax]
					corners.append(lp)
			var ordered := [corners[0], corners[1], corners[3], corners[2]]
			var pts := []
			var uvs := []
			var cols := []
			for lp in ordered:
				var wp: Vector3 = xf * (lp as Vector3)
				pts.append(wp)
				var mp: Vector3 = inv * wp
				var uv := Vector2.ZERO
				match axis:
					0: uv = Vector2(mp.z, -mp.y)
					1: uv = Vector2(mp.x, mp.z)
					2: uv = Vector2(mp.x, -mp.y)
				uvs.append(uv / tile)
				var gc := _grime_color(wp.y)
				cols.append(Color(gc.r * col_tint.r, gc.g * col_tint.g, gc.b * col_tint.b))
			var nw: Vector3 = (rot * nl).normalized()
			quad(mat, pts, nw, uvs, cols)
	if collide and surface != "none":
		add_collider(xf, size, surface if surface != "" else _surface_for(mat))


## Caixa alinhada aos eixos a partir de min/max.
func box(a: Vector3, b: Vector3, mat: String, surface: String = "", collide: bool = true, tint: float = 1.0) -> void:
	var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	var size := mx - mn
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001:
		return
	box_xf(Transform3D(Basis(), (mn + mx) * 0.5), size, mat, surface, collide, tint)


func add_collider(xf: Transform3D, size: Vector3, surface: String) -> void:
	if not _bodies.has(surface):
		var body := StaticBody3D.new()
		body.name = "Col_" + surface
		body.set_meta("surface", surface)
		root.add_child(body)
		_bodies[surface] = body
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xf
	(_bodies[surface] as StaticBody3D).add_child(cs)


func add_occluder(a: Vector3, b: Vector3) -> void:
	if _occ_parent == null:
		_occ_parent = Node3D.new()
		_occ_parent.name = "Occluders"
		root.add_child(_occ_parent)
	var oi := OccluderInstance3D.new()
	var bo := BoxOccluder3D.new()
	bo.size = (b - a).abs()
	oi.occluder = bo
	oi.position = (a + b) * 0.5
	_occ_parent.add_child(oi)


func _surface_for(mat: String) -> String:
	if mat.begins_with("wood") or mat == "plywood":
		return "wood"
	if mat in ["rust", "metal_plate", "metal_red", "metal_painted_rust", "metal_grey_door", "shutter"]:
		return "metal"
	if mat in ["grass_ground", "forest_ground"]:
		return "grass"
	if mat == "gravel":
		return "gravel"
	if mat == "carpet":
		return "grass"
	return "concrete"


## Escreve as malhas. Grupos "int_*" recebem distância de visibilidade (interiores somem de longe).
func finalize(interior_range: float = 80.0) -> void:
	for key in _st.keys():
		var st: SurfaceTool = _st[key]
		st.generate_tangents()
		st.index()
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = "M_" + str(key).replace("|", "_")
		mi.mesh = mesh
		mi.material_override = Mats.get_mat(_mat_of[key])
		var g: String = _group_of[key]
		if g.begins_with("int"):
			# camada 2 = interiores: luzes externas sem sombra (postes) não iluminam através de lajes/paredes
			mi.layers = 2
			mi.visibility_range_end = interior_range
			mi.visibility_range_end_margin = 6.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		root.add_child(mi)
	_st.clear()
	_mat_of.clear()
	_group_of.clear()


# ======================================================================= paredes

## Parede reta alinhada ao eixo X (along="x") ou Z (along="z").
## p0/p1: Vector2(x, z) ao longo da linha central. openings: [{a, w, b, h, kind, style}] com a = offset desde p0.
func wall(p0: Vector2, p1: Vector2, y0: float, h: float, t: float, mat: String, openings: Array = [], opts: Dictionary = {}) -> void:
	var along_x: bool = absf(p1.x - p0.x) > absf(p1.y - p0.y)
	var L: float = absf(p1.x - p0.x) if along_x else absf(p1.y - p0.y)
	var dir_sign: float = signf((p1.x - p0.x) if along_x else (p1.y - p0.y))
	if dir_sign == 0.0:
		dir_sign = 1.0
	var surface: String = opts.get("surface", "concrete")
	var occl: bool = opts.get("occlude", false)
	var ops := openings.duplicate()
	ops.sort_custom(func(x, y): return x.a < y.a)
	var cursor := 0.0
	var pieces := []  # [a0, a1, yb, yt]
	for op in ops:
		var oa: float = clampf(op.a, 0.0, L)
		var ow: float = minf(op.w, L - oa)
		var ob: float = op.get("b", 0.0)
		var oh: float = op.get("h", 2.1)
		if oa > cursor + 0.001:
			pieces.append([cursor, oa, 0.0, h])
		if ob > 0.001:
			pieces.append([oa, oa + ow, 0.0, ob])
		if ob + oh < h - 0.001:
			pieces.append([oa, oa + ow, ob + oh, h])
		cursor = oa + ow
	if cursor < L - 0.001:
		pieces.append([cursor, L, 0.0, h])
	for pc in pieces:
		var a0: float = pc[0] * dir_sign
		var a1: float = pc[1] * dir_sign
		var mn: Vector3
		var mx: Vector3
		if along_x:
			mn = Vector3(p0.x + minf(a0, a1), y0 + pc[2], p0.y - t * 0.5)
			mx = Vector3(p0.x + maxf(a0, a1), y0 + pc[3], p0.y + t * 0.5)
		else:
			mn = Vector3(p0.x - t * 0.5, y0 + pc[2], p0.y + minf(a0, a1))
			mx = Vector3(p0.x + t * 0.5, y0 + pc[3], p0.y + maxf(a0, a1))
		box(mn, mx, mat, surface)
	if occl and ops.size() == 0:
		if along_x:
			add_occluder(Vector3(minf(p0.x, p1.x), y0, p0.y - t * 0.4), Vector3(maxf(p0.x, p1.x), y0 + h, p0.y + t * 0.4))
		else:
			add_occluder(Vector3(p0.x - t * 0.4, y0, minf(p0.y, p1.y)), Vector3(p0.x + t * 0.4, y0 + h, maxf(p0.y, p1.y)))
	# acabamentos das aberturas
	for op in ops:
		var kind: String = op.get("kind", "hole")
		var center_a: float = (op.a + op.w * 0.5) * dir_sign
		var c := Vector3(p0.x + center_a, y0 + op.get("b", 0.0), p0.y) if along_x else Vector3(p0.x, y0 + op.get("b", 0.0), p0.y + center_a)
		var axis := Vector3.RIGHT if along_x else Vector3.BACK
		if kind == "door":
			door_casing(c, axis, op.w, op.get("h", 2.1), t, op.get("trim", "wood_trim"))
		elif kind == "window":
			window(c, axis, op.w, op.get("h", 1.5), t, op.get("style", "glass"), op.get("trim", "wood_painted"), op.get("out_sign", 1.0))


## Guarnição de porta: alizares dos dois lados + revestimento do vão.
func door_casing(base_center: Vector3, axis: Vector3, w: float, h: float, t: float, mat: String) -> void:
	var nrm := axis.cross(Vector3.UP).normalized()  # perpendicular à parede
	var cw := 0.085
	var cd := 0.025
	for side in [-1.0, 1.0]:
		var off: Vector3 = nrm * side * (t * 0.5 + cd * 0.5)
		for js in [-1.0, 1.0]:
			var jc: Vector3 = base_center + axis * js * (w * 0.5 + cw * 0.5) + off + Vector3.UP * (h + cw) * 0.5
			_box_axis(jc, axis, nrm, Vector3(cw, h + cw, cd), mat, false)
		var hc: Vector3 = base_center + off + Vector3.UP * (h + cw * 0.5)
		_box_axis(hc, axis, nrm, Vector3(w + cw * 2.0, cw, cd), mat, false)
	# revestimento do vão (jambas)
	for js in [-1.0, 1.0]:
		var jl: Vector3 = base_center + axis * js * (w * 0.5 - 0.01) + Vector3.UP * h * 0.5
		_box_axis(jl, axis, nrm, Vector3(0.02, h, t + 0.01), mat, false)
	_box_axis(base_center + Vector3.UP * (h - 0.01), axis, nrm, Vector3(w, 0.02, t + 0.01), mat, false)


## Janela: revestimento, peitoril, caixilho de guilhotina com vidros. style: glass|broken|boarded|empty|dirty
func window(base_center: Vector3, axis: Vector3, w: float, h: float, t: float, style: String, mat: String, out_sign: float = 1.0) -> void:
	var nrm := axis.cross(Vector3.UP).normalized() * out_sign
	# revestimento interno do vão
	for js in [-1.0, 1.0]:
		_box_axis(base_center + axis * js * (w * 0.5 - 0.015) + Vector3.UP * h * 0.5, axis, nrm, Vector3(0.03, h, t + 0.005), mat, false)
	_box_axis(base_center + Vector3.UP * (h - 0.015), axis, nrm, Vector3(w, 0.03, t + 0.005), mat, false)
	# peitoril de pedra/madeira saliente
	_box_axis(base_center + nrm * 0.05 + Vector3.UP * -0.03, axis, nrm, Vector3(w + 0.14, 0.06, t + 0.12), "stone_trim", false)
	if style == "empty":
		return
	var fd := 0.06
	var fc := base_center + nrm * (t * 0.15)
	# caixilho externo
	for js in [-1.0, 1.0]:
		_box_axis(fc + axis * js * (w * 0.5 - 0.04) + Vector3.UP * h * 0.5, axis, nrm, Vector3(0.08, h, fd), mat, false)
	_box_axis(fc + Vector3.UP * (h - 0.04), axis, nrm, Vector3(w, 0.08, fd), mat, false)
	_box_axis(fc + Vector3.UP * 0.04, axis, nrm, Vector3(w, 0.08, fd), mat, false)
	# travessa central (guilhotina)
	_box_axis(fc + Vector3.UP * h * 0.5, axis, nrm, Vector3(w, 0.07, fd + 0.02), mat, false)
	# vidros
	if style in ["glass", "broken", "dirty"]:
		for half in [0.25, 0.75]:
			if style == "broken" and rng.randf() < 0.6:
				continue
			var gc: Vector3 = fc + Vector3.UP * h * half
			var gmat := "glass_dirty" if (style == "dirty" or rng.randf() < 0.35) else "glass"
			_box_axis(gc, axis, nrm, Vector3(w - 0.12, h * 0.5 - 0.1, 0.006), gmat, false)
	if style == "boarded":
		var bc := base_center + nrm * (t * 0.5 + 0.02)
		var n_boards := int(ceil(h / 0.24))
		for i in n_boards:
			var y := 0.12 + i * (h / n_boards)
			var jitter := rng.randf_range(-0.03, 0.03)
			_box_axis(bc + Vector3.UP * (y + jitter), axis, nrm, Vector3(w + 0.2, 0.2, 0.025), "plywood", false, rng.randf_range(0.0, 0.05))
		add_collider(Transform3D(_axis_basis(axis, nrm), base_center + Vector3.UP * h * 0.5), Vector3(w, h, t), "wood")
	elif style != "broken":
		add_collider(Transform3D(_axis_basis(axis, nrm), base_center + Vector3.UP * h * 0.5), Vector3(w, h, 0.05), "concrete")


func _axis_basis(axis: Vector3, nrm: Vector3) -> Basis:
	return Basis(axis.normalized(), Vector3.UP, nrm.normalized())


## Caixa orientada por eixo da parede: size = (ao longo, altura, profundidade).
func _box_axis(center: Vector3, axis: Vector3, nrm: Vector3, size: Vector3, mat: String, collide: bool, roll: float = 0.0) -> void:
	var b := _axis_basis(axis, nrm)
	if roll != 0.0:
		b = b.rotated(nrm.normalized(), roll)
	box_xf(Transform3D(b, center), size, mat, "", collide)


# ======================================================================= lajes

## Laje retangular com vãos (Rect2 em x,z). Topo com material de piso, base com material de teto.
func slab(x0: float, z0: float, x1: float, z1: float, y_top: float, thick: float, floor_mat: String, ceil_mat: String, holes: Array = [], surface: String = "") -> void:
	var xs := [x0, x1]
	var zs := [z0, z1]
	for r in holes:
		var rr: Rect2 = r
		xs.append(clampf(rr.position.x, x0, x1))
		xs.append(clampf(rr.end.x, x0, x1))
		zs.append(clampf(rr.position.y, z0, z1))
		zs.append(clampf(rr.end.y, z0, z1))
	xs.sort()
	zs.sort()
	xs = _uniq(xs)
	zs = _uniq(zs)
	var surf := surface if surface != "" else _surface_for(floor_mat)
	for j in zs.size() - 1:
		var run_start := -1
		for i in xs.size():
			var filled := false
			if i < xs.size() - 1:
				var cx: float = (xs[i] + xs[i + 1]) * 0.5
				var cz: float = (zs[j] + zs[j + 1]) * 0.5
				filled = true
				for r in holes:
					if (r as Rect2).has_point(Vector2(cx, cz)):
						filled = false
						break
			if filled and run_start < 0:
				run_start = i
			elif not filled and run_start >= 0:
				var a := Vector3(xs[run_start], y_top - thick, zs[j])
				var b := Vector3(xs[i], y_top, zs[j + 1])
				var g := grime
				grime = false
				box(Vector3(a.x, y_top - 0.04, a.z), b, floor_mat, surf, true)
				box(a, Vector3(b.x, y_top - 0.04, b.z), ceil_mat, surf, false)
				grime = g
				run_start = -1
	if holes.is_empty() and thick >= 0.15:
		add_occluder(Vector3(x0, y_top - thick * 0.8, z0), Vector3(x1, y_top - 0.02, z1))


func _uniq(arr: Array) -> Array:
	var out := []
	for v in arr:
		if out.is_empty() or absf(float(v) - float(out[-1])) > 0.001:
			out.append(v)
	return out


# ======================================================================= escadas e guarda-corpos

## Lance de escada. start = centro da borda do primeiro degrau no piso; dir = direção horizontal (eixo).
func stairs(start: Vector3, dir: Vector3, width: float, rise: float, run: float, tread_mat: String, under_mat: String, stringer_mat: String = "") -> void:
	dir = dir.normalized()
	var n: int = maxi(1, int(round(rise / 0.185)))
	var r: float = rise / n
	var d: float = run / n
	var side := Vector3.UP.cross(dir).normalized()
	var hw := width * 0.5
	# espessura vertical da laje sob os degraus (medida a partir da linha dos bocéis)
	var under := r + 0.16
	var k_slope := rise / run
	var g := grime
	grime = false
	# Escada maciça: piso + espelho de cada degrau, laterais fechadas (perfil em serra até a laje
	# inclinada) e face inferior contínua. Antes cada degrau era um bloco solto e a lateral ficava
	# vazada ("dentes" pretos vistos de lado).
	for i in n:
		var x0 := d * i
		var x1 := d * (i + 1)
		var ytop := r * (i + 1)
		var tint := Color.WHITE * rng.randf_range(0.85, 1.0)
		tint.a = 1.0
		# piso do degrau
		_stair_quad(tread_mat, start, dir, side, [Vector3(-hw, ytop, x0), Vector3(hw, ytop, x0), Vector3(hw, ytop, x1), Vector3(-hw, ytop, x1)], Vector3.UP, tint)
		# espelho (frente vertical)
		_stair_quad(tread_mat if stringer_mat == "" else under_mat, start, dir, side, [Vector3(-hw, r * i, x0), Vector3(hw, r * i, x0), Vector3(hw, ytop, x0), Vector3(-hw, ytop, x0)], -dir, tint * 0.85)
		# bocel
		box_xf(Transform3D(Basis(side, Vector3.UP, dir), start + dir * (x0 + 0.015) + Vector3.UP * (ytop - 0.015)), Vector3(width + 0.02, 0.03, 0.05), tread_mat, "", false, 0.8)
		# laterais: coluna do degrau, do topo até a laje inclinada (cortada no nível do piso de partida,
		# para não atravessar a laje e aparecer no teto do pavimento de baixo)
		var b0 := k_slope * x0 - under
		var b1 := k_slope * x1 - under
		var cols_x := [[x0, maxf(b0, 0.0), x1, maxf(b1, 0.0)]]
		if b0 < 0.0 and b1 > 0.0:
			var xc := under / k_slope
			cols_x = [[x0, 0.0, xc, 0.0], [xc, 0.0, x1, b1]]
		for s in [-1.0, 1.0]:
			for cx in cols_x:
				_stair_quad(stringer_mat if stringer_mat != "" else under_mat, start, dir, side,
					[Vector3(s * hw, cx[1], cx[0]), Vector3(s * hw, cx[3], cx[2]), Vector3(s * hw, ytop, cx[2]), Vector3(s * hw, ytop, cx[0])], side * s, Color.WHITE)
	# face inferior inclinada (a partir de onde sai do piso) e fundo no topo do lance
	var xs0 := minf(under / k_slope, run)
	_stair_quad(under_mat, start, dir, side, [Vector3(-hw, 0.0, xs0), Vector3(hw, 0.0, xs0), Vector3(hw, rise - under, run), Vector3(-hw, rise - under, run)],
		(Vector3.UP * -run + dir * rise).normalized(), Color.WHITE)
	_stair_quad(under_mat, start, dir, side, [Vector3(-hw, rise - under, run), Vector3(hw, rise - under, run), Vector3(hw, rise, run), Vector3(-hw, rise, run)], dir, Color.WHITE)
	grime = g
	# rodapé lateral (testeira) aparente quando há material de acabamento
	var slope := dir * run + Vector3.UP * rise
	var z_ax := slope.normalized()
	var x_ax := Vector3.UP.cross(dir).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var sb := Basis(x_ax, y_ax, z_ax)
	var L := slope.length()
	add_collider(Transform3D(sb, start + slope * 0.5 + Vector3.UP * (r * 0.4) - y_ax * 0.06), Vector3(width, 0.12, L + 0.1), _surface_for(tread_mat))
	if stringer_mat != "":
		for s in [-1.0, 1.0]:
			box_xf(Transform3D(sb, start + slope * 0.5 + x_ax * s * (hw + 0.02) + y_ax * (r * 0.25)), Vector3(0.035, 0.26, L + 0.05), stringer_mat, "", false)


## Quad de escada em coordenadas (lateral, altura, avanço) relativas a start; UV planar no mundo.
func _stair_quad(mat: String, start: Vector3, dir: Vector3, side: Vector3, lp: Array, n: Vector3, tint: Color) -> void:
	var pts := []
	var uvs := []
	var cols := []
	var tl := Mats.tile(mat)
	var an := n.abs()
	for v in lp:
		var p: Vector3 = start + side * v.x + Vector3.UP * v.y + dir * v.z
		pts.append(p)
		var uv: Vector2
		if an.y >= an.x and an.y >= an.z:
			uv = Vector2(p.x, p.z)
		elif an.x >= an.z:
			uv = Vector2(p.z, -p.y)
		else:
			uv = Vector2(p.x, -p.y)
		uvs.append(uv / tl)
		cols.append(tint)
	quad(mat, pts, n, uvs, cols)


## Cilindro facetado com UV contínuo (u = comprimento do arco, v = altura) e tampas.
## Normais suavizadas a partir de 8 lados. Substitui o antigo prisma feito de caixas sobrepostas,
## que gerava listras (faces quase coplanares brigando no z-buffer).
func cylinder(base: Vector3, radius: float, height: float, mat: String, sides: int = 12, caps: bool = true, tint: float = 1.0) -> void:
	var st := _tool(mat)
	var tl := Mats.tile(mat)
	var smooth := sides >= 8
	var circ := TAU * radius
	var col := Color(tint, tint, tint)
	for i in sides:
		var a0 := TAU * i / sides + PI / sides
		var a1 := TAU * (i + 1) / sides + PI / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var fn := ((d0 + d1) * 0.5).normalized()
		var n0 := d0 if smooth else fn
		var n1 := d1 if smooth else fn
		var p00 := base + d0 * radius
		var p10 := base + d1 * radius
		var p01 := p00 + Vector3.UP * height
		var p11 := p10 + Vector3.UP * height
		var u0 := circ * i / sides / tl
		var u1 := circ * (i + 1) / sides / tl
		var v0 := (base.y) / tl
		var v1 := (base.y + height) / tl
		# ordem anti-horária vista de fora (normal para fora)
		var verts := [[p00, n0, Vector2(u0, -v0)], [p01, n0, Vector2(u0, -v1)], [p11, n1, Vector2(u1, -v1)],
			[p00, n0, Vector2(u0, -v0)], [p11, n1, Vector2(u1, -v1)], [p10, n1, Vector2(u1, -v0)]]
		if (p01 - p00).cross(p11 - p00).dot(fn) > 0.0:
			verts = [verts[0], verts[2], verts[1], verts[3], verts[5], verts[4]]
		for vv in verts:
			st.set_normal(vv[1])
			st.set_uv(vv[2])
			var gc := _grime_color((vv[0] as Vector3).y)
			st.set_color(Color(gc.r * col.r, gc.g * col.g, gc.b * col.b))
			st.add_vertex(vv[0])
		if caps:
			var top := base + Vector3.UP * height
			var cpts := [top, p11, p01, p01]
			var cuv := []
			for cp in cpts:
				cuv.append(Vector2((cp as Vector3).x, (cp as Vector3).z) / tl)
			quad(mat, cpts, Vector3.UP, cuv)


## Guarda-corpo entre dois pontos (base). Funciona inclinado (escadas).
func railing(a: Vector3, b: Vector3, h: float = 0.95, rail_mat: String = "wood_dark", bal_mat: String = "wood_dark", spacing: float = 0.13, bal_size: float = 0.035, newels: bool = true, collide: bool = true) -> void:
	var seg := b - a
	var horiz := Vector3(seg.x, 0, seg.z)
	var L := seg.length()
	if L < 0.05:
		return
	var z_ax := seg.normalized()
	var x_ax := Vector3.UP.cross(horiz.normalized()).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var rb := Basis(x_ax, y_ax, z_ax)
	# corrimão
	box_xf(Transform3D(rb, a + seg * 0.5 + Vector3.UP * h), Vector3(0.07, 0.06, L + 0.04), rail_mat, "", false)
	var flat := absf(seg.y) < 0.05
	if flat:
		box_xf(Transform3D(rb, a + seg * 0.5 + Vector3.UP * 0.07), Vector3(0.05, 0.04, L), rail_mat, "", false)
	var count: int = maxi(1, int(horiz.length() / spacing))
	for i in range(1, count):
		var p := a + seg * (float(i) / count)
		var yb := 0.09 if flat else 0.0
		box(p + Vector3(-bal_size * 0.5, yb, -bal_size * 0.5), p + Vector3(bal_size * 0.5, h - 0.03, bal_size * 0.5), bal_mat, "", false)
	if newels:
		for p in [a, b]:
			box(p + Vector3(-0.055, 0, -0.055), p + Vector3(0.055, h + 0.12, 0.055), rail_mat, "", false)
			box(p + Vector3(-0.07, h + 0.12, -0.07), p + Vector3(0.07, h + 0.17, 0.07), rail_mat, "", false)
	if collide:
		add_collider(Transform3D(rb, a + seg * 0.5 + Vector3.UP * (h * 0.5 + 0.05)), Vector3(0.08, h + 0.1, L), "wood")


## Corrimão de parede sobre suportes (como nas escadas do banco).
func wall_handrail(a: Vector3, b: Vector3, mat: String = "wood_dark") -> void:
	var seg := b - a
	var z_ax := seg.normalized()
	var horiz := Vector3(seg.x, 0, seg.z).normalized()
	var x_ax := Vector3.UP.cross(horiz).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	box_xf(Transform3D(Basis(x_ax, y_ax, z_ax), a + seg * 0.5), Vector3(0.055, 0.055, seg.length()), mat, "", false)
	var n: int = maxi(2, int(seg.length() / 1.4) + 1)
	for i in n:
		var p := a + seg * (float(i) / (n - 1))
		box(p + Vector3(-0.015, -0.12, -0.015), p + Vector3(0.015, -0.02, 0.015), "rust", "", false)


# ======================================================================= arcos

## Arco semicircular no plano vertical. center = centro do semicírculo; axis = direção da parede.
## Preenche os tímpanos até y_top e cria anel de tijolo.
func arch(center: Vector3, axis: Vector3, radius: float, depth: float, ring_w: float, y_top: float, wall_mat: String, ring_mat: String, segments: int = 14) -> void:
	axis = axis.normalized()
	var nrm := axis.cross(Vector3.UP).normalized()
	var bs := Basis(axis, Vector3.UP, nrm)
	# tímpanos (faixas verticais entre o arco e o topo)
	var strips := 18
	for i in strips:
		var u0 := -radius - ring_w + (2.0 * (radius + ring_w)) * i / strips
		var u1 := -radius - ring_w + (2.0 * (radius + ring_w)) * (i + 1) / strips
		var um := (u0 + u1) * 0.5
		var r_out := radius + ring_w
		var y_arc := 0.0
		if absf(um) < r_out:
			y_arc = sqrt(r_out * r_out - um * um)
		var y0 := center.y + y_arc
		if y0 < y_top - 0.01:
			var c := center + axis * um + Vector3.UP * (y_arc + (y_top - y0) * 0.5)
			box_xf(Transform3D(bs, c), Vector3(u1 - u0 + 0.002, y_top - y0, depth), wall_mat, "", false)
	# anel de aduelas
	for i in segments:
		var a0 := PI * i / segments
		var a1 := PI * (i + 1) / segments
		var am := (a0 + a1) * 0.5
		var rm := radius + ring_w * 0.5
		var c := center + axis * (cos(am) * rm) + Vector3.UP * (sin(am) * rm)
		var seg_len := 2.0 * rm * sin((a1 - a0) * 0.5) + 0.01
		var radial := (axis * cos(am) + Vector3.UP * sin(am)).normalized()
		var tb := Basis(radial.cross(nrm).normalized(), radial, nrm)
		box_xf(Transform3D(tb, c), Vector3(seg_len, ring_w, depth + 0.04), ring_mat, "", false)


## Vidraça em leque dentro do arco (com caixilhos radiais).
func fan_window(center: Vector3, axis: Vector3, radius: float, mat: String = "rust", glass: String = "glass_dirty") -> void:
	axis = axis.normalized()
	var nrm := axis.cross(Vector3.UP).normalized()
	var bs := Basis(axis, Vector3.UP, nrm)
	var strips := 12
	for i in strips:
		var u0 := -radius + 2.0 * radius * i / strips
		var u1 := -radius + 2.0 * radius * (i + 1) / strips
		var um := (u0 + u1) * 0.5
		var hh := sqrt(maxf(radius * radius - um * um, 0.0))
		if rng.randf() < 0.75:
			box_xf(Transform3D(bs, center + axis * um + Vector3.UP * hh * 0.5), Vector3(u1 - u0, hh, 0.006), glass, "", false)
	for k in 7:
		var ang := PI * (k + 1) / 8.0
		var radial := (axis * cos(ang) + Vector3.UP * sin(ang)).normalized()
		var c := center + radial * radius * 0.5
		box_xf(Transform3D(Basis(radial.cross(nrm).normalized(), radial, nrm), c), Vector3(0.03, radius, 0.04), mat, "", false)
	box_xf(Transform3D(bs, center + Vector3.UP * 0.02), Vector3(radius * 2.0, 0.05, 0.06), mat, "", false)


# ======================================================================= detalhes

## Rodapé ao longo de uma parede (lado indicado por nrm).
func baseboard(a: Vector3, b: Vector3, nrm: Vector3, mat: String = "wood_trim", hgt: float = 0.14) -> void:
	var seg := b - a
	var axis := seg.normalized()
	var c := (a + b) * 0.5 + nrm * 0.012 + Vector3.UP * hgt * 0.5
	_box_axis(c, axis, nrm, Vector3(seg.length(), hgt, 0.024), mat, false)


## Entulho: pedaços de reboco/concreto espalhados (sem colisão), batched.
func debris(center: Vector3, radius: float, count: int, mat: String = "plaster_damaged", max_size: float = 0.18) -> void:
	count = int(count * prop_density)
	var g := grime
	grime = false
	for i in count:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var s := rng.randf_range(0.03, max_size)
		var p := center + Vector3(cos(ang) * r, s * 0.25, sin(ang) * r)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		box_xf(Transform3D(b, p), Vector3(s, s * rng.randf_range(0.15, 0.4), s * rng.randf_range(0.5, 1.0)), mat, "", false, rng.randf_range(0.55, 0.95))
	grime = g


## Decalque projetado. nrm = normal da superfície (decalque projeta contra ela).
func decal(pos: Vector3, nrm: Vector3, size: Vector2, tex_name: String, depth: float = 0.6, modulate: Color = Color.WHITE, spin: float = -999.0) -> void:
	if rng.randf() > decal_density:
		return
	var d := Decal.new()
	d.texture_albedo = Mats.decal_texture(tex_name)
	d.size = Vector3(size.x, depth, size.y)
	var up := nrm.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var x_ax := ref.cross(up).normalized()
	var z_ax := x_ax.cross(up).normalized()
	var b := Basis(x_ax, up, z_ax)
	var sp := spin if spin > -900.0 else (rng.randf() * TAU if absf(up.y) > 0.9 else rng.randf_range(-0.15, 0.15))
	b = b.rotated(up, sp)
	d.transform = Transform3D(b, pos)
	d.modulate = modulate
	d.albedo_mix = 1.0
	d.normal_fade = 0.35
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 30.0
	d.distance_fade_length = 10.0
	root.add_child(d)


# ======================================================================= telhados

## Triângulo (oitão). UV planar no plano dominante da normal.
func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var tile := Mats.tile(mat)
	var pts := [a, b, c, c]
	var uvs := []
	for p in pts:
		var v: Vector3 = p
		if absf(n.z) >= absf(n.x):
			uvs.append(Vector2(v.x, -v.y) / tile)
		else:
			uvs.append(Vector2(v.z, -v.y) / tile)
	quad(mat, pts, n.normalized(), uvs)


## Telhado de duas águas sobre o retângulo (x0,z0)-(x1,z1). ridge_along_z: cumeeira paralela a Z
## (oitões nas faces z0/z1). Gera as duas águas (com colisão), os oitões no material wall_mat
## (dupla face: externa e interna) e testeiras.
func gable_roof(x0: float, z0: float, x1: float, z1: float, eave_y: float, rise: float, ridge_along_z: bool, overhang: float, roof_mat: String, wall_mat: String, inner_mat: String = "") -> void:
	var g := grime
	grime = false
	var th := 0.12
	if ridge_along_z:
		var half := (x1 - x0) * 0.5
		var xm := (x0 + x1) * 0.5
		var L := sqrt(half * half + rise * rise) + overhang
		var ang := atan2(rise, half)
		for s in [-1.0, 1.0]:
			# água: centro a meio caminho entre beiral e cumeeira
			var b := Basis(Vector3.BACK, -s * ang)
			var c := Vector3(xm + s * (half - (L - overhang) * 0.5 * cos(ang) + overhang * 0.5 * cos(ang)), eave_y + rise * 0.5 - overhang * 0.5 * sin(ang) + th * 0.5, (z0 + z1) * 0.5)
			box_xf(Transform3D(b, c), Vector3(L, th, (z1 - z0) + overhang * 2.0), roof_mat, "concrete", true)
		for zz in [z0, z1]:
			var n := Vector3(0, 0, -1 if zz == z0 else 1)
			tri(wall_mat, Vector3(x0, eave_y, zz), Vector3(x1, eave_y, zz), Vector3(xm, eave_y + rise, zz), n)
			if inner_mat != "":
				var zi: float = zz + (0.16 if zz == z0 else -0.16)
				tri(inner_mat, Vector3(x0 + 0.2, eave_y, zi), Vector3(x1 - 0.2, eave_y, zi), Vector3(xm, eave_y + rise - 0.25, zi), -n)
	else:
		var half2 := (z1 - z0) * 0.5
		var zm := (z0 + z1) * 0.5
		var L2 := sqrt(half2 * half2 + rise * rise) + overhang
		var ang2 := atan2(rise, half2)
		for s in [-1.0, 1.0]:
			var b2 := Basis(Vector3.RIGHT, s * ang2)
			var c2 := Vector3((x0 + x1) * 0.5, eave_y + rise * 0.5 - overhang * 0.5 * sin(ang2) + th * 0.5, zm + s * (half2 - (L2 - overhang) * 0.5 * cos(ang2) + overhang * 0.5 * cos(ang2)))
			box_xf(Transform3D(b2, c2), Vector3((x1 - x0) + overhang * 2.0, th, L2), roof_mat, "concrete", true)
		for xx in [x0, x1]:
			var n2 := Vector3(-1 if xx == x0 else 1, 0, 0)
			tri(wall_mat, Vector3(xx, eave_y, z0), Vector3(xx, eave_y, z1), Vector3(xx, eave_y + rise, zm), n2)
			if inner_mat != "":
				var xi: float = xx + (0.16 if xx == x0 else -0.16)
				tri(inner_mat, Vector3(xi, eave_y, z0 + 0.2), Vector3(xi, eave_y, z1 - 0.2), Vector3(xi, eave_y + rise - 0.25, zm), -n2)
	grime = g
