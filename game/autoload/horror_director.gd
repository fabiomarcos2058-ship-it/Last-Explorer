extends Node
## Diretor de terror psicológico.
## Princípios: eventos RAROS, discretos, nunca diante dos olhos do jogador (exceto silhuetas fugazes),
## dependentes de contexto (interior, escuridão, tempo sem eventos). O jogador pode explorar
## por muito tempo sem perceber nada.

const MIN_COOLDOWN := 150.0     # segundos mínimos entre eventos
const TICK := 12.0              # avalia a cada N segundos

var enabled := true
var tension := 0.0              # cresce dentro de construções escuras
var cooldown := 90.0
var _tick := 0.0
var _rng := RandomNumberGenerator.new()
var _audio_pool: Array = []
var _figure: Node3D
var _figure_seen_t := 0.0
var _figure_life := 0.0
var _figure_registered := false
var events_log: Array = []
var _ghost_cd := 0.0
var _last_scare := -9999.0
var _approach: Node3D            # silhueta que se aproxima quando o jogador não olha
var _approach_t := 0.0
var _approach_steps := 0
var _heart: AudioStreamPlayer
var _heart_t := 0.0
var _dark_photos := 0


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_PAUSABLE


func reset() -> void:
	tension = 0.0
	cooldown = 90.0
	_tick = 0.0
	if is_instance_valid(_figure):
		_figure.queue_free()
	_figure = null
	if is_instance_valid(_approach):
		_approach.queue_free()
	_approach = null
	_last_scare = -9999.0
	_heart_t = 0.0


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _process(delta: float) -> void:
	var p := _player()
	if p == null or not enabled:
		return
	_update_figure(delta, p)
	_ghost_cd -= delta
	cooldown -= delta
	_update_approach(delta, p)
	_update_heartbeat(delta, p)
	var dark := GameState.is_dark_time()
	var st := stage()
	if p.is_interior():
		tension += delta * (1.6 if dark else 1.0) * (1.3 if not p.flashlight_on else 1.0) * (1.0 + st * 0.5)
	else:
		tension = maxf(0.0, tension - delta * 0.3)
	_tick += delta
	if _tick < TICK:
		return
	_tick = 0.0
	if cooldown > 0.0:
		return
	# chance por avaliação: ~0 no início; o teto sobe conforme a exploração avança (estágios)
	var chance := clampf(tension / 2400.0, 0.0, [0.10, 0.14, 0.2, 0.28][st])
	if not p.is_interior():
		chance *= 0.25 if dark else 0.05
	if _rng.randf() < chance:
		_trigger(p)


func _trigger(p: Player) -> void:
	var options := []
	var weights := []
	var add := func(n: String, w: float):
		options.append(n)
		weights.append(w)
	var st := stage()
	var dark := GameState.is_dark_time()
	add.call("distant_sound", [4.0, 3.0, 1.5, 1.0][st])
	if p.is_interior():
		add.call("door_change", 3.0)
		add.call("object_moved", 2.0)
		add.call("footsteps_above", 1.6)
		add.call("whisper", 0.6 + st * 0.3)
		add.call("flicker", 1.2)
		add.call("swap_room", 1.0)
		add.call("figure", 1.0 if dark else 0.4)
		if st >= 1:
			add.call("knock_close", 1.4)
		if st >= 2:
			add.call("steps_behind", 1.8)
			add.call("close_slam", 1.4)
			add.call("lights_out", 1.6 if p.flashlight_on else 0.0)
			add.call("figure_approach", 1.5)
		if st >= 3 and GameState.playtime - _last_scare > 420.0:
			add.call("jumpscare", 1.2 if p.flashlight_on else 0.0)
	else:
		add.call("figure", 0.5 if dark else 0.0)
		if st >= 1 and (p.global_position.x > 140.0):
			add.call("train_whistle", 1.0)
		if st >= 2:
			add.call("steps_behind", 0.8)
			add.call("figure_approach", 0.8 if dark else 0.0)
	var total := 0.0
	for w in weights:
		total += w
	var r := _rng.randf() * total
	var chosen: String = options[0]
	for i in options.size():
		r -= weights[i]
		if r <= 0.0:
			chosen = options[i]
			break
	var ok: bool = call("_ev_" + chosen, p)
	if ok:
		cooldown = [MIN_COOLDOWN, 110.0, 70.0, 45.0][st] + _rng.randf_range(0.0, [240.0, 180.0, 120.0, 80.0][st])
		tension *= 0.35
		events_log.append({ev = chosen, t = GameState.playtime})
		GameState.flags["events"] = int(GameState.flags.get("events", 0)) + 1


