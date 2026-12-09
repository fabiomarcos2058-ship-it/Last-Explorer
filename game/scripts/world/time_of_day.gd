class_name TimeOfDay
extends Node3D
## Ambiente externo por horário: sol/lua com sombras, céu procedural, neblina, exposição.
## Interiores NÃO são escurecidos por filtro: eles recebem apenas a luz que entra
## pelas aberturas (sombras do sol/lua) + ambiente próprio das zonas (ver Sector.add_zone).

# elev/az em graus; sun = DirectionalLight principal (sol ou lua)
const PRESETS := [
	{ # manhã
		elev = 16.0, az = 105.0, sun_color = Color(1.0, 0.86, 0.7), sun_energy = 1.7, is_sun = true,
		top = Color(0.28, 0.43, 0.66), horizon = Color(0.78, 0.72, 0.66), ground = Color(0.24, 0.22, 0.2),
		clouds = Color(0.82, 0.8, 0.79), cover = 0.48, glow = Color(0.08, 0.05, 0.02),
		ambient = 0.55, fog = Color(0.6, 0.62, 0.64), fog_density = 0.0035, vfog = 0.006,
		exposure = 1.0, stars = 0.0, moon = 0.0, streetlights = false,
	},
	{ # meio-dia
		elev = 64.0, az = 175.0, sun_color = Color(1.0, 0.97, 0.92), sun_energy = 2.3, is_sun = true,
		top = Color(0.24, 0.4, 0.68), horizon = Color(0.7, 0.75, 0.8), ground = Color(0.25, 0.24, 0.22),
		clouds = Color(0.92, 0.92, 0.93), cover = 0.52, glow = Color(0, 0, 0),
		ambient = 0.6, fog = Color(0.68, 0.72, 0.77), fog_density = 0.0025, vfog = 0.004,
		exposure = 0.85, stars = 0.0, moon = 0.0, streetlights = false,
	},
	{ # tarde
		elev = 33.0, az = 245.0, sun_color = Color(1.0, 0.9, 0.78), sun_energy = 2.0, is_sun = true,
		top = Color(0.26, 0.41, 0.66), horizon = Color(0.76, 0.74, 0.72), ground = Color(0.25, 0.23, 0.2),
		clouds = Color(0.88, 0.86, 0.84), cover = 0.55, glow = Color(0.04, 0.02, 0.0),
		ambient = 0.55, fog = Color(0.66, 0.66, 0.66), fog_density = 0.003, vfog = 0.005,
		exposure = 0.9, stars = 0.0, moon = 0.0, streetlights = false,
	},
	{ # entardecer
		elev = 3.5, az = 285.0, sun_color = Color(1.0, 0.48, 0.24), sun_energy = 1.2, is_sun = true,
		top = Color(0.13, 0.17, 0.32), horizon = Color(0.95, 0.5, 0.28), ground = Color(0.1, 0.08, 0.07),
		clouds = Color(0.52, 0.3, 0.27), cover = 0.5, glow = Color(0.25, 0.08, 0.02),
		ambient = 0.45, fog = Color(0.42, 0.3, 0.27), fog_density = 0.005, vfog = 0.008,
		exposure = 1.25, stars = 0.05, moon = 0.0, streetlights = true,
	},
	{ # noite
		elev = 38.0, az = 140.0, sun_color = Color(0.55, 0.65, 0.95), sun_energy = 0.03, is_sun = false,
		top = Color(0.003, 0.005, 0.012), horizon = Color(0.025, 0.024, 0.03), ground = Color(0.01, 0.01, 0.01),
		clouds = Color(0.045, 0.035, 0.03), cover = 0.5, glow = Color(0.06, 0.035, 0.015),
		ambient = 0.12, fog = Color(0.018, 0.018, 0.022), fog_density = 0.008, vfog = 0.014,
		exposure = 1.0, stars = 0.7, moon = 1.0, streetlights = true,
	},
	{ # madrugada
		elev = 16.0, az = 250.0, sun_color = Color(0.5, 0.6, 0.9), sun_energy = 0.02, is_sun = false,
		top = Color(0.002, 0.003, 0.008), horizon = Color(0.014, 0.016, 0.024), ground = Color(0.006, 0.006, 0.007),
		clouds = Color(0.03, 0.026, 0.026), cover = 0.42, glow = Color(0.035, 0.022, 0.012),
		ambient = 0.09, fog = Color(0.014, 0.015, 0.02), fog_density = 0.013, vfog = 0.02,
		exposure = 0.95, stars = 1.0, moon = 0.8, streetlights = true,
	},
]

const DAYLIGHT := [0.8, 1.0, 0.9, 0.35, 0.02, 0.0]

var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var cam_attr: CameraAttributesPractical
var p: Dictionary
## Multiplicador da luz ambiente do céu: dentro de uma zona interior o céu não ilumina o ambiente todo
## (sem isso o piso de um galpão fechado recebia a luz azulada do céu inteiro).
var interior_target := 1.0
var interior_mul := 1.0
var fog_base := 0.003


static func daylight_for(index: int) -> float:
	return DAYLIGHT[clampi(index, 0, DAYLIGHT.size() - 1)]


