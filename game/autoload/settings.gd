extends Node
## Configurações do jogo: presets gráficos escaláveis, detecção de hardware,
## controles e persistência em user://settings.cfg.

signal settings_changed

const CONFIG_PATH := "user://settings.cfg"
const PRESET_NAMES := ["Muito baixo", "Baixo", "Médio", "Alto", "Ultra", "Cinematográfico"]

## Cada preset define TODOS os parâmetros. Os presets baixos foram pensados para
## continuar coerentes: neblina, exposição e materiais iguais; muda o custo, não a direção de arte.
const PRESETS := [
	{ # 0 Muito baixo (GPU integrada antiga)
		render_scale = 0.7, shadow_size = 1024, shadow_atlas = 1024, soft_shadows = 0,
		flashlight_shadows = true, street_shadows = false, ssao = false, ssao_quality = 0,
		ssil = false, ssr = false, sdfgi = false, volumetric_fog = false, glow = true,
		msaa = 0, taa = false, fxaa = false, view_distance = 120.0, lod_threshold = 4.0,
		foliage_density = 0.2, prop_density = 0.55, anisotropy = 2, mip_bias = 0.0,
		dust = 0.3, sector_range = 0.75, dof = false, sky_radiance = 32, decals = 0.5,
		volumetric_quality = 0, bounce_light = true,
	},
	{ # 1 Baixo
		render_scale = 0.8, shadow_size = 2048, shadow_atlas = 1024, soft_shadows = 1,
		flashlight_shadows = true, street_shadows = false, ssao = false, ssao_quality = 0,
		ssil = false, ssr = false, sdfgi = false, volumetric_fog = false, glow = true,
		msaa = 0, taa = false, fxaa = true, view_distance = 180.0, lod_threshold = 2.5,
		foliage_density = 0.4, prop_density = 0.75, anisotropy = 2, mip_bias = 0.0,
		dust = 0.5, sector_range = 0.85, dof = false, sky_radiance = 64, decals = 0.75,
		volumetric_quality = 0, bounce_light = true,
	},
	{ # 2 Médio
		render_scale = 0.85, shadow_size = 2048, shadow_atlas = 2048, soft_shadows = 2,
		flashlight_shadows = true, street_shadows = false, ssao = true, ssao_quality = 1,
		ssil = false, ssr = false, sdfgi = false, volumetric_fog = false, glow = true,
		msaa = 0, taa = false, fxaa = true, view_distance = 240.0, lod_threshold = 1.5,
		foliage_density = 0.65, prop_density = 1.0, anisotropy = 2, mip_bias = 0.0,
		dust = 0.75, sector_range = 1.0, dof = false, sky_radiance = 128, decals = 1.0,
		volumetric_quality = 0, bounce_light = true,
	},
	{ # 3 Alto
		render_scale = 1.0, shadow_size = 4096, shadow_atlas = 4096, soft_shadows = 3,
		flashlight_shadows = true, street_shadows = true, ssao = true, ssao_quality = 2,
		ssil = false, ssr = true, sdfgi = false, volumetric_fog = true, glow = true,
		msaa = 0, taa = true, fxaa = false, view_distance = 320.0, lod_threshold = 1.0,
		foliage_density = 0.85, prop_density = 1.0, anisotropy = 3, mip_bias = 0.0,
		dust = 1.0, sector_range = 1.15, dof = false, sky_radiance = 256, decals = 1.0,
		volumetric_quality = 1, bounce_light = true,
	},
	{ # 4 Ultra
		render_scale = 1.0, shadow_size = 4096, shadow_atlas = 4096, soft_shadows = 4,
		flashlight_shadows = true, street_shadows = true, ssao = true, ssao_quality = 3,
		ssil = true, ssr = true, sdfgi = true, volumetric_fog = true, glow = true,
		msaa = 0, taa = true, fxaa = false, view_distance = 450.0, lod_threshold = 0.7,
		foliage_density = 1.0, prop_density = 1.0, anisotropy = 4, mip_bias = 0.0,
		dust = 1.0, sector_range = 1.3, dof = false, sky_radiance = 256, decals = 1.0,
		volumetric_quality = 2, bounce_light = true,
	},
	{ # 5 Cinematográfico
		render_scale = 1.0, shadow_size = 8192, shadow_atlas = 8192, soft_shadows = 5,
		flashlight_shadows = true, street_shadows = true, ssao = true, ssao_quality = 4,
		ssil = true, ssr = true, sdfgi = true, volumetric_fog = true, glow = true,
		msaa = 2, taa = true, fxaa = false, view_distance = 600.0, lod_threshold = 0.4,
		foliage_density = 1.0, prop_density = 1.0, anisotropy = 4, mip_bias = -0.25,
		dust = 1.0, sector_range = 1.5, dof = true, sky_radiance = 512, decals = 1.0,
		volumetric_quality = 3, bounce_light = true,
	},
]

