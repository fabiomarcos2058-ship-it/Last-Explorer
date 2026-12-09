class_name Player
extends CharacterBody3D
## Jogador em primeira pessoa: andar, correr, pular, agachar, balanço de câmera,
## passos por superfície, lanterna com alcance ajustável, câmera fotográfica e interação.

signal prompt_changed(text: String)
signal zone_changed(zone_name: String, ambience: String, interior: bool)
signal photo_taken(tex: Texture2D)
## true quando a última foto capturou uma aparição (o HUD mostra a miniatura maior e por mais tempo)
var last_photo_anomaly := false

const WALK := 2.3
const RUN := 4.6
const CROUCH := 1.2
const JUMP := 4.0
const STAND_H := 1.72
const CROUCH_H := 1.0
const EYE := 1.6
const EYE_CROUCH := 0.88

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var head: Node3D
var cam: Camera3D
var flashlight: SpotLight3D
var bounce: OmniLight3D
var cam_flash: OmniLight3D
var ray: RayCast3D
var ground_ray: RayCast3D
var shape: CollisionShape3D
var capsule: CapsuleShape3D
var step_player: AudioStreamPlayer3D
var sfx: AudioStreamPlayer
var ceiling_cast: ShapeCast3D
var dust: GPUParticles3D

var yaw := 0.0
var pitch := 0.0
var crouching := false
var bob_t := 0.0
var step_dist := 0.0
var flashlight_on := false
## Pilhas: duram ~10 min ligadas. Abaixo de 25% o feixe enfraquece; abaixo de 10% falha. R troca.
const BATTERY_LIFE := 600.0
var _beam_energy := 4.0
var _reloading := false
var _low_flicker_t := 0.0
var _dead_time := 0.0
var beam_focus := 0.5          # 0 = aberto/curto, 1 = focado/longo
var camera_raised := false
var cam_fov_current := 78.0
var focus_target: Node = null
var zones: Array = []
var current_zone_name := ""
var controls_enabled := true
var _flash_lag := Basis()
var _flicker_time := 0.0
var _land_speed := 0.0
var _sounds: Dictionary = {}


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35
	safe_margin = 0.02
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = STAND_H
	shape = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = STAND_H * 0.5
	add_child(shape)

	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	cam = Camera3D.new()
	cam.current = true
	cam.near = 0.05
	cam.fov = Settings.fov
	head.add_child(cam)

	# Lanterna: cone com cookie de refletor, sombras e queda gradual
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.94, 0.84)
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.04
	flashlight.shadow_normal_bias = 1.0
	flashlight.spot_attenuation = 1.15
	flashlight.spot_angle_attenuation = 1.2
	flashlight.light_projector = Mats.tex("res://assets/textures/generated/flashlight_cookie.png")
	flashlight.light_volumetric_fog_energy = 1.4
	flashlight.light_size = 0.03
	flashlight.position = Vector3(0.12, -0.12, 0.0)
	flashlight.visible = false
	cam.add_child(flashlight)
	# luz de rebatimento falsa (GI barata) no ponto iluminado
	bounce = OmniLight3D.new()
	bounce.light_color = Color(1.0, 0.92, 0.82)
	bounce.omni_range = 4.5
	bounce.omni_attenuation = 1.6
	bounce.light_energy = 0.0
	bounce.shadow_enabled = false
	bounce.light_specular = 0.0
	bounce.light_volumetric_fog_energy = 0.0
	add_child(bounce)
	bounce.top_level = true
	cam_flash = OmniLight3D.new()
	cam_flash.omni_range = 14.0
	cam_flash.light_energy = 0.0
	cam_flash.light_color = Color(0.92, 0.96, 1.0)
	cam_flash.shadow_enabled = true
	cam.add_child(cam_flash)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.3)
	ray.collision_mask = 1 | 4
	ray.collide_with_areas = true
	ray.add_exception(self)
	cam.add_child(ray)
	ground_ray = RayCast3D.new()
	ground_ray.position.y = 0.3
	ground_ray.target_position = Vector3(0, -0.8, 0)
	ground_ray.add_exception(self)
	add_child(ground_ray)
	ceiling_cast = ShapeCast3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.28
	ceiling_cast.shape = sph
	ceiling_cast.position.y = CROUCH_H
	ceiling_cast.target_position = Vector3(0, STAND_H - CROUCH_H, 0)
	ceiling_cast.add_exception(self)
	add_child(ceiling_cast)

	step_player = AudioStreamPlayer3D.new()
	step_player.unit_size = 4.0
	step_player.max_db = -4.0
	add_child(step_player)
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	_build_dust()

	cam_fov_current = Settings.fov
	_apply_beam()
	Settings.settings_changed.connect(_on_settings)
	_on_settings()


