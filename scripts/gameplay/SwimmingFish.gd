extends Node2D
class_name SwimmingFish
## Mystery underwater shadow fish that transitions into crisp full-color gouache
## as you physically fight and reel it up to the boat!
## Implements authentic alternating SURGE (fight/run/dive/leap) vs TIRED (reel window) AI.

var species: Dictionary = {}
var catch_preview: Dictionary = {}
var home_depth_y: float = 680.0
var min_x: float = 120.0
var max_x: float = 4000.0
var facing_dir: float = 1.0
var base_speed: float = 44.0

# patrol | curious | nibbling | hooked | spooked | landing
var state: String = "patrol"
var is_surging: bool = false
var _phase: float = 0.0
var _turn_timer: float = 0.0
var _phase_timer: float = 0.0
var _target_pos: Vector2 = Vector2.ZERO
var _reveal: float = 0.04
var _sonar_highlight: bool = false
var _spook_timer: float = 0.0

var _sprite: Sprite2D
var _shader_mat: ShaderMaterial


func setup(sp: Dictionary, preview: Dictionary, spawn_pos: Vector2, world_min_x: float, world_max_x: float) -> void:
	species = sp
	catch_preview = preview
	position = spawn_pos
	home_depth_y = spawn_pos.y
	min_x = world_min_x
	max_x = world_max_x
	facing_dir = 1.0 if randf() > 0.5 else -1.0
	_phase = randf() * TAU
	_turn_timer = randf_range(3.5, 9.5)

	var power := float(sp.get("fight_power", 1.0))
	base_speed = clampf(34.0 + power * 13.0 + randf_range(-5.0, 8.0), 28.0, 88.0)

	_sprite = Sprite2D.new()
	_sprite.texture = GameDatabase.get_fish_texture(int(sp.get("archetype", 0)))
	add_child(_sprite)

	# Clear size-silhouette cues (small fish vs trophy vs huge giant shadows!)
	var len_cm := float(preview.get("length_cm", 40.0))
	var sc := clampf(0.32 + (len_cm / 145.0) * 0.54, 0.30, 0.92)
	if preview.get("size_tier", "") == "Giant":
		sc *= 1.18
	elif preview.get("size_tier", "") == "Trophy":
		sc *= 1.09
	_sprite.scale = Vector2(sc, sc)

	var sh := load("res://shaders/fish_swim.gdshader") as Shader
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_shader_mat.set_shader_parameter("swim_speed", randf_range(3.2, 4.8))
	_shader_mat.set_shader_parameter("swim_amp", 5.5)
	_shader_mat.set_shader_parameter("phase_offset", _phase)
	_shader_mat.set_shader_parameter("species_tint", Color(String(sp.get("tint", "#FFFFFF"))))
	_shader_mat.set_shader_parameter("morph_mode", int(preview.get("morph_shader_mode", 0)))
	_shader_mat.set_shader_parameter("reveal_amount", 0.04)
	_shader_mat.set_shader_parameter("surge_flash", 0.0)
	_sprite.material = _shader_mat

	_update_facing()


func _update_facing() -> void:
	if _sprite:
		_sprite.flip_h = (facing_dir < 0.0)


func set_visibility_reveal(reveal: float, sonar_ring: bool) -> void:
	_reveal = clampf(reveal, 0.0, 1.0)
	_sonar_highlight = sonar_ring
	if _shader_mat:
		_shader_mat.set_shader_parameter("reveal_amount", _reveal)
	queue_redraw()


func attract_to(lure_pos: Vector2) -> void:
	if state in ["hooked", "spooked", "landing"]:
		return
	state = "curious"
	_target_pos = lure_pos


func spook_away() -> void:
	state = "spooked"
	_spook_timer = 2.6
	facing_dir = 1.0 if randf() > 0.5 else -1.0
	_update_facing()
	if _shader_mat:
		_shader_mat.set_shader_parameter("swim_speed", 11.5)
		_shader_mat.set_shader_parameter("surge_flash", 0.0)


func release_interest() -> void:
	if state in ["curious", "nibbling"]:
		state = "patrol"


func set_hooked() -> void:
	state = "hooked"
	is_surging = true # Fish always starts with an exciting initial strike surge!
	_phase_timer = randf_range(1.2, 1.9)
	_sonar_highlight = false
	if _shader_mat:
		_shader_mat.set_shader_parameter("swim_speed", 15.0)
		_shader_mat.set_shader_parameter("swim_amp", 12.5)
	queue_redraw()


func step_patrol(delta: float, water_y: float, seabed_y: float) -> void:
	if state in ["hooked", "landing"]:
		return
	_phase += delta
	if state == "spooked":
		_spook_timer -= delta
		position.x += facing_dir * (base_speed * 2.8) * delta
		position.y = clampf(position.y + 45.0 * delta, water_y + 60.0, seabed_y - 45.0)
		if _spook_timer <= 0.0:
			state = "patrol"
		return

	if state == "curious":
		var to_lure := _target_pos - position
		if to_lure.length() > 14.0:
			facing_dir = 1.0 if to_lure.x >= 0.0 else -1.0
			position += to_lure.normalized() * (base_speed * 1.45) * delta
			_update_facing()
		if _shader_mat:
			_shader_mat.set_shader_parameter("swim_speed", 6.4)
	elif state == "nibbling":
		# Dart slightly around lure while nibbling
		position = position.lerp(_target_pos + Vector2(sin(_phase * 9.0) * 14.0, cos(_phase * 7.0) * 8.0), delta * 6.0)
		if _shader_mat:
			_shader_mat.set_shader_parameter("swim_speed", 8.5)
	else:
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			_turn_timer = randf_range(4.0, 10.5)
			if randf() < 0.45:
				facing_dir *= -1.0
				_update_facing()
		position.x += facing_dir * base_speed * delta
		position.y = lerpf(position.y, home_depth_y + sin(_phase * 1.15) * 16.0, delta * 1.6)
		if position.x < min_x:
			facing_dir = 1.0
			_update_facing()
		elif position.x > max_x:
			facing_dir = -1.0
			_update_facing()
		if _shader_mat:
			_shader_mat.set_shader_parameter("swim_speed", 3.8)
	position.y = clampf(position.y, water_y + 48.0, seabed_y - 46.0)


