extends Node
## Biblioteca de materiais PBR (Poly Haven CC0). Cria e guarda em cache ORMMaterial3D
## a partir de diffuse + normal (OpenGL) + ARM (AO/Rough/Metal), com tint e escala de repetição.

const TEX_ROOT := "res://assets/textures/polyhaven/%s/%s_%s_2k.jpg"

## tile = metros por repetição da textura (usado pelo BuildKit para gerar UVs no mundo).
const DEFS := {
	# paredes
	"plaster": {tex = "peeling_painted_wall", tile = 3.0, tint = Color(1.0, 0.96, 0.9), sat = 0.45, bright = 1.05},
	"plaster_worn": {tex = "peeling_painted_wall", tile = 3.0, tint = Color(0.97, 0.92, 0.82), sat = 0.22, bright = 1.12, macro = 0.3},
	"plaster_cracked": {tex = "worn_cracked_plaster", tile = 3.0, tint = Color(0.95, 0.93, 0.88)},
	"plaster_damaged": {tex = "damaged_plaster", tile = 4.0},
	"plaster_blue": {tex = "peeling_painted_wall", tile = 3.0, tint = Color(0.66, 0.74, 0.82), sat = 0.12, bright = 1.12, macro = 0.3},
	"plaster_green": {tex = "peeling_painted_wall", tile = 3.0, tint = Color(0.66, 0.76, 0.64), sat = 0.25, bright = 1.1},
	"ceiling": {tex = "peeling_painted_wall", tile = 3.2, tint = Color(0.92, 0.9, 0.86), sat = 0.08, bright = 1.3, normal = 0.6, macro = 0.35},
	"wallpaper": {tex = "decrepit_wallpaper", tile = 2.0},
	"brick_painted": {tex = "painted_brick", tile = 2.0, tint = Color(0.9, 0.88, 0.82)},
	"cinderblock": {tex = "concrete_block_wall", tile = 2.4},
	"concrete_wall": {tex = "concrete_floor_worn_001", tile = 3.0, tint = Color(0.85, 0.84, 0.82)},
	# fachadas
	"brick_red": {tex = "red_brick_03", tile = 2.0},
	"brick_buff": {tex = "yellow_bricks", tile = 2.2, tint = Color(0.95, 0.92, 0.85)},
	"brick_old": {tex = "worn_brick_wall", tile = 2.0},
	"stone_trim": {tex = "white_sandstone_blocks_02", tile = 2.5, tint = Color(0.86, 0.83, 0.76)},
	# pisos
	"wood_floor": {tex = "old_wood_floor", tile = 2.5},
	"wood_floor_worn": {tex = "wood_floor_worn", tile = 2.5, tint = Color(0.8, 0.75, 0.7)},
	"concrete_floor": {tex = "concrete_floor_worn_001", tile = 3.0},
	"concrete_damaged": {tex = "damaged_concrete_floor", tile = 3.0},
	"tile_floor": {tex = "worn_tile_floor", tile = 2.0},
	"linoleum": {tex = "old_linoleum_flooring_01", tile = 2.0},
	"carpet": {tex = "dirty_carpet", tile = 2.0, tint = Color(0.8, 0.76, 0.72)},
	"marble": {tex = "marble_tiles", tile = 2.0, tint = Color(0.82, 0.8, 0.76)},
	# madeira / metal
	"wood_dark": {tex = "dark_wooden_planks", tile = 1.5},
	"wood_trim": {tex = "dark_wooden_planks", tile = 1.0, tint = Color(0.75, 0.55, 0.42)},
	"wood_painted": {tex = "wood_peeling_paint_weathered", tile = 2.0},
	"wood_white": {tex = "wood_peeling_paint_weathered", tile = 1.0, tint = Color(1.0, 0.98, 0.94)},
	"cabinet_cream": {tex = "peeling_painted_wall", tile = 1.1, tint = Color(0.96, 0.92, 0.8), sat = 0.15, bright = 1.2, macro = 0.15},
	"cabinet_green": {tex = "peeling_painted_wall", tile = 1.1, tint = Color(0.62, 0.76, 0.64), sat = 0.15, bright = 1.15, macro = 0.15},
	"counter_tile": {tex = "worn_tile_floor", tile = 0.6, tint = Color(0.95, 0.95, 0.92)},
	"wood_green": {tex = "wood_peeling_paint_weathered", tile = 1.0, tint = Color(0.6, 0.74, 0.6), sat = 0.45},
	"wood_red": {tex = "wood_peeling_paint_weathered", tile = 1.0, tint = Color(0.72, 0.1, 0.06)},
	"plywood": {tex = "weathered_planks", tile = 1.6, tint = Color(0.9, 0.82, 0.7)},
	"rust": {tex = "rusty_metal_02", tile = 1.5},
	"metal_painted_rust": {tex = "rusty_painted_metal", tile = 1.5},
	"metal_plate": {tex = "metal_plate", tile = 1.5, tint = Color(0.6, 0.6, 0.62)},
	"metal_red": {tex = "metal_plate", tile = 1.5, tint = Color(0.55, 0.07, 0.04)},
	"metal_grey_door": {tex = "rusty_painted_metal", tile = 1.5, tint = Color(0.62, 0.64, 0.66)},
	"shutter": {tex = "painted_metal_shutter", tile = 2.0},
	# exterior
	"asphalt": {tex = "asphalt_02", tile = 6.0, tint = Color(0.85, 0.85, 0.85)},
	"sidewalk": {tex = "dirty_concrete", tile = 3.0},
	"grass_ground": {tex = "sparse_grass", tile = 4.0},
	"forest_ground": {tex = "forest_floor", tile = 4.0, tint = Color(0.55, 0.5, 0.42)},
	"gravel": {tex = "gravel_floor", tile = 3.0, tint = Color(0.72, 0.7, 0.66)},
	"bark": {tex = "bark_brown_02", tile = 1.5},
	"paint_yellow": {tex = "dirty_concrete", tile = 1.0, tint = Color(0.95, 0.72, 0.18)},
	"paint_white": {tex = "dirty_concrete", tile = 1.0, tint = Color(1.0, 1.0, 0.97)},
	"pole_wood": {tex = "bark_brown_02", tile = 2.0, tint = Color(0.55, 0.48, 0.42), normal = 0.4},
	"siding": {tex = "wood_peeling_paint_weathered", tile = 2.0, tint = Color(0.92, 0.9, 0.85)},
	"siding_green": {tex = "wood_peeling_paint_weathered", tile = 2.0, tint = Color(0.55, 0.65, 0.55)},
	"roof_shingle": {tex = "asphalt_02", tile = 2.0, tint = Color(0.45, 0.42, 0.42)},
	"camper": {tex = "metal_plate", tile = 3.0, tint = Color(0.92, 0.9, 0.84)},
	"rail_steel": {tex = "rusty_metal_02", tile = 1.0},
}