func _build_dust() -> void:
	dust = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(4, 2, 4)
	pm.gravity = Vector3(0, -0.01, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.03
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Mats.tex("res://assets/textures/generated/dust_particle.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.9, 0.85, 0.78, 0.55)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = 1.0
	q.material = m
	dust.draw_pass_1 = q
	dust.lifetime = 10.0
	dust.preprocess = 10.0
	dust.local_coords = false
	dust.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 6, 12))
	dust.position.y = 1.3
	dust.emitting = false
	add_child(dust)


func _on_settings() -> void:
	cam.fov = Settings.fov
	cam_fov_current = Settings.fov
	cam.far = float(Settings.get_v("view_distance", 240.0))
	flashlight.shadow_enabled = bool(Settings.get_v("flashlight_shadows", true))
	var amount := int(400 * float(Settings.get_v("dust", 0.5)))
	dust.amount = maxi(amount, 16)


# ================================================================== entrada

## Olhar com o mouse em _input (antes da interface): Controls de tela cheia (HUD, efeito de lente)
## consumiam o movimento do mouse e _unhandled_input nunca o recebia.
func _input(event: InputEvent) -> void:
	if not controls_enabled or get_tree().paused:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		var s := Settings.mouse_sensitivity * (0.6 if camera_raised else 1.0)
		yaw -= event.relative.x * s
		pitch -= event.relative.y * s * (-1.0 if Settings.invert_y else 1.0)
		pitch = clampf(pitch, deg_to_rad(-88), deg_to_rad(88))
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# clicou na janela com o cursor solto (ex.: depois de alt+tab): recaptura sem interagir
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and controls_enabled and is_inside_tree() and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion:
		return
	elif event.is_action_pressed("flashlight"):
		toggle_flashlight()
	elif event.is_action_pressed("reload"):
		reload_batteries()
	elif event.is_action_pressed("beam_narrower"):
		beam_focus = clampf(beam_focus + 0.1, 0.0, 1.0)
		_apply_beam()
	elif event.is_action_pressed("beam_wider"):
		beam_focus = clampf(beam_focus - 0.1, 0.0, 1.0)
		_apply_beam()
	elif event.is_action_pressed("camera"):
		camera_raised = not camera_raised
		_play_sfx("res://assets/audio/sfx/flashlight_click.wav", -14.0)
	elif event.is_action_pressed("interact"):
		if camera_raised:
			take_photo()
		else:
			_try_interact()


func toggle_flashlight() -> void:
	if _reloading:
		return
	_play_sfx("res://assets/audio/sfx/flashlight_click.wav", -8.0)
	if not flashlight_on and GameState.battery <= 0.0:
		GameState.notify.emit("A lanterna não acende: pilhas descarregadas. [R] trocar" if GameState.spare_batteries > 0 else "A lanterna não acende: pilhas descarregadas e nenhuma reserva.")
		return
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on


func reload_batteries() -> void:
	if _reloading:
		return
	if GameState.spare_batteries <= 0:
		GameState.notify.emit("Sem pilhas reserva. Procure pelo caminho.")
		return
	if GameState.battery > 0.9:
		GameState.notify.emit("As pilhas ainda estão boas.")
		return
	_reloading = true
	var was_on := flashlight_on
	flashlight_on = false
	flashlight.visible = false
	_play_sfx("res://assets/audio/sfx/drawer_open.wav", -16.0)
	await get_tree().create_timer(1.2).timeout
	_play_sfx("res://assets/audio/sfx/pickup.wav", -12.0)
	await get_tree().create_timer(0.6).timeout
	GameState.spare_batteries -= 1
	GameState.battery = 1.0
	_reloading = false
	flashlight_on = was_on or GameState.is_dark_time()
	flashlight.visible = flashlight_on
	_play_sfx("res://assets/audio/sfx/flashlight_click.wav", -8.0)
	GameState.notify.emit("Pilhas novas (%d de reserva)." % GameState.spare_batteries)