# ======================================================================= utilitários

func is_seen(p: Player, pos: Vector3, margin: float = 0.0) -> bool:
	if not p.cam.is_position_in_frustum(pos):
		return false
	var q := PhysicsRayQueryParameters3D.create(p.cam.global_position, pos, 1)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(pos) < 0.5 + margin


func play_at(path: String, pos: Vector3, db: float = -6.0, unit: float = 6.0, pitch: float = 1.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = load(path)
	s.volume_db = db
	s.unit_size = unit
	s.pitch_scale = pitch
	s.max_distance = 60.0
	s.attenuation_filter_cutoff_hz = 2500.0
	get_tree().current_scene.add_child(s)
	s.global_position = pos
	s.play()
	s.finished.connect(s.queue_free)


func _anomalies(kind: String, p: Player, dmin: float, dmax: float) -> Array:
	var out := []
	for m in get_tree().get_nodes_in_group("anomaly"):
		if str(m.get_meta("kind", "")) != kind:
			continue
		var d := (m as Node3D).global_position.distance_to(p.global_position)
		if d >= dmin and d <= dmax:
			out.append(m)
	return out


# ======================================================================= eventos

func _ev_distant_sound(p: Player) -> bool:
	var sounds := ["knock_distant", "metal_bang_distant", "door_slam_distant", "door_creak_slow"]
	var s: String = sounds[_rng.randi() % sounds.size()]
	var ang := _rng.randf() * TAU
	var dist := _rng.randf_range(12.0, 26.0)
	var pos := p.global_position + Vector3(cos(ang) * dist, _rng.randf_range(-3.0, 4.0), sin(ang) * dist)
	play_at("res://assets/audio/horror/%s.wav" % s, pos, -4.0, 8.0, _rng.randf_range(0.85, 1.05))
	return true


func _ev_footsteps_above(p: Player) -> bool:
	var pos := p.global_position + Vector3(_rng.randf_range(-4, 4), 3.6, _rng.randf_range(-4, 4))
	play_at("res://assets/audio/horror/footsteps_above.wav", pos, -2.0, 8.0)
	return true


func _ev_whisper(p: Player) -> bool:
	var back := p.global_transform.basis.z
	play_at("res://assets/audio/horror/whisper.wav", p.cam.global_position + back * 1.6 + Vector3(0, 0.1, 0), -16.0, 2.0, _rng.randf_range(0.9, 1.0))
	return true


func _ev_flicker(p: Player) -> bool:
	if not p.flashlight_on:
		return false
	p.flicker(_rng.randf_range(0.8, 1.8))
	play_at("res://assets/audio/horror/radio_static.wav", p.global_position + Vector3(0, 1, 0), -26.0, 2.0)
	return true


func _ev_door_change(p: Player) -> bool:
	var candidates := []
	for d in get_tree().get_nodes_in_group("door"):
		var door := d as Door
		if door == null or door.style == "cabinet":
			continue
		var dist := door.global_position.distance_to(p.global_position)
		if dist > 4.0 and dist < 22.0 and not is_seen(p, door.global_position + Vector3(0, 1.0, 0)):
			candidates.append(door)
	if candidates.is_empty():
		return false
	var door: Door = candidates[_rng.randi() % candidates.size()]
	if _rng.randf() < 0.4:
		# batida audível ao longe
		door.set_open(not door.is_open, true, 2.5)
	else:
		door.set_state_silent(not door.is_open)
	GameState.flags["door_changed_" + door.door_id] = true
	return true


func _ev_object_moved(p: Player) -> bool:
	var candidates := []
	for n in get_tree().get_nodes_in_group("movable_anomaly"):
		var o := n as Node3D
		var dist := o.global_position.distance_to(p.global_position)
		if dist > 3.0 and dist < 25.0 and not is_seen(p, o.global_position + Vector3(0, 0.4, 0)):
			candidates.append(o)
	if candidates.is_empty():
		return false
	var o: Node3D = candidates[_rng.randi() % candidates.size()]
	if not o.has_meta("orig"):
		o.set_meta("orig", o.global_transform)
	var face_player := _rng.randf() < 0.5
	if face_player:
		# cadeira (ou objeto) passa a "olhar" para onde o jogador estava
		var t := p.global_position
		t.y = o.global_position.y
		if o.global_position.distance_to(t) > 0.5:
			o.look_at(t, Vector3.UP)
	else:
		o.global_position += Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8))
		o.rotation.y += _rng.randf_range(-1.2, 1.2)
	return true