## Rótulos para o menu de personalização manual.
const OPTION_LABELS := {
	render_scale = "Escala de resolução 3D",
	shadow_size = "Resolução das sombras (sol)",
	shadow_atlas = "Resolução das sombras (lanterna/postes)",
	soft_shadows = "Suavidade das sombras",
	street_shadows = "Sombras dos postes",
	ssao = "Oclusão ambiental (SSAO)",
	ssil = "Iluminação indireta (SSIL)",
	ssr = "Reflexos em tela (SSR)",
	sdfgi = "Iluminação global (SDFGI)",
	volumetric_fog = "Névoa volumétrica / feixe da lanterna",
	glow = "Brilho (glow)",
	taa = "Anti-serrilhado temporal (TAA)",
	fxaa = "FXAA",
	view_distance = "Distância de renderização",
	foliage_density = "Densidade de vegetação",
	prop_density = "Densidade de objetos/entulho",
	anisotropy = "Filtragem de texturas",
	mip_bias = "Nitidez das texturas (bias)",
	dust = "Partículas de poeira",
	sector_range = "Alcance de carregamento do mundo",
	decals = "Manchas e decalques",
	dof = "Profundidade de campo",
}

var preset: int = 2
var values: Dictionary = {}
var mouse_sensitivity: float = 0.0022
var fov: float = 78.0
var master_volume: float = 0.9
var lens_effect: bool = true
var head_bob: bool = true
var invert_y: bool = false
var hardware_info: Dictionary = {}
var detected_preset: int = 2
var first_run: bool = true


func _ready() -> void:
	# a build usa o executável de depuração do Godot, que acrescenta "(DEBUG)" ao título da janela
	# (Window.title reacrescenta o sufixo em builds de depuração; o título nativo é definido direto)
	DisplayServer.window_set_title.call_deferred(str(ProjectSettings.get_setting("application/config/name", "Last Explorer")))
	_setup_input()
	# tema da interface (fontes do sistema, botões de texto) para todas as telas
	UIStyle.install(get_tree().root)
	hardware_info = _probe_hardware()
	detected_preset = recommend_preset()
	load_settings()
	if first_run:
		set_preset(detected_preset, false)
	apply()


# ------------------------------------------------------------------ presets

func set_preset(p: int, do_apply: bool = true) -> void:
	preset = clampi(p, 0, PRESETS.size() - 1)
	values = PRESETS[preset].duplicate()
	if do_apply:
		apply()


func set_value(key: String, v) -> void:
	values[key] = v
	preset = -1 # personalizado
	apply()


func get_v(key: String, default = null):
	return values.get(key, default)


func preset_name() -> String:
	return "Personalizado" if preset < 0 else PRESET_NAMES[preset]


# ------------------------------------------------------------------ hardware

func _probe_hardware() -> Dictionary:
	var info := {
		adapter = RenderingServer.get_video_adapter_name(),
		vendor = RenderingServer.get_video_adapter_vendor(),
		api = RenderingServer.get_video_adapter_api_version(),
		type = RenderingServer.get_video_adapter_type(),
		cpu = OS.get_processor_name(),
		cores = OS.get_processor_count(),
		ram_gb = float(OS.get_memory_info().get("physical", 0)) / 1073741824.0,
		renderer = RenderingServer.get_current_rendering_method(),
	}
	return info


## Heurística simples e conservadora. Nunca escolhe "Cinematográfico" sozinho.
func recommend_preset() -> int:
	var n: String = (str(hardware_info.get("adapter", "")) + " " + str(hardware_info.get("vendor", ""))).to_lower()
	var t: int = int(hardware_info.get("type", 0))
	var tier := 2
	if t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or "hd graphics" in n or "uhd graphics" in n:
		tier = 0
		if "iris" in n or "radeon" in n or "780m" in n or "680m" in n:
			tier = 1
	elif "rtx" in n:
		tier = 3
		for hi in ["3070", "3080", "3090", "4070", "4080", "4090", "5070", "5080", "5090"]:
			if hi in n:
				tier = 4
	elif "gtx" in n:
		tier = 2
		for lo in ["750", "760", "950", "960", "1050"]:
			if lo in n:
				tier = 1
	elif "radeon" in n or "amd" in n:
		tier = 2
		for hi in ["rx 6", "rx 7", "rx 9"]:
			if hi in n:
				tier = 3
		for top in ["6800", "6900", "7800", "7900", "9070"]:
			if top in n:
				tier = 4
	elif "arc" in n:
		tier = 3
	if float(hardware_info.get("ram_gb", 16.0)) < 7.5:
		tier = mini(tier, 1)
	if str(hardware_info.get("renderer", "")) != "forward_plus":
		tier = mini(tier, 1)
	return tier