func _apply_beam() -> void:
	# feixe aberto = curto e difuso; focado = longo e estreito. Energia total aproximadamente constante.
	flashlight.spot_angle = lerpf(38.0, 17.0, beam_focus)
	flashlight.spot_range = lerpf(13.0, 30.0, beam_focus)
	_beam_energy = lerpf(2.6, 5.5, beam_focus)


# ================================================================== física

func _physics_process(delta: float) -> void:
	rotation.y = yaw
	head.rotation.x = pitch
	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wants_crouch := controls_enabled and Input.is_action_pressed("crouch")
	if wants_crouch != crouching:
		if wants_crouch or not ceiling_cast.is_colliding():
			crouching = wants_crouch
	var target_h := CROUCH_H if crouching else STAND_H
	capsule.height = move_toward(capsule.height, target_h, delta * 4.0)
	shape.position.y = capsule.height * 0.5
	var eye_target := EYE_CROUCH if crouching else EYE

	# Shift com a câmera erguida: abaixa a câmera e corre (antes o Shift simplesmente não fazia nada)
	if camera_raised and controls_enabled and Input.is_action_just_pressed("sprint"):
		camera_raised = false
	var running := controls_enabled and Input.is_action_pressed("sprint") and not crouching and input.y < 0.1 and not camera_raised
	var speed := CROUCH if crouching else (RUN * _hunger_mul() if running else WALK)
	if camera_raised:
		speed = minf(speed, 1.4)
	var wish := (transform.basis * Vector3(input.x, 0, input.y))
	wish.y = 0
	wish = wish.normalized() * speed * minf(input.length(), 1.0)

	if is_on_floor():
		var accel := 10.0 if wish.length() > 0.1 else 12.0
		velocity.x = lerpf(velocity.x, wish.x, clampf(accel * delta, 0, 1))
		velocity.z = lerpf(velocity.z, wish.z, clampf(accel * delta, 0, 1))
		if controls_enabled and Input.is_action_just_pressed("jump") and not crouching:
			velocity.y = JUMP
	else:
		velocity.y -= gravity * delta
		velocity.x = lerpf(velocity.x, wish.x, clampf(2.0 * delta, 0, 1))
		velocity.z = lerpf(velocity.z, wish.z, clampf(2.0 * delta, 0, 1))
		_land_speed = minf(_land_speed, velocity.y)

	var was_air := not is_on_floor()
	move_and_slide()
	if was_air and is_on_floor() and _land_speed < -3.0:
		_play_step(true)
	if is_on_floor():
		_land_speed = 0.0

	# balanço de câmera e passos
	var hv := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hv > 0.3:
		bob_t += delta * hv * 2.1
		step_dist += hv * delta
		var stride := 0.62 if not running else 0.85
		if crouching:
			stride = 0.5
		if step_dist > stride:
			step_dist = 0.0
			_play_step(false)
	else:
		bob_t = lerpf(bob_t, round(bob_t / PI) * PI, delta * 3.0)
	var bob_amt := 0.0 if not Settings.head_bob else (0.045 if running else 0.025) * minf(hv / 2.0, 1.0)
	head.position.y = lerpf(head.position.y, eye_target, delta * 8.0) + sin(bob_t * 2.0) * bob_amt * 0.5
	head.position.x = cos(bob_t) * bob_amt * 0.6
	cam.rotation.z = lerpf(cam.rotation.z, -input.x * 0.012 + sin(bob_t) * bob_amt * 0.05, delta * 6.0)

	# zoom da câmera fotográfica
	var target_fov := (Settings.fov * 0.62) if camera_raised else Settings.fov
	cam_fov_current = lerpf(cam_fov_current, target_fov, delta * 8.0)
	cam.fov = cam_fov_current

	_update_flashlight(delta)
	_update_focus()
	dust.emitting = is_interior() and float(Settings.get_v("dust", 0.5)) > 0.0