func _ev_swap_room(p: Player) -> bool:
	for m in get_tree().get_nodes_in_group("swap_anomaly"):
		var sw := m as Node3D
		var dist := sw.global_position.distance_to(p.global_position)
		if dist > 6.0 and dist < 40.0 and not is_seen(p, sw.global_position):
			var a: Node3D = sw.get_node_or_null("A")
			var b: Node3D = sw.get_node_or_null("B")
			if a and b:
				var show_b := not b.visible
				a.visible = not show_b
				b.visible = show_b
				_set_collision(a, not show_b)
				_set_collision(b, show_b)
				GameState.flags["swap_" + sw.name] = show_b
				return true
	return false


func _set_collision(n: Node, on: bool) -> void:
	if n is CollisionShape3D:
		(n as CollisionShape3D).disabled = not on
	for c in n.get_children():
		_set_collision(c, on)


func _ev_figure(p: Player) -> bool:
	if is_instance_valid(_figure):
		return false
	var pts := _anomalies("figure", p, 8.0, 32.0)
	pts.shuffle()
	for m in pts:
		var pos: Vector3 = (m as Node3D).global_position
		# precisa estar fora de vista no momento do surgimento, mas em local que o jogador possa notar
		if is_seen(p, pos + Vector3(0, 1.0, 0)):
			continue
		_spawn_figure(pos, p)
		return true
	return false


func _spawn_figure(pos: Vector3, p: Player) -> void:
	_figure = ShadowFigure.new()
	get_tree().current_scene.add_child(_figure)
	_figure.global_position = pos
	var t := p.global_position
	t.y = pos.y
	_figure.look_at(t, Vector3.UP)
	_figure_seen_t = 0.0
	_figure_life = _rng.randf_range(25.0, 50.0)
	_figure_registered = false


func _update_figure(delta: float, p: Player) -> void:
	if not is_instance_valid(_figure):
		return
	_figure_life -= delta
	var head := _figure.global_position + Vector3(0, 1.55, 0)
	var seen := is_seen(p, head, 0.3) or is_seen(p, _figure.global_position + Vector3(0, 0.9, 0), 0.3)
	if seen:
		_figure_seen_t += delta
		var lit := false
		if p.flashlight_on:
			var to := (head - p.flashlight.global_position).normalized()
			lit = to.dot(-p.flashlight.global_transform.basis.z) > cos(deg_to_rad(p.flashlight.spot_angle * 0.8)) and head.distance_to(p.global_position) < p.flashlight.spot_range
		if _figure_seen_t > 0.25 and not _figure_registered:
			_figure_registered = true
			play_at("res://assets/audio/horror/low_drone.wav", p.global_position, -14.0, 3.0)
			GameState.flags["figures_seen"] = int(GameState.flags.get("figures_seen", 0)) + 1
		# some ao ser iluminada ou encarada por tempo demais
		if lit or _figure_seen_t > 0.9:
			_figure.vanish()
			_figure = null
			if _figure_registered and int(GameState.flags.get("figures_seen", 0)) == 1:
				GameState.discover("anomalia_silhueta", "Silhueta", "Havia alguém parado ali. Quando olhei de novo, não havia nada. Talvez tenha sido a luz.", "Anomalia")
			return
	if _figure_life <= 0.0 and not seen:
		_figure.queue_free()
		_figure = null


## Chamado pela câmera fotográfica: fotografar uma silhueta registra a anomalia.
func on_photo(p: Player) -> void:
	if is_instance_valid(_figure) and is_seen(p, _figure.global_position + Vector3(0, 1.2, 0), 0.3):
		GameState.discover("foto_silhueta", "Fotografia de uma silhueta", "Na foto aparece uma forma humana escura. Eu não lembro de ter visto ninguém ali quando apertei o botão.", "Anomalia")
		_figure.vanish()
		_figure = null


# ======================================================================= aparição na foto