# ------------------------------------------------------------------ aplicar

func apply() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var rs: float = float(values.get("render_scale", 1.0))
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if rs < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = rs
	# resolução reduzida: FSR mais nítido (0 = máximo) para as texturas não ficarem lavadas
	vp.fsr_sharpness = 0.15 if rs < 0.8 else 0.3
	var msaa: int = int(values.get("msaa", 0))
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(msaa, 0, 2)]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if values.get("fxaa", false) else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = bool(values.get("taa", false))
	vp.anisotropic_filtering_level = clampi(int(values.get("anisotropy", 2)), 0, 4) as Viewport.AnisotropicFiltering
	vp.texture_mipmap_bias = float(values.get("mip_bias", 0.0))
	vp.mesh_lod_threshold = float(values.get("lod_threshold", 1.0))
	vp.positional_shadow_atlas_size = int(values.get("shadow_atlas", 2048))
	vp.use_occlusion_culling = true
	RenderingServer.directional_shadow_atlas_set_size(int(values.get("shadow_size", 2048)), true)
	var soft: int = int(values.get("soft_shadows", 2))
	RenderingServer.directional_soft_shadow_filter_set_quality(soft as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft as RenderingServer.ShadowQuality)
	var q: int = clampi(int(values.get("ssao_quality", 1)), 0, 4)
	RenderingServer.environment_set_ssao_quality(q as RenderingServer.EnvironmentSSAOQuality, q < 2, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(clampi(q, 0, 4) as RenderingServer.EnvironmentSSILQuality, q < 3, 0.5, 2, 50.0, 300.0)
	var vq: int = int(values.get("volumetric_quality", 0))
	var vsize: int = [64, 96, 128, 160][clampi(vq, 0, 3)]
	RenderingServer.environment_set_volumetric_fog_volume_size(vsize, vsize)
	RenderingServer.environment_set_volumetric_fog_filter_active(vq >= 1)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32 if vq >= 3 else RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	settings_changed.emit()


# ------------------------------------------------------------------ persistência

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graphics", "preset", preset)
	cf.set_value("graphics", "values", values)
	cf.set_value("game", "mouse_sensitivity", mouse_sensitivity)
	cf.set_value("game", "fov", fov)
	cf.set_value("game", "volume", master_volume)
	cf.set_value("game", "lens_effect", lens_effect)
	cf.set_value("game", "head_bob", head_bob)
	cf.set_value("game", "invert_y", invert_y)
	cf.save(CONFIG_PATH)


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(CONFIG_PATH) != OK:
		first_run = true
		return
	first_run = false
	preset = int(cf.get_value("graphics", "preset", detected_preset))
	var base: Dictionary = PRESETS[clampi(preset if preset >= 0 else detected_preset, 0, PRESETS.size() - 1)].duplicate()
	var saved: Dictionary = cf.get_value("graphics", "values", {})
	for k in saved.keys():
		base[k] = saved[k]
	values = base
	mouse_sensitivity = float(cf.get_value("game", "mouse_sensitivity", mouse_sensitivity))
	fov = float(cf.get_value("game", "fov", fov))
	master_volume = float(cf.get_value("game", "volume", master_volume))
	lens_effect = bool(cf.get_value("game", "lens_effect", lens_effect))
	head_bob = bool(cf.get_value("game", "head_bob", head_bob))
	invert_y = bool(cf.get_value("game", "invert_y", invert_y))


# ------------------------------------------------------------------ controles

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C],
		"interact": [KEY_E], "flashlight": [KEY_F], "camera": [KEY_Q],
		"inventory": [KEY_TAB, KEY_I], "journal": [KEY_J], "pause": [KEY_ESCAPE],
		"reload": [KEY_R], "quicksave": [KEY_F5], "quickload": [KEY_F9], "screenshot_ui": [KEY_F12],
	}
	for action in keys.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mouse := {"interact": MOUSE_BUTTON_LEFT, "camera": MOUSE_BUTTON_RIGHT,
		"beam_wider": MOUSE_BUTTON_WHEEL_DOWN, "beam_narrower": MOUSE_BUTTON_WHEEL_UP}
	for action in mouse.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse[action]
		InputMap.action_add_event(action, mb)