static func streetlights_on(index: int) -> bool:
	return PRESETS[clampi(index, 0, PRESETS.size() - 1)].streetlights


func _ready() -> void:
	p = PRESETS[clampi(GameState.time_index, 0, PRESETS.size() - 1)]
	_build()
	apply_settings()
	Settings.settings_changed.connect(apply_settings)


func _build() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("top_color", p.top)
	sky_mat.set_shader_parameter("horizon_color", p.horizon)
	sky_mat.set_shader_parameter("ground_color", p.ground)
	sky_mat.set_shader_parameter("cloud_color", p.clouds)
	sky_mat.set_shader_parameter("cloud_cover", p.cover)
	sky_mat.set_shader_parameter("glow_color", p.glow)
	sky_mat.set_shader_parameter("stars", p.stars)
	sky_mat.set_shader_parameter("moon_energy", p.moon)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = p.ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = p.exposure
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = p.fog
	env.fog_density = p.fog_density
	env.fog_sky_affect = 0.55
	env.fog_aerial_perspective = 0.35
	env.volumetric_fog_density = p.vfog
	env.volumetric_fog_albedo = Color(0.85, 0.85, 0.85)
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.4
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.15
	env.volumetric_fog_anisotropy = 0.45
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.9
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_energy = 0.9
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_read_sky_light = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.86
	env.adjustment_contrast = 1.05
	world_env = WorldEnvironment.new()
	world_env.environment = env
	cam_attr = CameraAttributesPractical.new()
	cam_attr.auto_exposure_enabled = true
	cam_attr.auto_exposure_scale = 0.32
	cam_attr.auto_exposure_speed = 0.6
	cam_attr.auto_exposure_min_sensitivity = 90.0
	# à noite o olho não clareia o escuro: limite baixo de sensibilidade (antes a noite ficava clara demais)
	cam_attr.auto_exposure_max_sensitivity = 170.0 if p.is_sun else 105.0
	cam_attr.dof_blur_far_distance = 70.0
	cam_attr.dof_blur_far_transition = 50.0
	cam_attr.dof_blur_amount = 0.04
	world_env.camera_attributes = cam_attr
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.name = "Sun" if p.is_sun else "Moon"
	sun.light_color = p.sun_color
	sun.light_energy = p.sun_energy
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.5 if p.is_sun else 0.3
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY if p.is_sun else DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.light_volumetric_fog_energy = 1.0 if p.is_sun else 0.6
	var dir := _dir_from(p.elev, p.az)
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	add_child(sun)
	if not p.is_sun:
		sky_mat.set_shader_parameter("moon_dir", dir)


## Direção PARA o astro (elevação e azimute em graus, azimute 0 = norte (-Z), 90 = leste (+X)).
## window_factor: 0 = sem aberturas (porão), 1 = muito aberto. -1 = exterior.
func set_interior(window_factor: float) -> void:
	interior_target = 1.0 if window_factor < 0.0 else lerpf(0.07, 0.6, clampf(window_factor, 0.0, 1.0))


func _process(delta: float) -> void:
	if env == null or is_equal_approx(interior_mul, interior_target):
		return
	interior_mul = move_toward(interior_mul, interior_target, delta * 1.2)
	env.ambient_light_energy = p.ambient * interior_mul
	env.fog_density = fog_base * lerpf(0.08, 1.0, interior_mul)


func _dir_from(elev: float, az: float) -> Vector3:
	var e := deg_to_rad(elev)
	var a := deg_to_rad(az)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)).normalized()


func apply_settings() -> void:
	if env == null:
		return
	env.ssao_enabled = Settings.get_v("ssao", false)
	env.ssil_enabled = Settings.get_v("ssil", false)
	env.ssr_enabled = Settings.get_v("ssr", false)
	env.sdfgi_enabled = Settings.get_v("sdfgi", false)
	env.volumetric_fog_enabled = Settings.get_v("volumetric_fog", false)
	env.glow_enabled = Settings.get_v("glow", true)
	# sem névoa volumétrica, a neblina exponencial compensa um pouco
	fog_base = p.fog_density * (1.0 if env.volumetric_fog_enabled else 1.15)
	env.fog_density = fog_base * lerpf(0.08, 1.0, interior_mul)
	cam_attr.dof_blur_far_enabled = Settings.get_v("dof", false)
	sun.shadow_enabled = true
	var vd: float = Settings.get_v("view_distance", 240.0)
	sun.directional_shadow_max_distance = clampf(vd * 0.4, 50.0, 160.0)
	if world_env.environment.sky:
		world_env.environment.sky.radiance_size = _radiance_enum(int(Settings.get_v("sky_radiance", 128)))


func _radiance_enum(px: int) -> Sky.RadianceSize:
	match px:
		32: return Sky.RADIANCE_SIZE_32
		64: return Sky.RADIANCE_SIZE_64
		128: return Sky.RADIANCE_SIZE_128
		256: return Sky.RADIANCE_SIZE_256
		512: return Sky.RADIANCE_SIZE_512
	return Sky.RADIANCE_SIZE_128