## Chamado antes da captura. Às vezes (lugares escuros, chance crescente a cada foto) coloca uma
## silhueta à frente da câmera que existe só durante os quadros capturados: ela aparece na foto,
## não no mundo. Retorna a silhueta (o Player remove depois da captura) ou null.
func photo_apparition(p: Player, forced: bool = false) -> Node3D:
	if not forced:
		if not enabled or _ghost_cd > 0.0 or is_instance_valid(_figure):
			return null
		if not (p.is_interior() or GameState.is_dark_time()):
			return null
		_dark_photos += 1
		var chance := 0.04 + 0.035 * _dark_photos
		if not GameState.discoveries.has("foto_aparicao"):
			chance += 0.06
		if _rng.randf() > chance:
			return null
	var spot: Variant = _ghost_spot(p, forced)
	if spot == null:
		return null
	var g := ShadowFigure.new()
	get_tree().current_scene.add_child(g)
	g.global_position = spot
	var look := p.cam.global_position
	look.y = (spot as Vector3).y
	if look.distance_to(spot) > 0.2:
		g.look_at(look, Vector3.UP)
		g.rotate_y(PI)
	_dark_photos = 0
	_ghost_cd = 150.0
	return g


func _ghost_spot(p: Player, forced: bool) -> Variant:
	var space := p.get_world_3d().direct_space_state
	var origin := p.cam.global_position
	var fwd := -p.cam.global_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length() < 0.2:
		return null
	flat = flat.normalized()
	var side := flat.cross(Vector3.UP)
	# até onde dá para ver na horizontal
	var q := PhysicsRayQueryParameters3D.create(origin, origin + flat * 16.0, 1)
	q.exclude = [p.get_rid()]
	var hit := space.intersect_ray(q)
	var reach := 16.0 if hit.is_empty() else origin.distance_to(hit.position)
	var tries := [_rng.randf_range(5.0, 9.0), _rng.randf_range(3.5, 6.0), 3.0]
	if forced:
		tries = [reach - 1.5, reach - 3.0, _rng.randf_range(4.0, 8.0), 3.0]
	for d in tries:
		var dist := minf(d, reach - 1.0)
		if dist < 2.5:
			continue
		var base := origin + flat * dist + side * _rng.randf_range(-1.0, 1.0)
		var dq := PhysicsRayQueryParameters3D.create(base + Vector3(0, 0.6, 0), base - Vector3(0, 4.0, 0), 1)
		var floor_hit := space.intersect_ray(dq)
		if floor_hit.is_empty():
			continue
		var fp: Vector3 = floor_hit.position
		if fp.y > origin.y - 0.6 or fp.y < origin.y - 3.5:
			continue
		if is_seen(p, fp + Vector3(0, 1.6, 0), 0.3) and is_seen(p, fp + Vector3(0, 0.9, 0), 0.3):
			return fp
	return null


## Depois da captura com aparição: o jogador só percebe ao olhar a miniatura.
func after_photo_apparition(p: Player, final_shot: bool) -> void:
	await get_tree().create_timer(1.4).timeout
	if final_shot:
		GameState.discover("foto_aparicao", "Alguém no fundo do túnel",
			"Na foto do desabamento há uma pessoa de pé sobre o entulho, olhando para a câmera. Não havia ninguém no túnel.", "Anomalia")
		play_at("res://assets/audio/horror/whisper.wav", p.global_position + -p.cam.global_basis.z * 3.0, -10.0, 4.0, 0.9)
		await get_tree().create_timer(3.0).timeout
		GameState.discover("pauta_entregue", "Pauta entregue",
			"Todas as fotos da pauta foram feitas. Mandei a última para o editor sem comentar nada.\nEle respondeu em dois minutos: \"Quem é o seu modelo? Ficou ótimo. Leva ele nas próximas.\"\nEu estava sozinho.", "Pauta")
		return
	if not GameState.discover("foto_aparicao", "Alguém na foto",
			"Revendo a foto: há uma silhueta de pé no escuro, no meio do quadro. Quando tirei a foto, não havia ninguém ali.", "Anomalia"):
		GameState.notify.emit("…tem alguém na foto.")
	play_at("res://assets/audio/horror/breath.wav", p.global_position + Vector3(0, 1.6, 0), -14.0, 3.0, 0.9)

# ======================================================================= escalada
# Estágios: 0 = só coisas distantes e duvidosas; 1 = batidas perto, sussurros mais frequentes;
# 2 = passos atrás de você, porta batendo ao lado, lanterna morrendo, silhueta que se aproxima;
# 3 = sustos diretos (raros). Sobe com o tempo explorando, os eventos vividos e as anomalias vistas.