var _cache: Dictionary = {}
var _tex_cache: Dictionary = {}


func tile(id: String) -> float:
	var d: Dictionary = DEFS.get(id, {})
	return float(d.get("tile", 2.0))


func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex_cache[path] = t
	return t


func get_mat(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	var m: Material = _make(id)
	_cache[id] = m
	return m


func _make(id: String) -> Material:
	if DEFS.has(id):
		var d: Dictionary = DEFS[id]
		var t: String = d.tex
		var m := ShaderMaterial.new()
		m.shader = _surface_shader()
		m.set_shader_parameter("albedo_tex", tex(TEX_ROOT % [t, t, "diff"]))
		m.set_shader_parameter("normal_tex", tex(TEX_ROOT % [t, t, "nor_gl"]))
		m.set_shader_parameter("arm_tex", tex(TEX_ROOT % [t, t, "arm"]))
		m.set_shader_parameter("macro_tex", _macro_noise())
		m.set_shader_parameter("normal_strength", float(d.get("normal", 1.0)))
		m.set_shader_parameter("tint", d.get("tint", Color.WHITE))
		m.set_shader_parameter("saturation", float(d.get("sat", 1.0)))
		m.set_shader_parameter("brightness", float(d.get("bright", 1.0)))
		m.set_shader_parameter("macro_amount", float(d.get("macro", 0.22)))
		m.set_shader_parameter("breakup", 0.0 if (d.get("no_breakup", false) or not bool(Settings.get_v("tex_breakup", true))) else 1.0)
		m.set_shader_parameter("rough_bias", float(d.get("rough", 0.0)))
		return m
	match id:
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.55, 0.6, 0.55, 0.22)
			g.roughness = 0.12
			g.metallic_specular = 0.8
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			return g
		"glass_dirty":
			var g2 := StandardMaterial3D.new()
			g2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g2.albedo_color = Color(0.42, 0.42, 0.36, 0.55)
			g2.roughness = 0.45
			g2.cull_mode = BaseMaterial3D.CULL_DISABLED
			return g2
		"home_wall", "home_ceiling", "home_cabinet", "fridge":
			# superfícies limpas da casa do jogador (pintura nova: cor lisa + relevo leve do reboco)
			var hw := StandardMaterial3D.new()
			hw.albedo_color = {"home_wall": Color(0.72, 0.7, 0.64), "home_ceiling": Color(0.86, 0.85, 0.82),
				"home_cabinet": Color(0.82, 0.8, 0.74), "fridge": Color(0.9, 0.9, 0.88)}[id]
			hw.roughness = 0.35 if id == "fridge" else 0.85
			if id != "fridge":
				hw.normal_enabled = true
				hw.normal_texture = tex(TEX_ROOT % ["worn_plaster_wall", "worn_plaster_wall", "nor_gl"])
				hw.normal_scale = 0.35
			hw.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			return hw
		"black":
			var b := StandardMaterial3D.new()
			b.albedo_color = Color(0.02, 0.02, 0.02)
			b.roughness = 0.9
			return b
		"lamp_glow":
			var e := StandardMaterial3D.new()
			e.albedo_color = Color(1, 0.85, 0.6)
			e.emission_enabled = true
			e.emission = Color(1.0, 0.72, 0.42)
			e.emission_energy_multiplier = 6.0
			return e
		"lamp_glow_white":
			var e2 := StandardMaterial3D.new()
			e2.albedo_color = Color(0.9, 0.95, 1.0)
			e2.emission_enabled = true
			e2.emission = Color(0.85, 0.92, 1.0)
			e2.emission_energy_multiplier = 5.0
			return e2
		"lamp_off":
			var o := StandardMaterial3D.new()
			o.albedo_color = Color(0.5, 0.5, 0.45)
			o.roughness = 0.3
			return o
		"window_lit":
			var w := StandardMaterial3D.new()
			w.albedo_color = Color(0.1, 0.08, 0.05)
			w.emission_enabled = true
			w.emission = Color(1.0, 0.7, 0.4)
			w.emission_energy_multiplier = 1.2
			return w
		"foliage":
			var f := StandardMaterial3D.new()
			f.albedo_texture = tex("res://assets/textures/generated/foliage_leaves.png")
			f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			f.alpha_scissor_threshold = 0.5
			f.cull_mode = BaseMaterial3D.CULL_DISABLED
			f.roughness = 0.8
			f.backlight_enabled = true
			f.backlight = Color(0.25, 0.3, 0.12)
			f.albedo_color = Color(0.85, 0.9, 0.8)
			f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			return f
		"shadow_figure":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.0, 0.0, 0.0, 0.93)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.roughness = 1.0
			s.metallic_specular = 0.0
			s.rim_enabled = true
			s.rim = 0.3
			return s
		"cloth":
			var c := StandardMaterial3D.new()
			c.albedo_color = Color(0.72, 0.7, 0.66)
			c.roughness = 0.95
			c.albedo_texture = tex(TEX_ROOT % ["dirty_carpet", "dirty_carpet", "diff"])
			c.vertex_color_use_as_albedo = true
			return c
		"mattress":
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(0.62, 0.55, 0.45)
			mt.albedo_texture = tex(TEX_ROOT % ["dirty_carpet", "dirty_carpet", "diff"])
			mt.roughness = 0.95
			mt.vertex_color_use_as_albedo = true
			return mt
	push_warning("Material desconhecido: %s" % id)
	var fb := StandardMaterial3D.new()
	fb.albedo_color = Color(1, 0, 1)
	return fb


var _shader: Shader
var _noise: NoiseTexture2D


func _surface_shader() -> Shader:
	if _shader == null:
		_shader = load("res://shaders/surface.gdshader")
	return _shader


## Ruído contínuo (sem emenda) usado como máscara de mistura e variação de tom das superfícies.
func _macro_noise() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 4
		n.seed = 1909
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.normalize = true
		_noise.noise = n
	return _noise


func decal_texture(name: String) -> Texture2D:
	return tex("res://assets/textures/generated/%s.png" % name)
