extends Node2D
class_name SwimmingFish
## Live swimming fish actor with 2D sine-wave tail-swim shader, natural morph rendering,
## sonar echo indicator, lure interest AI, and species-specific fight behavior.

var species: Dictionary = {}
var catch_preview: Dictionary = {}
var home_depth_y: float = 420.0
var min_x: float = 120.0
var max_x: float = 4000.0
var facing_dir: float = 1.0
var base_speed: float = 46.0
var state: String = "patrol" # patrol | curious | hooked
var _phase: float = 0.0
var _turn_timer: float = 0.0
var _fight_burst_timer: float = 0.0
var _fight_surge: float = 0.0
var _target_pos: Vector2 = Vector2.ZERO
var _reveal: float = 0.32
var _sonar_highlight: bool = false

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
	base_speed = clampf(32.0 + power * 15.0 + randf_range(-6.0, 8.0), 28.0, 95.0)

	_sprite = Sprite2D.new()
	_sprite.texture = GameDatabase.get_fish_texture(int(sp.get("archetype", 0)))
	add_child(_sprite)

	# Visual scale proportional to species length & size tier
	var len_cm := float(preview.get("length_cm", 40.0))
	var sc := clampf(0.24 + (len_cm / 155.0) * 0.42, 0.22, 0.72)
	if preview.get("size_tier", "") == "Giant":
		sc *= 1.14
	elif preview.get("size_tier", "") == "Trophy":
		sc *= 1.07
	_sprite.scale = Vector2(sc, sc)

	var sh := load("res://shaders/fish_swim.gdshader") as Shader
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_shader_mat.set_shader_parameter("swim_speed", randf_range(3.6, 5.4))
	_shader_mat.set_shader_parameter("swim_amp", 5.8)
	_shader_mat.set_shader_parameter("phase_offset", _phase)
	_shader_mat.set_shader_parameter("species_tint", Color(String(sp.get("tint", "#FFFFFF"))))
	_shader_mat.set_shader_parameter("morph_mode", int(preview.get("morph_shader_mode", 0)))
	_shader_mat.set_shader_parameter("reveal_amount", _reveal)
	_sprite.material = _shader_mat

	_update_facing()


func _update_facing() -> void:
	if _sprite:
		_sprite.flip_h = (facing_dir < 0.0)


func set_visibility_reveal(reveal: float, sonar_ring: bool) -> void:
	_reveal = clampf(reveal, 0.16, 1.0)
	_sonar_highlight = sonar_ring
	if _shader_mat:
		_shader_mat.set_shader_parameter("reveal_amount", _reveal)
	queue_redraw()


func attract_to(lure_pos: Vector2) -> void:
	if state == "hooked":
		return
	state = "curious"
	_target_pos = lure_pos


func release_interest() -> void:
	if state == "curious":
		state = "patrol"


func set_hooked() -> void:
	state = "hooked"
	_fight_burst_timer = 0.6
	_fight_surge = 0.0
	set_visibility_reveal(1.0, false)
	if _shader_mat:
		_shader_mat.set_shader_parameter("swim_speed", 13.5)
		_shader_mat.set_shader_parameter("swim_amp", 11.5)


func step_patrol(delta: float, water_y: float, seabed_y: float) -> void:
	if state == "hooked":
		return
	_phase += delta
	if state == "curious":
		var to_lure := _target_pos - position
		if to_lure.length() > 8.0:
			facing_dir = 1.0 if to_lure.x >= 0.0 else -1.0
			position += to_lure.normalized() * (base_speed * 1.45) * delta
			_update_facing()
		if _shader_mat:
			_shader_mat.set_shader_parameter("swim_speed", 6.8)
	else:
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			_turn_timer = randf_range(4.0, 10.5)
			if randf() < 0.45:
				facing_dir *= -1.0
				_update_facing()
		position.x += facing_dir * base_speed * delta
		position.y = lerpf(position.y, home_depth_y + sin(_phase * 1.3) * 14.0, delta * 1.8)
		if position.x < min_x:
			facing_dir = 1.0
			_update_facing()
		elif position.x > max_x:
			facing_dir = -1.0
			_update_facing()
		if _shader_mat:
			_shader_mat.set_shader_parameter("swim_speed", 4.2)
	position.y = clampf(position.y, water_y + 28.0, seabed_y - 26.0)