func stage() -> int:
	var anomalies := 0
	for k in GameState.discoveries:
		if str(GameState.discoveries[k].get("cat", "")) == "Anomalia":
			anomalies += 1
	var score := GameState.playtime / 360.0 + int(GameState.flags.get("events", 0)) * 0.5 + anomalies * 0.8
	var st := 0 if score < 1.5 else (1 if score < 3.5 else (2 if score < 6.0 else 3))
	if GameState.pauta_final_unlocked():
		st = maxi(st, 2)
	return st


func _ev_knock_close(p: Player) -> bool:
	# três batidas na parede mais próxima, ao lado do jogador
	var space := p.get_world_3d().direct_space_state
	var first := 1.0 if _rng.randf() < 0.5 else -1.0
	var from := p.global_position + Vector3(0, 1.3, 0)
	var hit := {}
	for dir in [p.global_transform.basis.x * first, -p.global_transform.basis.x * first, p.global_transform.basis.z]:
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 4.0, 1)
		q.exclude = [p.get_rid()]
		hit = space.intersect_ray(q)
		if not hit.is_empty():
			break
	if hit.is_empty():
		return false
	play_at("res://assets/audio/horror/knock_close.wav", hit.position, -2.0, 5.0, _rng.randf_range(0.9, 1.05))
	return true


func _ev_steps_behind(p: Player) -> bool:
	# passos que acompanham o jogador por trás e param quando ele olha
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/horror/steps_behind.wav")
	s.volume_db = -4.0
	s.unit_size = 5.0
	s.max_distance = 30.0
	get_tree().current_scene.add_child(s)
	var follow := func():
		var back := p.global_transform.basis.z
		s.global_position = p.global_position + back * 4.5 + Vector3(0, 0.1, 0)
	follow.call()
	s.play()
	for i in 34:
		await get_tree().create_timer(0.1).timeout
		if not is_instance_valid(s) or not is_instance_valid(p):
			return true
		follow.call()
		# se o jogador virou para trás, os passos param na hora
		if is_seen(p, s.global_position + Vector3(0, 1.0, 0)):
			s.stop()
			break
	if is_instance_valid(s):
		s.queue_free()
	return true


func _ev_close_slam(p: Player) -> bool:
	var best: Door = null
	var bd := 9.0
	for d in get_tree().get_nodes_in_group("door"):
		var door := d as Door
		if door == null or door.style == "cabinet" or not door.is_open or door.locked_key != "":
			continue
		var dist := door.global_position.distance_to(p.global_position)
		if dist > 2.5 and dist < bd:
			bd = dist
			best = door
	if best == null:
		return false
	best.set_open(false, true, 3.5)
	play_at("res://assets/audio/sfx/door_close.wav", best.global_position + Vector3(0, 1, 0), 4.0, 8.0, 0.85)
	return true


func _ev_lights_out(p: Player) -> bool:
	if not p.flashlight_on:
		return false
	play_at("res://assets/audio/horror/buzz.wav", p.cam.global_position, -12.0, 2.0)
	p.flicker(0.7)
	await get_tree().create_timer(0.7).timeout
	var dark_t := _rng.randf_range(3.0, 5.5)
	p.kill_light(dark_t)
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(p):
		play_at("res://assets/audio/horror/breath.wav", p.cam.global_position + p.global_transform.basis.z * 1.2, -8.0, 2.0, 0.85)
	return true


func _ev_figure_approach(p: Player) -> bool:
	if is_instance_valid(_approach) or is_instance_valid(_figure):
		return false
	# nasce longe, fora de vista, na direção oposta ao olhar
	var space := p.get_world_3d().direct_space_state
	for i in 8:
		var ang := p.rotation.y + PI + _rng.randf_range(-1.0, 1.0)
		var dir := Vector3(-sin(ang), 0, -cos(ang))
		var dist := _rng.randf_range(10.0, 16.0)
		var from := p.global_position + Vector3(0, 1.2, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist, 1)
		q.exclude = [p.get_rid()]
		var hit := space.intersect_ray(q)
		var reach := dist if hit.is_empty() else from.distance_to(hit.position) - 0.8
		if reach < (4.5 if p.is_interior() else 7.0):
			continue
		var base := from + dir * reach
		var dq := PhysicsRayQueryParameters3D.create(base, base - Vector3(0, 4.0, 0), 1)
		var fl := space.intersect_ray(dq)
		if fl.is_empty() or is_seen(p, (fl.position as Vector3) + Vector3(0, 1.2, 0)):
			continue
		_approach = ShadowFigure.new()
		get_tree().current_scene.add_child(_approach)
		_approach.global_position = fl.position
		_approach_t = 0.0
		_approach_steps = 0
		return true
	return false