func step_fight(delta: float, boat_target: Vector2, is_reeling: bool, reel_speed_stat: float, water_y: float, seabed_y: float) -> Dictionary:
	## Authentic physical fight!
	## Alternates cleanly between SURGE (fish pulls away/deep/leaps -> release reel!)
	## and TIRED (fish rests -> hold reel to physically haul it UP & CLOSER to boat!).
	var behavior := String(species.get("behavior", "steady_pull"))
	var power := float(species.get("fight_power", 1.0))
	var did_leap := false

	_phase_timer -= delta
	if _phase_timer <= 0.0:
		is_surging = not is_surging
		if is_surging:
			# Harder species surge longer; leapers can jump clear of the water!
			var base_surge := clampf(1.0 + power * 0.32, 1.15, 2.35)
			_phase_timer = randf_range(base_surge * 0.8, base_surge * 1.18)
			if behavior == "acrobatic_leaper" and position.y < water_y + 240.0 and randf() < 0.68:
				did_leap = true
		else:
			# Recovery window for the player to reel the fish upward!
			var rest_dur := clampf(2.55 - power * 0.25, 1.35, 2.5)
			_phase_timer = randf_range(rest_dur * 0.85, rest_dur * 1.15)

	if _shader_mat:
		_shader_mat.set_shader_parameter("swim_speed", 16.5 if is_surging else 6.2)
		_shader_mat.set_shader_parameter("swim_amp", 13.0 if is_surging else 6.0)
		_shader_mat.set_shader_parameter("surge_flash", 0.75 if is_surging else 0.0)

	var to_boat := boat_target - position
	var dist := to_boat.length()
	var dir_to_boat := to_boat.normalized() if dist > 1.0 else Vector2.UP
	var away_dir := -dir_to_boat

	var move_vec := Vector2.ZERO
	if is_surging:
		# Fish fights HARD away from boat! Holding reel resists slip slightly, releasing lets drag run safely
		var fight_spd := (88.0 + power * 36.0) * (0.48 if is_reeling else 1.0)
		move_vec += away_dir * fight_spd
		match behavior:
			"deep_diver":
				move_vec.y += 72.0 + power * 24.0
			"surface_dasher":
				var side := 1.0 if position.x >= boat_target.x else -1.0
				move_vec.x += side * (86.0 + power * 22.0)
				move_vec.y -= 18.0
			"acrobatic_leaper":
				if did_leap:
					position.y = water_y - 54.0
				else:
					move_vec.y += sin(Time.get_ticks_msec() * 0.011) * 115.0
			"heavy_thrasher":
				move_vec += Vector2(sin(Time.get_ticks_msec() * 0.018) * 110.0, 58.0)
	else:
		# TIRED window: Holding REEL physically pulls the fish steadily UP toward the boat!
		if is_reeling:
			var haul_spd := (148.0 + reel_speed_stat * 64.0) / maxf(0.82, 0.72 + power * 0.22)
			move_vec += dir_to_boat * haul_spd
		else:
			# Even when tired, if you stop reeling it slowly drifts slightly away
			move_vec += away_dir * (24.0 + power * 10.0)

	position += move_vec * delta
	position.y = clampf(position.y, water_y - 58.0 if did_leap else water_y + 14.0, seabed_y - 34.0)
	position.x = clampf(position.x, min_x, max_x)

	# Keep fish oriented naturally along its motion
	if absf(move_vec.x) > 8.0:
		facing_dir = 1.0 if move_vec.x >= 0.0 else -1.0
	_update_facing()
	if _sprite:
		_sprite.rotation = clampf(move_vec.y * 0.0024 * facing_dir, -0.52, 0.52)

	# Progressive visual reveal: mystery shadow deep down -> vivid full gouache color as it nears the surface!
	var depth_norm := clampf((position.y - water_y) / 420.0, 0.0, 1.0)
	var dist_norm := clampf(dist / 420.0, 0.0, 1.0)
	var reveal_v := clampf(1.0 - minf(depth_norm, dist_norm) * 0.85, 0.16, 1.0)
	set_visibility_reveal(reveal_v, false)

	queue_redraw()
	return {
		"is_surging": is_surging,
		"did_leap": did_leap,
		"distance": position.distance_to(boat_target),
		"power": power
	}


func _draw() -> void:
	if state == "hooked" and is_surging:
		# Crisp coral-white warning agitation ring when fish is actively surging!
		var pulse := 42.0 + sin(Time.get_ticks_msec() * 0.025) * 9.0
		draw_arc(Vector2.ZERO, pulse, 0.0, TAU, 28, Color(1.0, 0.42, 0.34, 0.78), 3.4)
		return
	if not _sonar_highlight:
		return
	var col: Color = GameDatabase.RARITY_COLORS.get(String(species.get("rarity", "Common")), Color("#32B3A4"))
	var r := 40.0 + sin(Time.get_ticks_msec() * 0.006 + _phase) * 5.0
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.82), 3.0)
	if catch_preview.get("morph_id", "standard") != "standard":
		draw_arc(Vector2.ZERO, r + 8.0, 0.0, TAU, 28, Color(1.0, 0.88, 0.35, 0.92), 2.5)