func step_fight(delta: float, boat_pos: Vector2, is_reeling: bool, water_y: float, seabed_y: float) -> Dictionary:
	## Executes species-specific combat AI. Returns {pull_force, did_leap}.
	_fight_burst_timer -= delta
	var behavior := String(species.get("behavior", "steady_pull"))
	var power := float(species.get("fight_power", 1.0))
	var did_leap := false

	if _fight_burst_timer <= 0.0:
		match behavior:
			"deep_diver":
				_fight_burst_timer = randf_range(1.2, 2.2)
				_fight_surge = randf_range(0.6, 1.15)
			"surface_dasher":
				_fight_burst_timer = randf_range(0.8, 1.5)
				_fight_surge = randf_range(0.75, 1.25)
			"acrobatic_leaper":
				_fight_burst_timer = randf_range(1.1, 1.9)
				_fight_surge = randf_range(0.7, 1.15)
				if position.y < water_y + 165.0 and randf() < 0.55:
					did_leap = true
			"heavy_thrasher":
				_fight_burst_timer = randf_range(1.0, 1.8)
				_fight_surge = randf_range(0.85, 1.35)
			_:
				_fight_burst_timer = randf_range(1.3, 2.3)
				_fight_surge = randf_range(0.45, 0.85)

	_fight_surge = maxf(0.15, _fight_surge - delta * 0.45)

	var to_boat := boat_pos - position
	var away_dir := -to_boat.normalized() if to_boat.length() > 1.0 else Vector2(1, 0.3).normalized()

	var move_vec := Vector2.ZERO
	if is_reeling:
		var reel_pull := 135.0 + float(GameDatabase.get_gear_tier("reels", SaveManager.get_gear_level("reels")).get("reel_speed", 1.0)) * 55.0
		move_vec += to_boat.normalized() * reel_pull
	else:
		# Fish takes line when player eases off
		move_vec += away_dir * (55.0 + power * 28.0) * (0.5 + _fight_surge * 0.7)

	# Species directional bias
	match behavior:
		"deep_diver":
			move_vec.y += (52.0 + _fight_surge * 75.0)
		"surface_dasher":
			move_vec.x += signf(away_dir.x if absf(away_dir.x) > 0.1 else 1.0) * (70.0 + _fight_surge * 85.0)
			move_vec.y -= 24.0
		"acrobatic_leaper":
			if did_leap:
				position.y = water_y - 34.0
			else:
				move_vec.y += sin(Time.get_ticks_msec() * 0.008) * 95.0
		"heavy_thrasher":
			move_vec += Vector2(sin(Time.get_ticks_msec() * 0.015) * 90.0, 35.0 + _fight_surge * 55.0)

	position += move_vec * delta
	position.y = clampf(position.y, water_y - 42.0 if did_leap else water_y + 18.0, seabed_y - 22.0)
	position.x = clampf(position.x, min_x, max_x)

	facing_dir = 1.0 if move_vec.x >= 0.0 else -1.0
	_update_facing()
	if _sprite:
		_sprite.rotation = clampf(move_vec.y * 0.0022 * facing_dir, -0.45, 0.45)

	var pull_force := (0.42 + power * 0.22) * (0.65 + _fight_surge * 0.65)
	return {"pull_force": pull_force, "did_leap": did_leap}


func _draw() -> void:
	if not _sonar_highlight:
		return
	var col: Color = GameDatabase.RARITY_COLORS.get(String(species.get("rarity", "Common")), Color("#32B3A4"))
	var r := 28.0 + sin(Time.get_ticks_msec() * 0.006 + _phase) * 4.0
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.72), 2.2)
	if catch_preview.get("morph_id", "standard") != "standard":
		draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.35, 0.85), 2.0)