func _update_flashlight(delta: float) -> void:
	# a lanterna acompanha a mira com leve atraso (mão humana)
	var target := cam.global_transform.basis
	_flash_lag = _flash_lag.slerp(target, clampf(delta * 14.0, 0, 1)) if _flash_lag != Basis() else target
	flashlight.global_transform.basis = _flash_lag.orthonormalized()
	# pilhas: descarga, feixe mais fraco e amarelado no fim, falhas e apagão
	if flashlight_on:
		GameState.battery = maxf(GameState.battery - delta / BATTERY_LIFE, 0.0)
		var b := GameState.battery
		var strength := 1.0 if b > 0.25 else lerpf(0.3, 1.0, b / 0.25)
		flashlight.light_energy = _beam_energy * strength
		flashlight.light_color = Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.7, 0.4), clampf(1.0 - b / 0.25, 0.0, 1.0))
		if b < 0.1:
			_low_flicker_t -= delta
			if _low_flicker_t <= 0.0:
				_low_flicker_t = randf_range(1.5, 6.0) * (b / 0.1 + 0.3)
				_flicker_time = randf_range(0.15, 0.6)
		if b <= 0.0:
			flashlight_on = false
			flashlight.visible = false
			_play_sfx("res://assets/audio/sfx/flashlight_click.wav", -14.0)
			GameState.notify.emit("A lanterna apagou. [R] trocar pilhas" if GameState.spare_batteries > 0 else "A lanterna apagou. Sem pilhas reserva.")
		elif b < 0.25 and b + delta / BATTERY_LIFE >= 0.25:
			GameState.notify.emit("A lanterna está enfraquecendo.")
	if _dead_time > 0.0:
		_dead_time -= delta
		flashlight.visible = false
		if _dead_time <= 0.0:
			flashlight.visible = flashlight_on
	elif _flicker_time > 0.0:
		_flicker_time -= delta
		flashlight.visible = flashlight_on and randf() > 0.35
		if _flicker_time <= 0.0:
			flashlight.visible = flashlight_on
	# rebatimento: posiciona luz fraca no ponto atingido pelo feixe
	if flashlight_on and flashlight.visible and Settings.get_v("bounce_light", true):
		var space := get_world_3d().direct_space_state
		var from := flashlight.global_position
		var to := from - flashlight.global_transform.basis.z * flashlight.spot_range
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit:
			var dist := from.distance_to(hit.position)
			var k := clampf(1.0 - dist / flashlight.spot_range, 0.0, 1.0)
			bounce.global_position = hit.position + (hit.normal as Vector3) * 0.5
			bounce.light_energy = lerpf(bounce.light_energy, 0.22 * k * flashlight.light_energy / 4.0, clampf(delta * 10.0, 0, 1))
		else:
			bounce.light_energy = lerpf(bounce.light_energy, 0.0, clampf(delta * 10.0, 0, 1))
	else:
		bounce.light_energy = 0.0
	cam_flash.light_energy = move_toward(cam_flash.light_energy, 0.0, delta * 60.0)


## Saiu de casa sem comer: depois de 15 minutos explorando, corre menos (e avisa uma vez).
func _hunger_mul() -> float:
	if not GameState.flags.get("prologo_ok", false) or GameState.flags.get("fed", false) or GameState.playtime < 900.0:
		return 1.0
	if not GameState.flags.get("hunger_warned", false):
		GameState.flags["hunger_warned"] = true
		GameState.notify.emit("O estômago ronca. Devia ter comido antes de sair: correr cansa mais.")
	return 0.8


func flicker(duration: float) -> void:
	_flicker_time = duration


## Apaga o feixe por alguns segundos (falha "sobrenatural"; não gasta pilha e não desliga o botão).
func kill_light(duration: float) -> void:
	_dead_time = maxf(_dead_time, duration)


# ================================================================== interação

func _update_focus() -> void:
	var target: Node = null
	if ray.is_colliding() and not camera_raised:
		var c: Object = ray.get_collider()
		var n: Node = c as Node
		while n:
			if n.has_method("interact"):
				target = n
				break
			n = n.get_parent()
	if target != focus_target:
		focus_target = target
	var txt := ""
	if focus_target and focus_target.has_method("get_prompt"):
		txt = focus_target.get_prompt()
	prompt_changed.emit(txt)


func _try_interact() -> void:
	if focus_target and focus_target.has_method("interact"):
		focus_target.interact(self)