func _update_approach(delta: float, p: Player) -> void:
	if not is_instance_valid(_approach):
		return
	var head := _approach.global_position + Vector3(0, 1.5, 0)
	var look := p.global_position
	look.y = _approach.global_position.y
	if look.distance_to(_approach.global_position) > 0.3:
		_approach.look_at(look, Vector3.UP)
		_approach.rotate_y(PI)
	var seen := is_seen(p, head, 0.3)
	_approach_t += delta
	if seen:
		# encarada: fica parada; iluminada de perto, some
		if p.flashlight_on and head.distance_to(p.cam.global_position) < 6.0:
			_approach.vanish()
			_approach = null
			GameState.flags["figures_seen"] = int(GameState.flags.get("figures_seen", 0)) + 1
		return
	if _approach_t < 2.2:
		return
	_approach_t = 0.0
	# só anda quando ninguém está olhando: dá um "passo" de 2 m na direção do jogador
	var to := p.global_position - _approach.global_position
	to.y = 0
	var dist := to.length()
	if dist < 2.6 or _approach_steps > 8:
		# chegou perto demais: lanterna morre, susto e some
		_approach.queue_free()
		_approach = null
		if dist < 2.6:
			_last_scare = GameState.playtime
			p.kill_light(1.2)
			play_at("res://assets/audio/horror/sting.wav", p.cam.global_position, -6.0, 3.0)
		return
	var step_len := minf(2.0, dist - 2.0)
	var target := _approach.global_position + to.normalized() * step_len
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(target + Vector3(0, 1.0, 0), target - Vector3(0, 3.0, 0), 1)
	var fl := space.intersect_ray(q)
	if fl.is_empty():
		return
	var wq := PhysicsRayQueryParameters3D.create(_approach.global_position + Vector3(0, 1.0, 0), target + Vector3(0, 1.0, 0), 1)
	if not space.intersect_ray(wq).is_empty():
		return   # não atravessa paredes
	_approach.global_position = fl.position
	_approach_steps += 1
	_heart_t = 8.0


func _ev_jumpscare(p: Player) -> bool:
	if not p.flashlight_on:
		return false
	_last_scare = GameState.playtime
	p.flicker(0.5)
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(p):
		return true
	p.kill_light(0.9)
	await get_tree().create_timer(0.6).timeout
	var fwd := -p.cam.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var pos := p.global_position + fwd * 1.5
	var g := ShadowFigure.new()
	get_tree().current_scene.add_child(g)
	g.global_position = pos
	var look := p.global_position
	look.y = pos.y
	g.look_at(look, Vector3.UP)
	g.rotate_y(PI)
	await get_tree().create_timer(0.3).timeout
	play_at("res://assets/audio/horror/sting.wav", p.cam.global_position + fwd, 0.0, 4.0)
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(g):
		g.vanish()
	_heart_t = 10.0
	GameState.discover("anomalia_rosto", "Na frente da lanterna", "Quando a luz voltou, havia alguém a um passo de mim. Depois, nada. O coração demorou a desacelerar.", "Anomalia")
	return true


func _ev_train_whistle(p: Player) -> bool:
	var ang := _rng.randf() * TAU
	play_at("res://assets/audio/horror/train_whistle.wav", p.global_position + Vector3(cos(ang) * 40.0, 2.0, sin(ang) * 40.0), 2.0, 30.0, _rng.randf_range(0.95, 1.02))
	return true


func _update_heartbeat(delta: float, p: Player) -> void:
	if _heart == null:
		_heart = AudioStreamPlayer.new()
		_heart.stream = load("res://assets/audio/horror/heartbeat.wav")
		_heart.volume_db = -40.0
		add_child(_heart)
	if _heart_t > 0.0:
		_heart_t -= delta
		if not _heart.playing:
			_heart.play()
		_heart.volume_db = move_toward(_heart.volume_db, -10.0, delta * 30.0)
	elif _heart.playing:
		_heart.volume_db = move_toward(_heart.volume_db, -40.0, delta * 10.0)
		if _heart.volume_db <= -39.0:
			_heart.stop()