# ================================================================== foto

func take_photo() -> void:
	var targets := _targets_in_frame()
	var final_shot := false
	for m in targets:
		if str(m.get_meta("id")) == Pauta.FINAL:
			final_shot = true
	# aparição que só existe nos quadros capturados pela câmera (na foto final, sempre)
	var ghost: Node3D = Horror.photo_apparition(self, final_shot)
	cam_flash.light_energy = 9.0
	_play_sfx("res://assets/audio/sfx/camera_shutter.wav", -6.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if is_instance_valid(ghost):
		ghost.queue_free()
	last_photo_anomaly = ghost != null
	DirAccess.make_dir_recursive_absolute("user://photos")
	GameState.photos += 1
	var path := "user://photos/foto_%04d_%s.png" % [GameState.photos, Time.get_datetime_string_from_system().replace(":", "-")]
	img.save_png(path)
	photo_taken.emit(ImageTexture.create_from_image(img))
	for m in targets:
		GameState.discover("foto_" + str(m.get_meta("id")), str(m.get_meta("title")), str(m.get_meta("text")), "Fotografia")
	Horror.on_photo(self)
	if ghost != null:
		Horror.after_photo_apparition(self, final_shot)


## Alvos fotográficos enquadrados agora: no campo de visão, a menos de 25 m, sem nada na frente
## e perto do centro do quadro. O alvo final da pauta só conta depois de liberado.
func _targets_in_frame() -> Array:
	var out := []
	var center := get_viewport().get_visible_rect().size * 0.5
	for m in get_tree().get_nodes_in_group("photo_target"):
		if m.get_meta("pauta_final", false) and not GameState.pauta_final_unlocked():
			continue
		var p: Vector3 = (m as Node3D).global_position
		if cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 25.0 and _clear_line(p):
			var sp := cam.unproject_position(p)
			if sp.distance_to(center) < get_viewport().get_visible_rect().size.y * 0.35:
				out.append(m)
	return out


func _clear_line(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.6


# ================================================================== zonas / sons

func is_interior() -> bool:
	return not zones.is_empty()


func enter_zone(area: Area3D) -> void:
	if not zones.has(area):
		zones.append(area)
	_zone_update()
	var did: String = area.get_meta("discover_id", "")
	if did != "":
		GameState.discover(did, str(area.get_meta("zone_name")), str(area.get_meta("discover_text", "")), "Local")


func exit_zone(area: Area3D) -> void:
	zones.erase(area)
	_zone_update()


func _zone_update() -> void:
	zones = zones.filter(func(z): return is_instance_valid(z))
	if zones.is_empty():
		current_zone_name = ""
		zone_changed.emit("", "exterior", false)
	else:
		var z: Area3D = zones[-1]
		current_zone_name = str(z.get_meta("zone_name"))
		zone_changed.emit(current_zone_name, str(z.get_meta("ambience")), true)


func _surface() -> String:
	if ground_ray.is_colliding():
		var c := ground_ray.get_collider()
		if c and c.has_meta("surface"):
			return str(c.get_meta("surface"))
		var n: Node = c as Node
		while n:
			if n.has_meta("surface"):
				return str(n.get_meta("surface"))
			n = n.get_parent()
	return "concrete"


func _play_step(land: bool) -> void:
	var s := _surface()
	if s == "carpet":
		s = "grass"
	if s == "tile":
		s = "concrete"
	if not s in ["concrete", "wood", "debris", "grass", "metal", "gravel"]:
		s = "concrete"
	if s == "concrete" and is_interior() and randf() < 0.35:
		s = "debris"
	var path := "res://assets/audio/footsteps/%s_%d.wav" % [s, randi() % 4]
	step_player.stream = _load_sound(path)
	step_player.pitch_scale = randf_range(0.9, 1.1)
	step_player.volume_db = (-6.0 if land else -14.0) - (6.0 if crouching else 0.0)
	step_player.play()


func _play_sfx(path: String, db: float) -> void:
	sfx.stream = _load_sound(path)
	sfx.volume_db = db
	sfx.play()


func _load_sound(path: String) -> AudioStream:
	if not _sounds.has(path):
		_sounds[path] = load(path)
	return _sounds[path]
