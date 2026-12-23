extends Node2D
class_name FishingWorld
## Complete Paket A + B + C Overhauled 2D Open-Water Fishing World (Portrait 720x1280):
## - 3-Layer Above-Water Parallax (distant mountain ridge, gouache biome 0.55x, foreground reeds)
## - Warm Boat Bow Lantern + Water Reflection at Dusk/Night + Smooth Lerp Time/Weather Transitions
## - Ambient Baitfish Schools that scatter on splash/fight + Floating Drift Bottles (marine biology facts + coins)
## - Direct Drag-to-Aim Anywhere + Tactical Lure Physics + Fast-Sink Control
## - Timed (!) Hook-Set -> Physical Surge/Tired Reel-In + Aerial Counter Window + Snag Risk + Boat Landing Arc

signal state_changed(new_state: String)
signal environment_changed(time_name: String, weather_name: String, biome_name: String)
signal lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool)
signal duel_updated(tension: float, safe_min: float, safe_max: float, progress: float, dist_m: float, is_surging: bool, fish_hint: String, counter_ready: bool, snag_risk: bool)
signal fish_caught(catch_item: Dictionary, record_info: Dictionary)
signal fish_escaped(reason: String)
signal status_banner_requested(msg: String)

const WATER_Y := 472.0
const SEABED_Y := 1125.0
const BOAT_Y := 406.0
const STRIKE_WINDOW_MAX := 1.55
const LANDING_DURATION := 0.52

const BOTTLE_FACTS := [
	"Marine Fact: Parrotfish grind coral algae into hundreds of kg of white beach sand each year!",
	"River Fact: Rainbow trout can sense tiny vibrations through their lateral line organ.",
	"Estuary Fact: Archerfish fire precise water jets up to 2 meters to knock insects off mangrove leaves!",
	"Deep Fact: Lanternfish use natural photophores for bioluminescent camouflage at night.",
	"Lake Fact: Lake sturgeon can live over 100 years in cold deep freshwater basins!",
	"Ocean Fact: Bluefin tuna are warm-blooded athletes able to warm their muscles in icy water."
]

# SAILING | AIMING | CASTING | LURE_ACTIVE | BITE_WINDOW | REEL_DUEL | LANDING
var fishing_state: String = "SAILING"

var current_biome: Dictionary = {}
var world_width: float = 4400.0
var boat_x: float = 920.0
var boat_vel_x: float = 0.0
var boat_facing: float = 1.0
var move_input: float = 0.0

var time_index: int = 0
var weather_index: int = 0
var _env_timer: float = 0.0
const PHASE_DURATION := 95.0

# Smooth Lerp Environment Visual Targets
var _cur_sky_mod: Color = Color.WHITE
var _tgt_sky_mod: Color = Color.WHITE
var _cur_w_top: Color = Color("#2D9B8B")
var _tgt_w_top: Color = Color("#2D9B8B")
var _cur_w_deep: Color = Color("#0E3B3E")
var _tgt_w_deep: Color = Color("#0E3B3E")
var _cur_ray_int: float = 0.62
var _tgt_ray_int: float = 0.62
var _cur_lantern_glow: float = 0.0
var _tgt_lantern_glow: float = 0.0

# Aim, Drag-to-Aim & Lure
var aim_power: float = 0.55
var aim_power_dir: float = 1.0
var aim_angle_deg: float = 42.0
var _drag_aiming: bool = false
var _drag_origin: Vector2 = Vector2.ZERO
var lure_pos: Vector2 = Vector2.ZERO
var lure_vel: Vector2 = Vector2.ZERO
var lure_in_water: bool = false
var lure_twitch_pulse: float = 0.0
var fast_sinking: bool = false
var _lure_bite_cooldown: float = 0.0
var _caught_depth_zone: String = "Shallow"
var _caught_in_hotspot: bool = false

# Nibble & Timed Hook-Set
var _biting_fish: SwimmingFish = null
var _nibbles_left: int = 0
var _nibble_timer: float = 0.0
var _strike_window_timer: float = 0.0

# Physical Reel Duel + Aerial Counter + Snag Risk
var hooked_fish: SwimmingFish = null
var tension: float = 0.40
var safe_min: float = 0.18
var safe_max: float = 0.80
var is_reeling: bool = false
var _start_duel_dist: float = 380.0
var _slack_timer: float = 0.0
var _click_timer: float = 0.0
var _counter_window_timer: float = 0.0
var _sonar_ping_timer: float = 0.0
var _wake_sfx_timer: float = 0.0
var _camera_shake: float = 0.0

# Boat Landing Arc
var _landing_timer: float = 0.0
var _landing_start_pos: Vector2 = Vector2.ZERO
var _landing_catch_item: Dictionary = {}

# World Actors
var hotspots: Array[Dictionary] = []
var fishes: Array[SwimmingFish] = []
var baitfish_schools: Array[Dictionary] = []
var drift_bottles: Array[Dictionary] = []
var seabed_props: Array[Dictionary] = []
var surface_ripples: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var stars: Array[Dictionary] = []

var _camera: Camera2D
var _sky_rect: ColorRect
var _far_ridge_draw: Node2D
var _bg_layer: Node2D
var _bg_sprites: Array[Sprite2D] = []
var _water_rect: ColorRect
var _water_mat: ShaderMaterial
var _underwater_draw: Node2D
var _surface_rect: ColorRect
var _surface_mat: ShaderMaterial
var _boat_reflection: Sprite2D
var _boat_sprite: Sprite2D
var _fish_container: Node2D
var _foreground_draw: Node2D


func _ready() -> void:
	_build_scene_layers()
	load_biome(String(SaveManager.data.get("current_biome", "emerald_river")))
	SaveManager.gear_changed.connect(_on_gear_changed)
	SaveManager.biome_changed.connect(load_biome)


func _build_scene_layers() -> void:
	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.5
	add_child(_camera)

	_sky_rect = ColorRect.new()
	_sky_rect.z_index = -26
	add_child(_sky_rect)

	# Far Parallax Distant Mountain Silhouette (0.18x scroll)
	_far_ridge_draw = Node2D.new()
	_far_ridge_draw.z_index = -23
	add_child(_far_ridge_draw)
	_far_ridge_draw.draw.connect(_draw_far_parallax)

	# Mid Parallax Hand-Painted Gouache Biome Banner (0.58x scroll!)
	_bg_layer = Node2D.new()
	_bg_layer.z_index = -20
	add_child(_bg_layer)

	_water_rect = ColorRect.new()
	_water_rect.z_index = -12
	var underwater_sh := load("res://shaders/underwater_caustics.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = underwater_sh
	_water_rect.material = _water_mat
	add_child(_water_rect)

	_underwater_draw = Node2D.new()
	_underwater_draw.z_index = -8
	add_child(_underwater_draw)
	_underwater_draw.draw.connect(_draw_underwater_scenery)

	_fish_container = Node2D.new()
	_fish_container.z_index = -4
	add_child(_fish_container)

	_surface_rect = ColorRect.new()
	_surface_rect.z_index = 1
	var surface_sh := load("res://shaders/water_surface.gdshader") as Shader
	_surface_mat = ShaderMaterial.new()
	_surface_mat.shader = surface_sh
	_surface_rect.material = _surface_mat
	add_child(_surface_rect)

	_boat_reflection = Sprite2D.new()
	_boat_reflection.z_index = 2
	_boat_reflection.scale = Vector2(0.84, -0.44)
	_boat_reflection.modulate = Color(0.82, 0.95, 0.94, 0.24)
	add_child(_boat_reflection)

	_boat_sprite = Sprite2D.new()
	_boat_sprite.z_index = 4
	_boat_sprite.scale = Vector2(0.84, 0.84)
	add_child(_boat_sprite)

	_foreground_draw = Node2D.new()
	_foreground_draw.z_index = 6
	add_child(_foreground_draw)
	_foreground_draw.draw.connect(_draw_foreground_fx)

	_init_atmosphere()


func _init_atmosphere() -> void:
	stars.clear()
	for _i in range(42):
		stars.append({"x": randf_range(-380.0, 380.0), "y": randf_range(24.0, 235.0), "r": randf_range(1.2, 2.8), "phase": randf() * TAU})
	motes.clear()
	for _i in range(44):
		motes.append({"x": randf_range(-420.0, 420.0), "y": randf_range(WATER_Y + 35.0, SEABED_Y - 50.0), "r": randf_range(1.6, 3.8), "phase": randf() * TAU})
	rain_drops.clear()
	for _i in range(95):
		rain_drops.append({"x": randf_range(-440.0, 440.0), "y": randf_range(-40.0, WATER_Y), "speed": randf_range(460.0, 640.0), "len": randf_range(14.0, 24.0)})


func load_biome(biome_id: String) -> void:
	cancel_fishing_silently()
	current_biome = GameDatabase.get_biome(biome_id)
	world_width = float(current_biome.get("world_width", 4400.0))
	boat_x = 920.0
	boat_vel_x = 0.0

	for s in _bg_sprites:
		s.queue_free()
	_bg_sprites.clear()

	var tex: Texture2D = GameDatabase.biome_textures.get(biome_id, null)
	if tex != null:
		var scale_f := 1.12
		var tile_w := 1280.0 * scale_f
		var tiles := int(ceil(world_width / tile_w)) + 2
		for i in range(-1, tiles):
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = false
			sp.scale = Vector2(scale_f, scale_f)
			sp.position = Vector2(i * tile_w, WATER_Y - 440.0 * scale_f + 16.0)
			_bg_layer.add_child(sp)
			_bg_sprites.append(sp)

	_sky_rect.position = Vector2(-900.0, -300.0)
	_sky_rect.size = Vector2(world_width + 1800.0, WATER_Y + 320.0)
	_water_rect.position = Vector2(-900.0, WATER_Y)
	_water_rect.size = Vector2(world_width + 1800.0, SEABED_Y - WATER_Y + 340.0)
	_surface_rect.position = Vector2(-900.0, WATER_Y - 4.0)
	_surface_rect.size = Vector2(world_width + 1800.0, 36.0)

	_refresh_boat_sprite()
	_generate_seabed_props()
	_generate_hotspots()
	_generate_baitfish_and_bottles()
	_populate_fishes()
	_compute_environment_targets(true)

	AudioManager.set_biome_ambience(String(current_biome.get("ambience", "")))
	environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "Wild Waters")))


func _on_gear_changed() -> void:
	_refresh_boat_sprite()


func _refresh_boat_sprite() -> void:
	var tier := SaveManager.get_gear_level("boats")
	var tex := GameDatabase.get_boat_texture(tier)
	_boat_sprite.texture = tex
	_boat_reflection.texture = tex
	_boat_sprite.flip_h = (boat_facing < 0.0)
	_boat_reflection.flip_h = (boat_facing < 0.0)


func _generate_seabed_props() -> void:
	seabed_props.clear()
	var bid := String(current_biome.get("id", "emerald_river"))
	var rng := RandomNumberGenerator.new()
	rng.seed = bid.hash()
	var x := 120.0
	while x < world_width - 120.0:
		var kind := "boulder"
		if bid == "emerald_river":
			kind = ["boulder", "pebbles", "kelp", "kelp"][rng.randi() % 4]
		elif bid == "misty_lake":
			kind = ["boulder", "sunken_branch", "kelp"][rng.randi() % 3]
		elif bid == "mangrove_estuary":
			kind = ["mangrove_arch", "boulder", "kelp"][rng.randi() % 3]
		else:
			kind = ["coral_cluster", "coral_fan", "boulder", "kelp"][rng.randi() % 4]
		seabed_props.append({"x": x + rng.randf_range(-28.0, 28.0), "kind": kind, "size": rng.randf_range(0.85, 1.55), "hue": rng.randf_range(0.0, 1.0)})
		x += rng.randf_range(120.0, 210.0)


func _generate_hotspots() -> void:
	hotspots.clear()
	var count := int(current_biome.get("hotspot_count", 4))
	var step := (world_width - 800.0) / maxf(1.0, float(count))
	for i in range(count):
		hotspots.append({"x": 420.0 + step * i + randf_range(40.0, maxf(60.0, step - 60.0)), "radius": 150.0, "phase": randf() * TAU, "bird_count": randi_range(2, 3)})


func _generate_baitfish_and_bottles() -> void:
	# Ambient tiny silver baitfish schools that scatter on lure splash!
	baitfish_schools.clear()
	for i in range(4):
		var members: Array = []
		for _m in range(9):
			members.append({"off": Vector2(randf_range(-42.0, 42.0), randf_range(-20.0, 20.0)), "phase": randf() * TAU})
		baitfish_schools.append({
			"pos": Vector2(randf_range(350.0, world_width - 350.0), randf_range(WATER_Y + 70.0, WATER_Y + 340.0)),
			"dir": 1.0 if (i % 2 == 0) else -1.0,
			"speed": randf_range(36.0, 54.0),
			"scatter": 0.0,
			"members": members
		})
	# Floating Educational Drift Bottles along open water
	drift_bottles.clear()
	for i in range(3):
		drift_bottles.append({
			"x": randf_range(500.0, world_width - 500.0),
			"phase": randf() * TAU,
			"collected": false
		})


func _populate_fishes() -> void:
	for f in fishes:
		if is_instance_valid(f):
			f.queue_free()
	fishes.clear()
	for _i in range(26):
		_spawn_one_fish(randf_range(220.0, world_width - 220.0))


func _spawn_one_fish(spawn_x: float) -> void:
	var bid := String(current_biome.get("id", "emerald_river"))
	var in_hs := is_x_in_hotspot(spawn_x)
	var depth_zone: String = ["Shallow", "Mid", "Deep"].pick_random()
	var sp := GameDatabase.roll_species_for_spawn(
		bid, depth_zone, get_time_name(), get_weather_name(), in_hs,
		String(SaveManager.data.get("equipped_lure", "earthworm"))
	)
	if sp.is_empty():
		return
	var sonar_bonus := float(GameDatabase.get_gear_tier("sonars", SaveManager.get_gear_level("sonars")).get("hotspot_bonus", 0.0))
	var preview := GameDatabase.generate_catch_instance(sp, in_hs, sonar_bonus)

	var y_min := WATER_Y + 68.0
	var y_max := WATER_Y + 225.0
	if sp["depth_zone"] == "Mid":
		y_min = WATER_Y + 240.0
		y_max = WATER_Y + 430.0
	elif sp["depth_zone"] == "Deep":
		y_min = WATER_Y + 445.0
		y_max = SEABED_Y - 72.0

	var fish := SwimmingFish.new()
	_fish_container.add_child(fish)
	fish.setup(sp, preview, Vector2(spawn_x, randf_range(y_min, y_max)), 160.0, world_width - 160.0)
	fishes.append(fish)


func is_x_in_hotspot(x_pos: float) -> bool:
	for hs in hotspots:
		if absf(x_pos - float(hs["x"])) <= float(hs["radius"]):
			return true
	return false


func get_time_name() -> String:
	return GameDatabase.TIMES[time_index % GameDatabase.TIMES.size()]


func get_weather_name() -> String:
	return GameDatabase.WEATHERS[weather_index % GameDatabase.WEATHERS.size()]


func cycle_time_weather_manual() -> void:
	time_index = (time_index + 1) % GameDatabase.TIMES.size()
	if randf() < 0.6:
		weather_index = randi() % GameDatabase.WEATHERS.size()
	_env_timer = 0.0
	_compute_environment_targets(false)
	_populate_fishes()
	environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))
	status_banner_requested.emit("%s • %s" % [get_time_name(), get_weather_name()])


func trigger_sonar_ping() -> void:
	_sonar_ping_timer = 3.6
	AudioManager.play_sfx("sonar", 0.03)
	AudioManager.haptic(22)
	status_banner_requested.emit("Sonar Ping — Rarity Echoes Marked!")


func _compute_environment_targets(immediate: bool) -> void:
	var tname := get_time_name()
	var wname := get_weather_name()

	var sky_mod := Color.WHITE
	var ray_int := 0.56
	var lantern := 0.0
	match tname:
		"Morning":
			sky_mod = Color(1.03, 0.98, 0.91)
			ray_int = 0.62
		"Noon":
			sky_mod = Color(1.0, 1.0, 1.0)
			ray_int = 0.72
		"Dusk":
			sky_mod = Color(1.05, 0.78, 0.64)
			ray_int = 0.44
			lantern = 0.75
		"Night":
			sky_mod = Color(0.32, 0.42, 0.62)
			ray_int = 0.16
			lantern = 1.0

	if wname == "Overcast":
		sky_mod = sky_mod.lerp(Color(0.80, 0.85, 0.89), 0.35)
		ray_int *= 0.65
	elif wname == "Rain":
		sky_mod = sky_mod.lerp(Color(0.65, 0.75, 0.84), 0.45)
		ray_int *= 0.45
	elif wname == "Mist":
		sky_mod = sky_mod.lerp(Color(0.89, 0.95, 0.97), 0.30)
		ray_int *= 0.55

	_tgt_sky_mod = sky_mod
	_tgt_w_top = Color(String(current_biome.get("water_top", "#2D9B8B"))) * sky_mod.lerp(Color.WHITE, 0.42)
	_tgt_w_deep = Color(String(current_biome.get("water_deep", "#0E3B3E"))) * sky_mod.lerp(Color.WHITE, 0.25)
	_tgt_ray_int = ray_int
	_tgt_lantern_glow = lantern

	if immediate:
		_cur_sky_mod = _tgt_sky_mod
		_cur_w_top = _tgt_w_top
		_cur_w_deep = _tgt_w_deep
		_cur_ray_int = _tgt_ray_int
		_cur_lantern_glow = _tgt_lantern_glow
		_apply_shader_colors()

	AudioManager.set_rain_active(wname == "Rain")
	AudioManager.set_night_active(tname == "Night")


func _apply_shader_colors() -> void:
	_sky_rect.color = Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * _cur_sky_mod
	for sp in _bg_sprites:
		sp.modulate = _cur_sky_mod
	var q := String(SaveManager.get_setting("graphics_quality", "high"))
	var q_val := 2.0 if q == "high" else (1.0 if q == "medium" else 0.0)
	_water_mat.set_shader_parameter("water_top", _cur_w_top)
	_water_mat.set_shader_parameter("water_deep", _cur_w_deep)
	_water_mat.set_shader_parameter("ray_intensity", _cur_ray_int)
	_water_mat.set_shader_parameter("quality_level", q_val)
	_surface_mat.set_shader_parameter("surface_tint", _cur_w_top.lightened(0.16))
	_surface_mat.set_shader_parameter("sky_reflect", Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * _cur_sky_mod)
	_surface_mat.set_shader_parameter("light_strength", lerpf(0.42, 1.12, _cur_ray_int))
	_surface_mat.set_shader_parameter("wave_amp", 4.6 if get_weather_name() == "Rain" else 2.8)


func get_rod_base_world() -> Vector2:
	return Vector2(boat_x + boat_facing * 26.0, BOAT_Y - 12.0)


func get_rod_tip_world() -> Vector2:
	var flex := 0.0
	if fishing_state == "REEL_DUEL":
		flex = clampf(tension, 0.0, 1.0) * 46.0
	elif fishing_state == "BITE_WINDOW":
		flex = 18.0
	return Vector2(boat_x + boat_facing * (104.0 - flex * 0.28), BOAT_Y - 56.0 + flex)


func get_boat_landing_anchor() -> Vector2:
	return Vector2(boat_x + boat_facing * 72.0, WATER_Y + 18.0)


func start_aiming() -> void:
	if fishing_state != "SAILING":
		return
	_drag_aiming = false
	fishing_state = "AIMING"
	aim_power = 0.35
	aim_power_dir = 1.0
	aim_angle_deg = 42.0
	state_changed.emit(fishing_state)


func begin_drag_aim(screen_pos: Vector2) -> void:
	if fishing_state != "SAILING":
		return
	_drag_aiming = true
	_drag_origin = screen_pos
	fishing_state = "AIMING"
	aim_power = 0.48
	aim_angle_deg = 40.0
	state_changed.emit(fishing_state)


func update_drag_aim(screen_pos: Vector2) -> void:
	if not _drag_aiming or fishing_state != "AIMING":
		return
	var delta_v := screen_pos - _drag_origin
	if absf(delta_v.x) > 12.0:
		boat_facing = 1.0 if delta_v.x > 0.0 else -1.0
		_boat_sprite.flip_h = (boat_facing < 0.0)
		_boat_reflection.flip_h = (boat_facing < 0.0)
	aim_power = clampf(delta_v.length() / 220.0, 0.22, 1.0)
	aim_angle_deg = clampf(48.0 - (delta_v.y / 14.0), 22.0, 62.0)


func release_cast() -> void:
	if fishing_state != "AIMING":
		return
	_drag_aiming = false
	var rod := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
	var launch_speed := lerpf(270.0, 520.0, aim_power) * float(rod.get("cast_power", 1.0))
	var rad := deg_to_rad(aim_angle_deg)

	lure_pos = get_rod_tip_world()
	lure_vel = Vector2(cos(rad) * launch_speed * boat_facing, -sin(rad) * launch_speed)
	lure_in_water = false
	fast_sinking = false
	fishing_state = "CASTING"
	SaveManager.record_cast()
	AudioManager.play_sfx("cast")
	AudioManager.haptic(18)
	state_changed.emit(fishing_state)


func set_fast_sink(active: bool) -> void:
	fast_sinking = active


func twitch_lure() -> void:
	if fishing_state != "LURE_ACTIVE":
		return
	var lure_id := String(SaveManager.data.get("equipped_lure", "earthworm"))
	lure_twitch_pulse = 1.0
	if lure_id == "topwater_popper":
		# Floating popper kicks up surface splashes!
		lure_pos.y = WATER_Y + 12.0
		lure_pos.x -= boat_facing * 22.0
		_spawn_splash(Vector2(lure_pos.x, WATER_Y), 8, false)
		_spawn_surface_ripple(lure_pos.x)
		AudioManager.play_sfx("splash", 0.14)
	elif lure_id == "crankbait":
		# Diving crankbait dips down slightly when twitched
		lure_pos.y = minf(SEABED_Y - 45.0, lure_pos.y + 24.0)
		lure_pos.x -= boat_facing * 20.0
		AudioManager.play_sfx("plop", 0.14)
	else:
		lure_pos.y = maxf(WATER_Y + 22.0, lure_pos.y - 36.0)
		lure_pos.x -= boat_facing * 16.0
		AudioManager.play_sfx("plop", 0.14)
	AudioManager.haptic(14)
	_spawn_bubble_burst(lure_pos, 6)
	for f in fishes:
		if is_instance_valid(f) and f.state == "patrol":
			if f.position.distance_to(lure_pos) < 285.0:
				f.attract_to(lure_pos)


func attempt_set_hook() -> void:
	if fishing_state != "BITE_WINDOW":
		return
	if is_instance_valid(_biting_fish):
		var target := _biting_fish
		_biting_fish = null
		_begin_reel_duel(target)
	else:
		cancel_fishing_silently()


func attempt_aerial_counter() -> bool:
	if fishing_state != "REEL_DUEL" or _counter_window_timer <= 0.0 or not is_instance_valid(hooked_fish):
		return false
	_counter_window_timer = 0.0
	var to_boat := (get_boat_landing_anchor() - hooked_fish.position).normalized()
	hooked_fish.position += to_boat * 88.0
	hooked_fish.is_surging = false
	tension = maxf(safe_min + 0.06, tension - 0.18)
	_camera_shake = 7.5
	AudioManager.play_sfx("counter")
	AudioManager.haptic(50)
	_spawn_splash(Vector2(hooked_fish.position.x, WATER_Y), 22, true)
	SaveManager.advance_daily_missions("skill_bonus", 1)
	status_banner_requested.emit("AERIAL COUNTER! -3.5m Pulled!")
	return true


func reel_back_lure() -> void:
	if fishing_state in ["LURE_ACTIVE", "CASTING", "AIMING", "BITE_WINDOW"]:
		cancel_fishing_silently()
		AudioManager.play_sfx("ui_tap")


func set_reeling(active: bool) -> void:
	is_reeling = active


func cancel_fishing_silently() -> void:
	for f in fishes:
		if is_instance_valid(f):
			f.release_interest()
	_biting_fish = null
	hooked_fish = null
	is_reeling = false
	fast_sinking = false
	_drag_aiming = false
	_counter_window_timer = 0.0
	lure_in_water = false
	fishing_state = "SAILING"
	state_changed.emit(fishing_state)


func _spawn_splash(pos: Vector2, count: int = 14, strong: bool = false) -> void:
	_spawn_surface_ripple(pos.x)
	# Scatter nearby baitfish schools realistically!
	for sc in baitfish_schools:
		if (sc["pos"] as Vector2).distance_to(pos) < 260.0:
			sc["scatter"] = 1.0
	for _i in range(count):
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var spd := randf_range(105.0, 290.0 if strong else 175.0)
		particles.append({
			"kind": "splash",
			"pos": pos + Vector2(randf_range(-14.0, 14.0), 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"life": randf_range(0.35, 0.78),
			"max_life": 0.78,
			"size": randf_range(3.0, 6.4 if strong else 4.2)
		})


func _spawn_surface_ripple(x_pos: float) -> void:
	surface_ripples.append({"x": x_pos, "age": 0.0, "max_age": 1.15})


func _spawn_bubble_burst(pos: Vector2, count: int = 5) -> void:
	for _i in range(count):
		particles.append({
			"kind": "bubble",
			"pos": pos + Vector2(randf_range(-14.0, 14.0), randf_range(-10.0, 10.0)),
			"vel": Vector2(randf_range(-14.0, 14.0), randf_range(-56.0, -30.0)),
			"life": randf_range(0.65, 1.35),
			"max_life": 1.35,
			"size": randf_range(3.0, 6.0)
		})


func _process(delta: float) -> void:
	_step_environment(delta)
	_step_boat(delta)
	_step_fishing(delta)
	_step_fishes(delta)
	_step_baitfish_and_bottles(delta)
	_step_particles_and_weather(delta)
	_update_camera_and_shaders(delta)
	_far_ridge_draw.queue_redraw()
	_underwater_draw.queue_redraw()
	_foreground_draw.queue_redraw()


func _step_environment(delta: float) -> void:
	_env_timer += delta
	if _env_timer >= PHASE_DURATION:
		_env_timer = 0.0
		time_index = (time_index + 1) % GameDatabase.TIMES.size()
		if randf() < 0.45:
			weather_index = randi() % GameDatabase.WEATHERS.size()
		_compute_environment_targets(false)
		environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))

	# Smooth 3-second atmospheric color & lighting interpolation!
	var lerp_f := minf(1.0, delta * 1.45)
	_cur_sky_mod = _cur_sky_mod.lerp(_tgt_sky_mod, lerp_f)
	_cur_w_top = _cur_w_top.lerp(_tgt_w_top, lerp_f)
	_cur_w_deep = _cur_w_deep.lerp(_tgt_w_deep, lerp_f)
	_cur_ray_int = lerpf(_cur_ray_int, _tgt_ray_int, lerp_f)
	_cur_lantern_glow = lerpf(_cur_lantern_glow, _tgt_lantern_glow, lerp_f)
	_apply_shader_colors()

	if _sonar_ping_timer > 0.0:
		_sonar_ping_timer = maxf(0.0, _sonar_ping_timer - delta)
	if _camera_shake > 0.0:
		_camera_shake = maxf(0.0, _camera_shake - delta * 26.0)
	if _counter_window_timer > 0.0:
		_counter_window_timer = maxf(0.0, _counter_window_timer - delta)


func _step_boat(delta: float) -> void:
	var kb_dir := Input.get_axis("move_left", "move_right")
	var dir := clampf(move_input + kb_dir, -1.0, 1.0)
	if fishing_state != "SAILING":
		dir = 0.0

	var boat_data := GameDatabase.get_gear_tier("boats", SaveManager.get_gear_level("boats"))
	var max_spd := float(boat_data.get("speed", 175.0))

	if absf(dir) > 0.05:
		boat_vel_x = lerpf(boat_vel_x, dir * max_spd, delta * 4.5)
		boat_facing = 1.0 if dir > 0.0 else -1.0
		_boat_sprite.flip_h = (boat_facing < 0.0)
		_boat_reflection.flip_h = (boat_facing < 0.0)
		_wake_sfx_timer -= delta
		if _wake_sfx_timer <= 0.0:
			_wake_sfx_timer = 0.46
			AudioManager.play_sfx("wake", 0.12)
			_spawn_splash(Vector2(boat_x - boat_facing * 88.0, WATER_Y + 4.0), 4, false)
	else:
		boat_vel_x = lerpf(boat_vel_x, 0.0, delta * 3.8)

	boat_x = clampf(boat_x + boat_vel_x * delta, 260.0, world_width - 260.0)
	var t := Time.get_ticks_msec() * 0.001
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.5
	var rot := sin(t * 1.7) * 0.028 + clampf(boat_vel_x * 0.00018, -0.045, 0.045)
	_boat_sprite.position = Vector2(boat_x, BOAT_Y + bob)
	_boat_sprite.rotation = rot
	_boat_reflection.position = Vector2(boat_x, WATER_Y + 34.0 - bob * 0.6)
	_boat_reflection.rotation = -rot


func _step_baitfish_and_bottles(delta: float) -> void:
	for sc in baitfish_schools:
		sc["scatter"] = maxf(0.0, float(sc["scatter"]) - delta * 0.9)
		var spd := float(sc["speed"]) * (2.6 if float(sc["scatter"]) > 0.2 else 1.0)
		var pos: Vector2 = sc["pos"]
		pos.x += float(sc["dir"]) * spd * delta
		if pos.x < 180.0:
			sc["dir"] = 1.0
		elif pos.x > world_width - 180.0:
			sc["dir"] = -1.0
		sc["pos"] = pos

	# Drift bottles bob gently and get collected when boat sails past them!
	for b in drift_bottles:
		if bool(b["collected"]):
			continue
		b["x"] = float(b["x"]) + sin(Time.get_ticks_msec() * 0.0004 + float(b["phase"])) * 8.0 * delta
		if absf(float(b["x"]) - boat_x) < 92.0:
			b["collected"] = true
			var bonus := randi_range(35, 65)
			SaveManager.add_coins(bonus)
			SaveManager.advance_daily_missions("skill_bonus", 1)
			AudioManager.play_sfx("bottle")
			AudioManager.haptic(25)
			status_banner_requested.emit("Drift Bottle (+%d Coins): %s" % [bonus, BOTTLE_FACTS.pick_random()])


func _step_fishing(delta: float) -> void:
	if fishing_state == "AIMING":
		if not _drag_aiming:
			aim_power += aim_power_dir * delta * 0.95
			if aim_power >= 1.0:
				aim_power = 1.0
				aim_power_dir = -1.0
			elif aim_power <= 0.18:
				aim_power = 0.18
				aim_power_dir = 1.0

	elif fishing_state == "CASTING":
		lure_vel.y += 720.0 * delta
		lure_pos += lure_vel * delta
		lure_pos.x = clampf(lure_pos.x, 120.0, world_width - 120.0)
		if lure_pos.y >= WATER_Y:
			lure_pos.y = WATER_Y + 8.0
			lure_in_water = true
			fishing_state = "LURE_ACTIVE"
			_lure_bite_cooldown = 0.75
			_biting_fish = null
			AudioManager.play_sfx("plop")
			AudioManager.haptic(20)
			_spawn_splash(Vector2(lure_pos.x, WATER_Y), 12, false)
			_spawn_bubble_burst(lure_pos, 7)
			state_changed.emit(fishing_state)

	elif fishing_state == "LURE_ACTIVE":
		var lure_id := String(SaveManager.data.get("equipped_lure", "earthworm"))
		var lure_data := GameDatabase.get_lure(lure_id)
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var max_rod_depth := float(rod_data.get("max_depth_m", 16.0))
		var biome_max_depth := float(current_biome.get("max_depth_m", 18.0))
		var sink_mult := 2.4 if fast_sinking else 1.0
		var sink_rate := float(lure_data.get("sink_rate", 1.0)) * 54.0 * sink_mult
		if lure_id == "topwater_popper" and not fast_sinking:
			sink_rate = 0.0
			lure_pos.y = lerpf(lure_pos.y, WATER_Y + 12.0, delta * 4.0)

		var depth_ratio := clampf((lure_pos.y - WATER_Y) / (SEABED_Y - WATER_Y - 40.0), 0.0, 1.0)
		var cur_depth_m := depth_ratio * biome_max_depth
		if _biting_fish == null and sink_rate > 0.0 and cur_depth_m < minf(max_rod_depth, biome_max_depth):
			lure_pos.y = minf(SEABED_Y - 40.0, lure_pos.y + sink_rate * delta)

		lure_twitch_pulse = maxf(0.0, lure_twitch_pulse - delta * 2.2)
		var zone := "Shallow"
		if depth_ratio >= 0.62:
			zone = "Deep"
		elif depth_ratio >= 0.30:
			zone = "Mid"
		_caught_depth_zone = zone
		_caught_in_hotspot = is_x_in_hotspot(lure_pos.x)
		lure_depth_updated.emit(cur_depth_m, zone, _caught_in_hotspot)

		if is_instance_valid(_biting_fish):
			_nibble_timer -= delta
			if _nibble_timer <= 0.0:
				if _nibbles_left > 0:
					_nibbles_left -= 1
					_nibble_timer = randf_range(0.50, 0.85)
					lure_pos.y += 10.0
					lure_twitch_pulse = 0.85
					AudioManager.play_sfx("plop", 0.22)
					AudioManager.haptic(16)
					_spawn_bubble_burst(lure_pos, 4)
					status_banner_requested.emit("Nibble... Get Ready!")
				else:
					fishing_state = "BITE_WINDOW"
					_strike_window_timer = STRIKE_WINDOW_MAX
					_camera_shake = 5.0
					AudioManager.play_sfx("bite")
					AudioManager.haptic(55)
					_spawn_bubble_burst(lure_pos, 10)
					status_banner_requested.emit("BITE! TAP ANYWHERE TO SET HOOK!")
					state_changed.emit(fishing_state)
			return

		_lure_bite_cooldown = maxf(0.0, _lure_bite_cooldown - delta)
		if _lure_bite_cooldown <= 0.0:
			var bite_bonus := float(lure_data.get("bite_bonus", 1.0))
			for f in fishes:
				if not is_instance_valid(f) or f.state == "spooked":
					continue
				var dist := f.position.distance_to(lure_pos)
				var attract_r := 205.0 * bite_bonus + (95.0 if lure_twitch_pulse > 0.1 else 0.0)
				if dist < attract_r and f.state == "patrol":
					f.attract_to(lure_pos)
				if dist < 32.0:
					_biting_fish = f
					f.state = "nibbling"
					f._target_pos = lure_pos
					_nibbles_left = randi_range(1, 2)
					_nibble_timer = 0.34
					break

	elif fishing_state == "BITE_WINDOW":
		_strike_window_timer -= delta
		lure_pos.y += sin(Time.get_ticks_msec() * 0.03) * 1.8
		if _strike_window_timer <= 0.0:
			if is_instance_valid(_biting_fish):
				_biting_fish.spook_away()
			_biting_fish = null
			AudioManager.play_sfx("splash", 0.12)
			status_banner_requested.emit("Missed the bite! Tap faster on (!)!")
			fishing_state = "LURE_ACTIVE"
			_lure_bite_cooldown = 1.15
			state_changed.emit(fishing_state)

	elif fishing_state == "REEL_DUEL":
		_step_reel_duel(delta)

	elif fishing_state == "LANDING":
		_step_landing_arc(delta)


func _begin_reel_duel(fish: SwimmingFish) -> void:
	hooked_fish = fish
	hooked_fish.set_hooked()
	fishing_state = "REEL_DUEL"
	tension = 0.44
	_slack_timer = 0.0
	_counter_window_timer = 0.0
	_camera_shake = 8.0
	_start_duel_dist = maxf(180.0, fish.position.distance_to(get_boat_landing_anchor()))

	var line_data := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))
	var bonus := float(line_data.get("safe_zone_bonus", 0.0))
	safe_min = maxf(0.14, 0.20 - bonus * 0.35)
	safe_max = minf(0.88, 0.76 + bonus * 0.65)

	AudioManager.play_sfx("splash")
	AudioManager.haptic(60)
	_spawn_splash(Vector2(fish.position.x, WATER_Y), 16, true)
	status_banner_requested.emit("HOOKED! Hold screen to Reel • Release on SURGE!")
	state_changed.emit(fishing_state)


func _step_reel_duel(delta: float) -> void:
	if not is_instance_valid(hooked_fish):
		cancel_fishing_silently()
		return

	var rod := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
	var reel := GameDatabase.get_gear_tier("reels", SaveManager.get_gear_level("reels"))
	var line := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))

	var gear_mitigation := (float(rod.get("tension_control", 1.0)) + float(reel.get("drag_smoothness", 1.0)) + float(line.get("strength", 1.0))) / 3.0
	var reel_spd := float(reel.get("reel_speed", 1.0))
	var boat_anchor := get_boat_landing_anchor()
	var holding_reel := is_reeling or Input.is_action_pressed("action_cast")

	var fight_res := hooked_fish.step_fight(delta, boat_anchor, holding_reel, reel_spd, WATER_Y, SEABED_Y)
	var surging := bool(fight_res["is_surging"])
	var power := float(fight_res["power"])
	var dist_px := float(fight_res["distance"])
	var snag_risk := hooked_fish.position.y >= SEABED_Y - 68.0

	if bool(fight_res["did_leap"]):
		_counter_window_timer = 0.95 # Opens skill-based AERIAL COUNTER window!
		_camera_shake = 7.0
		AudioManager.play_sfx("splash")
		AudioManager.haptic(40)
		_spawn_splash(Vector2(hooked_fish.position.x, WATER_Y), 22, true)

	if surging:
		if holding_reel:
			var spike := (0.48 + power * 0.26) / maxf(0.75, gear_mitigation * 0.90)
			tension += spike * delta
			_click_timer -= delta
			if _click_timer <= 0.0:
				_click_timer = 0.052
				AudioManager.play_reel_drag(tension)
		else:
			tension -= 0.36 * delta
	else:
		if holding_reel:
			var build := (0.14 + power * 0.08) / maxf(0.75, gear_mitigation)
			tension += build * delta
			_click_timer -= delta
			if _click_timer <= 0.0:
				_click_timer = 0.095
				AudioManager.play_reel_drag(tension)
		else:
			tension -= 0.44 * delta

	if snag_risk:
		tension += 0.14 * delta # Seabed rocks/roots rub the line!

	tension = clampf(tension, 0.0, 1.0)
	lure_pos = hooked_fish.position

	if tension < safe_min:
		_slack_timer += delta
	else:
		_slack_timer = maxf(0.0, _slack_timer - delta * 2.5)

	var dist_m := snappedf(dist_px / 24.0, 0.1)
	var progress := clampf(1.0 - (dist_px - 64.0) / maxf(80.0, _start_duel_dist - 64.0), 0.0, 1.0)
	var hint_name := String(hooked_fish.species.get("name", "Fish")) if progress >= 0.68 else ("Heavy Shadow" if power >= 2.0 else "Hooked Fish")
	duel_updated.emit(tension, safe_min, safe_max, progress, dist_m, surging, hint_name, _counter_window_timer > 0.0, snag_risk)

	if tension >= 0.995:
		_finish_duel_escape("LINE SNAPPED! Ease off when the fish surges!")
		return
	if _slack_timer >= 3.6:
		_finish_duel_escape("LINE TOO SLACK! Fish slipped the hook!")
		return
	if dist_px <= 64.0:
		_begin_landing_arc()


func _begin_landing_arc() -> void:
	_landing_catch_item = hooked_fish.catch_preview.duplicate(true)
	_landing_start_pos = hooked_fish.position
	_landing_timer = 0.0
	hooked_fish.state = "landing"
	hooked_fish.set_visibility_reveal(1.0, false)
	fishing_state = "LANDING"
	is_reeling = false
	_counter_window_timer = 0.0
	_camera_shake = 6.0
	_spawn_splash(Vector2(_landing_start_pos.x, WATER_Y), 26, true)
	AudioManager.play_sfx("splash")
	AudioManager.play_sfx("catch")
	AudioManager.haptic(50)
	state_changed.emit(fishing_state)


func _step_landing_arc(delta: float) -> void:
	_landing_timer += delta
	var u := clampf(_landing_timer / LANDING_DURATION, 0.0, 1.0)
	var boat_deck := Vector2(boat_x, BOAT_Y + 6.0)
	var arc_pos := _landing_start_pos.lerp(boat_deck, u)
	arc_pos.y -= sin(u * PI) * 145.0
	if is_instance_valid(hooked_fish):
		hooked_fish.position = arc_pos
		hooked_fish.rotation = lerpf(-0.4, 0.5, u)
	lure_pos = arc_pos

	if u >= 1.0:
		if is_instance_valid(hooked_fish):
			hooked_fish.queue_free()
			fishes.erase(hooked_fish)
		hooked_fish = null
		var record_info := SaveManager.record_catch(_landing_catch_item, false)
		# Advance Daily Expeditions / Missions!
		SaveManager.advance_daily_missions("any_catch", 1)
		if _caught_in_hotspot:
			SaveManager.advance_daily_missions("hotspot_catch", 1)
		if _caught_depth_zone == "Deep":
			SaveManager.advance_daily_missions("deep_catch", 1)
		if String(_landing_catch_item.get("size_tier", "")) in ["Trophy", "Giant"]:
			SaveManager.advance_daily_missions("trophy_catch", 1)
		cancel_fishing_silently()
		_spawn_one_fish(clampf(boat_x + randf_range(-520.0, 520.0), 220.0, world_width - 220.0))
		fish_caught.emit(_landing_catch_item, record_info)


func _finish_duel_escape(reason: String) -> void:
	AudioManager.play_sfx("snap")
	AudioManager.haptic(65)
	if is_instance_valid(hooked_fish):
		hooked_fish.spook_away()
	hooked_fish = null
	cancel_fishing_silently()
	fish_escaped.emit(reason)


func _step_fishes(delta: float) -> void:
	var sonar_data := GameDatabase.get_gear_tier("sonars", SaveManager.get_gear_level("sonars"))
	var reveal_depth := float(sonar_data.get("reveal_depth", 10.0))
	var show_rarity := bool(sonar_data.get("show_rarity", false))
	var biome_max_d := float(current_biome.get("max_depth_m", 18.0))

	for f in fishes:
		if not is_instance_valid(f) or f.state in ["hooked", "landing"]:
			continue
		f.step_patrol(delta, WATER_Y, SEABED_Y)
		var depth_m := ((f.position.y - WATER_Y) / maxf(1.0, SEABED_Y - WATER_Y)) * biome_max_d
		var shadow_reveal := 0.14 if depth_m < 4.5 else 0.04
		if _sonar_ping_timer > 0.0:
			shadow_reveal = 0.24
		var sp_rarity := String(f.species.get("rarity", "Common"))
		var show_ring: bool = (_sonar_ping_timer > 0.0 or (show_rarity and depth_m <= reveal_depth and (sp_rarity == "Rare" or sp_rarity == "Legendary"))) and absf(f.position.x - boat_x) < 420.0
		f.set_visibility_reveal(shadow_reveal, show_ring)


func _step_particles_and_weather(delta: float) -> void:
	if get_weather_name() == "Rain":
		for rd in rain_drops:
			rd["y"] = float(rd["y"]) + float(rd["speed"]) * delta
			rd["x"] = float(rd["x"]) - 90.0 * delta
			if float(rd["y"]) >= WATER_Y:
				if randf() < 0.12:
					_spawn_surface_ripple(_camera.position.x + float(rd["x"]))
				rd["y"] = randf_range(-50.0, 20.0)
				rd["x"] = randf_range(-440.0, 440.0)

	if randf() < delta * 5.0:
		for hs in hotspots:
			if absf(float(hs["x"]) - boat_x) < 520.0 and randf() < 0.45:
				_spawn_bubble_burst(Vector2(float(hs["x"]) + randf_range(-55.0, 55.0), WATER_Y + randf_range(75.0, 290.0)), 1)

	for i in range(surface_ripples.size() - 1, -1, -1):
		surface_ripples[i]["age"] = float(surface_ripples[i]["age"]) + delta
		if float(surface_ripples[i]["age"]) >= float(surface_ripples[i]["max_age"]):
			surface_ripples.remove_at(i)

	for i in range(particles.size() - 1, -1, -1):
		var pt := particles[i]
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		if pt["kind"] == "splash":
			pt["vel"] = Vector2(pt["vel"].x, pt["vel"].y + 560.0 * delta)
		pt["pos"] = pt["pos"] + pt["vel"] * delta
		if pt["kind"] == "bubble" and pt["pos"].y <= WATER_Y + 6.0:
			particles.remove_at(i)


func _update_camera_and_shaders(_delta: float) -> void:
	var target_x := boat_x
	if fishing_state in ["CASTING", "LURE_ACTIVE", "BITE_WINDOW", "REEL_DUEL"]:
		target_x = lerpf(boat_x, lure_pos.x, 0.36)
	target_x = clampf(target_x, 360.0, maxf(360.0, world_width - 360.0))
	var shake_off := Vector2(randf_range(-_camera_shake, _camera_shake), randf_range(-_camera_shake, _camera_shake)) if _camera_shake > 0.2 else Vector2.ZERO
	_camera.position = Vector2(target_x, 640.0) + shake_off

	# True Multi-Layer Parallax: mid gouache biome scrolls gently at 0.58x relative to camera!
	_bg_layer.position.x = (target_x - 920.0) * 0.42
	_water_mat.set_shader_parameter("world_scroll", target_x)
	_surface_mat.set_shader_parameter("world_scroll", target_x)


func _draw_far_parallax() -> void:
	## Layer 0 (0.18x parallax): Soft misty far mountain horizon silhouettes
	var cam_x := _camera.position.x
	var shift := cam_x * 0.82
	var pts := PackedVector2Array()
	var sx := cam_x - 420.0
	var ex := cam_x + 420.0
	var x := sx
	while x <= ex + 40.0:
		var wx := x - shift
		var my := 255.0 - absf(sin(wx * 0.0024)) * 74.0 - sin(wx * 0.0055) * 28.0
		pts.append(Vector2(x, my))
		x += 40.0
	pts.append(Vector2(ex + 40.0, WATER_Y))
	pts.append(Vector2(sx, WATER_Y))
	var mcol := Color(String(current_biome.get("water_top", "#2D9B8B"))).lerp(Color("#D8EAE8"), 0.58) * _cur_sky_mod
	_far_ridge_draw.draw_colored_polygon(pts, Color(mcol.r, mcol.g, mcol.b, 0.45))


func _draw_underwater_scenery() -> void:
	var cam_x := _camera.position.x
	var t := Time.get_ticks_msec() * 0.001
	var bed_col := Color(String(current_biome.get("seabed_color", "#4F6B4E")))
	var w_deep := Color(String(current_biome.get("water_deep", "#0E3B3E")))

	# 1. Sunlit drifting plankton motes
	for m in motes:
		var mx := cam_x + float(m["x"]) + sin(t * 0.6 + float(m["phase"])) * 18.0
		var my := float(m["y"]) + cos(t * 0.45 + float(m["phase"])) * 12.0
		var a := (0.16 + 0.14 * sin(t * 1.4 + float(m["phase"]))) * (1.0 - clampf((my - WATER_Y) / 680.0, 0.0, 0.85))
		_underwater_draw.draw_circle(Vector2(mx, my), float(m["r"]), Color(0.92, 0.99, 0.96, a))

	# 2. Ambient Translucent Silver Baitfish Schools!
	for sc in baitfish_schools:
		var spos: Vector2 = sc["pos"]
		if absf(spos.x - cam_x) > 460.0:
			continue
		var dir := float(sc["dir"])
		var scatter_spread := 1.0 + float(sc["scatter"]) * 2.2
		for mb in sc["members"]:
			var off: Vector2 = mb["off"] * scatter_spread
			var ph := float(mb["phase"])
			var fp := spos + off + Vector2(sin(t * 4.0 + ph) * 6.0, cos(t * 3.0 + ph) * 4.0)
			var col := Color(0.84, 0.96, 0.98, 0.34)
			_underwater_draw.draw_line(fp - Vector2(dir * 7.0, 0), fp + Vector2(dir * 7.0, 0), col, 3.2)
			_underwater_draw.draw_line(fp - Vector2(dir * 8.0, 0), fp - Vector2(dir * 12.0, -3.5), col, 1.8)
			_underwater_draw.draw_line(fp - Vector2(dir * 8.0, 0), fp - Vector2(dir * 12.0, 3.5), col, 1.8)

	# 3. Layered Curved Underwater Seabed Ridges
	var back_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var front_pts := PackedVector2Array()
	var start_x := cam_x - 460.0
	var end_x := cam_x + 460.0
	var x := start_x
	while x <= end_x + 46.0:
		back_pts.append(Vector2(x, SEABED_Y - 125.0 + sin(x * 0.0042) * 44.0 + cos(x * 0.009) * 22.0))
		mid_pts.append(Vector2(x, SEABED_Y - 62.0 + sin(x * 0.0065 + 1.3) * 28.0 + cos(x * 0.014) * 12.0))
		front_pts.append(Vector2(x, SEABED_Y - 16.0 + sin(x * 0.011 + 2.4) * 14.0))
		x += 46.0
	for arr in [back_pts, mid_pts, front_pts]:
		arr.append(Vector2(end_x + 46.0, SEABED_Y + 260.0))
		arr.append(Vector2(start_x, SEABED_Y + 260.0))

	_underwater_draw.draw_colored_polygon(back_pts, w_deep.lerp(bed_col, 0.25).darkened(0.18))
	_underwater_draw.draw_colored_polygon(mid_pts, w_deep.lerp(bed_col, 0.52).darkened(0.14))
	_underwater_draw.draw_colored_polygon(front_pts, bed_col.darkened(0.24))

	for pr in seabed_props:
		var px := float(pr["x"])
		if absf(px - cam_x) > 480.0:
			continue
		var sz := float(pr["size"])
		var kind := String(pr["kind"])
		var base_y := SEABED_Y - 18.0 + sin(px * 0.011 + 2.4) * 12.0
		match kind:
			"boulder", "pebbles":
				_underwater_draw.draw_circle(Vector2(px + 6, base_y + 4), 32.0 * sz, bed_col.darkened(0.45))
				_underwater_draw.draw_circle(Vector2(px, base_y), 30.0 * sz, bed_col.darkened(0.18))
				_underwater_draw.draw_circle(Vector2(px - 8.0 * sz, base_y - 10.0 * sz), 15.0 * sz, bed_col.lightened(0.14))
			"sunken_branch":
				var p0 := Vector2(px - 52.0 * sz, base_y + 6.0)
				var p1 := Vector2(px + 42.0 * sz, base_y - 26.0 * sz)
				_underwater_draw.draw_line(p0, p1, Color("#3A2D22"), 12.0 * sz)
				_underwater_draw.draw_line(p0 + Vector2(0, -3), p1 + Vector2(0, -3), Color("#5E4B39"), 5.0 * sz)
			"mangrove_arch":
				for r_i in range(-2, 3):
					var root_pts := PackedVector2Array()
					for s_i in range(7):
						var frac := float(s_i) / 6.0
						root_pts.append(Vector2(px + r_i * lerpf(6.0, 34.0 * sz, pow(frac, 1.3)) + sin(frac * PI) * r_i * 12.0, lerpf(WATER_Y + 2.0, base_y + 20.0, frac)))
					_underwater_draw.draw_polyline(root_pts, Color(0.24, 0.21, 0.14, 0.55), 7.0, true)
			"coral_cluster", "coral_fan":
				var c_col := Color("#E87664") if float(pr["hue"]) < 0.45 else (Color("#E6A94C") if float(pr["hue"]) < 0.78 else Color("#9E77C9"))
				for b_i in range(-2, 3):
					var ang := -PI * 0.5 + b_i * 0.32
					var tip := Vector2(px, base_y) + Vector2(cos(ang), sin(ang)) * (52.0 * sz)
					_underwater_draw.draw_line(Vector2(px, base_y), tip, c_col.darkened(0.12), 10.0 * sz)
					_underwater_draw.draw_circle(tip, 10.0 * sz, c_col.lightened(0.15))
			_:
				for blade in range(-2, 3):
					var bx := px + blade * 11.0
					var bh := (78.0 + absf(float(blade) - 0.5) * -12.0) * sz
					var pts := PackedVector2Array()
					for s_i in range(6):
						var frac := float(s_i) / 5.0
						pts.append(Vector2(bx + sin(t * 1.7 + px * 0.04 + blade * 0.9 + frac * 1.8) * 18.0 * frac, base_y - bh * frac))
					_underwater_draw.draw_polyline(pts, Color(0.16, 0.48, 0.36, 0.78), 5.0 * sz, true)


func _draw_foreground_fx() -> void:
	var cam_x := _camera.position.x
	var t := Time.get_ticks_msec() * 0.001
	var tname := get_time_name()

	# 1. Celestial Sun / Moon & Night Stars
	if tname == "Night":
		for st in stars:
			var tw := 0.45 + 0.55 * sin(t * 2.2 + float(st["phase"]))
			_foreground_draw.draw_circle(Vector2(cam_x + float(st["x"]), float(st["y"])), float(st["r"]), Color(0.95, 0.98, 1.0, tw * 0.85))
		var moon_p := Vector2(cam_x + 210.0, 145.0)
		_foreground_draw.draw_circle(moon_p, 48.0, Color(0.85, 0.92, 1.0, 0.14))
		_foreground_draw.draw_circle(moon_p, 24.0, Color(0.98, 0.96, 0.84, 0.92))
	elif tname in ["Morning", "Dusk"]:
		var sun_p := Vector2(cam_x - 190.0 if tname == "Morning" else cam_x + 190.0, 175.0)
		var sun_c := Color(1.0, 0.92, 0.65) if tname == "Morning" else Color(1.0, 0.66, 0.42)
		_foreground_draw.draw_circle(sun_p, 74.0, Color(sun_c.r, sun_c.g, sun_c.b, 0.14))
		_foreground_draw.draw_circle(sun_p, 40.0, Color(sun_c.r, sun_c.g, sun_c.b, 0.24))
		_foreground_draw.draw_circle(sun_p, 20.0, Color(1.0, 0.98, 0.88, 0.88))

	# 2. Warm Boat Bow Lantern Glow at Dusk & Night!
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.5
	if _cur_lantern_glow > 0.04:
		var lp := Vector2(boat_x + boat_facing * 88.0, BOAT_Y + 6.0 + bob)
		var pulse := 0.92 + 0.08 * sin(t * 5.2)
		var g := _cur_lantern_glow * pulse
		_foreground_draw.draw_circle(lp, 68.0, Color(1.0, 0.78, 0.34, 0.14 * g))
		_foreground_draw.draw_circle(lp, 34.0, Color(1.0, 0.84, 0.42, 0.26 * g))
		_foreground_draw.draw_circle(lp, 8.0, Color(1.0, 0.96, 0.78, 0.95 * g))
		# Warm shimmering amber reflection on dark water below lantern
		for r_i in range(4):
			var ry := WATER_Y + 12.0 + r_i * 11.0
			var rw := (36.0 - r_i * 6.0) + sin(t * 4.0 + r_i) * 6.0
			_foreground_draw.draw_line(Vector2(lp.x - rw, ry), Vector2(lp.x + rw, ry), Color(1.0, 0.82, 0.38, (0.38 - r_i * 0.08) * g), 3.0)

	# 3. Floating Drift Bottles (collectible world discoveries!)
	for b in drift_bottles:
		if bool(b["collected"]):
			continue
		var bx := float(b["x"])
		if absf(bx - cam_x) > 460.0:
			continue
		var by := WATER_Y - 2.0 + sin(t * 2.8 + float(b["phase"])) * 4.0
		_foreground_draw.draw_circle(Vector2(bx, by), 18.0, Color(0.95, 0.98, 0.72, 0.22 + 0.12 * sin(t * 4.0)))
		_foreground_draw.draw_rect(Rect2(bx - 6.0, by - 11.0, 12.0, 18.0), Color("#7BD4C2"))
		_foreground_draw.draw_rect(Rect2(bx - 3.5, by - 16.0, 7.0, 6.0), Color("#B87B44"))

	# 4. Delicate Boat Keel Foam & Wake
	var keel_y := WATER_Y + 1.0 + bob * 0.35
	var foam_pts := PackedVector2Array()
	for i in range(13):
		var frac := (float(i) / 12.0) * 2.0 - 1.0
		foam_pts.append(Vector2(boat_x + frac * 92.0, keel_y + sin(t * 4.5 + i * 0.9) * 2.2))
	_foreground_draw.draw_polyline(foam_pts, Color(0.96, 1.0, 0.99, 0.68), 3.6, true)

	if absf(boat_vel_x) > 25.0:
		var wake_dir := -signf(boat_vel_x)
		for w_i in range(3):
			var wx := boat_x + wake_dir * (95.0 + w_i * 28.0 + fmod(t * 80.0, 28.0))
			_foreground_draw.draw_arc(Vector2(wx, WATER_Y + 4.0), 14.0 + w_i * 6.0, 0.0, PI, 14, Color(0.95, 1.0, 1.0, 0.45 - w_i * 0.12), 2.2)

	# 5. Real-Time Expanding Surface Ripple Rings (from splashes, rain, popper!)
	for sr in surface_ripples:
		var u := clampf(float(sr["age"]) / float(sr["max_age"]), 0.0, 1.0)
		var rx := lerpf(10.0, 72.0, u)
		_foreground_draw.draw_arc(Vector2(float(sr["x"]), WATER_Y + 3.0), rx, 0.0, PI, 20, Color(0.96, 1.0, 1.0, (1.0 - u) * 0.62), 2.2)

	# 6. Dynamic Hotspots & Circling Seabirds
	for hs in hotspots:
		var hx := float(hs["x"])
		if absf(hx - cam_x) > 500.0:
			continue
		var phase := float(hs["phase"])
		for ring_i in range(3):
			var frac := fmod(t * 0.55 + phase + ring_i * 0.33, 1.0)
			_foreground_draw.draw_arc(Vector2(hx, WATER_Y + 4.0), lerpf(16.0, 82.0, frac), 0.0, PI, 22, Color(0.95, 1.0, 0.99, (1.0 - frac) * 0.68), 2.5)
		var birds := int(hs["bird_count"])
		for b_i in range(birds):
			var ang := t * 1.25 + phase + b_i * (TAU / float(birds))
			var bx := hx + cos(ang) * 66.0
			var by := 255.0 + sin(ang * 2.0) * 20.0 + b_i * 15.0
			var flap := sin(t * 8.5 + b_i * 2.1) * 5.5
			var bird_col := Color("#21363E") if tname != "Night" else Color("#C4DCE8")
			_foreground_draw.draw_line(Vector2(bx - 11.0, by - flap), Vector2(bx, by), bird_col, 2.6)
			_foreground_draw.draw_line(Vector2(bx, by), Vector2(bx + 11.0, by - flap), bird_col, 2.6)

	# 7. Animated Flexing Fishing Rod
	if fishing_state in ["AIMING", "CASTING", "LURE_ACTIVE", "BITE_WINDOW", "REEL_DUEL", "LANDING"]:
		var r_base := get_rod_base_world()
		var r_tip := get_rod_tip_world()
		var r_mid := (r_base + r_tip) * 0.5 + Vector2(0.0, -24.0)
		var rod_pts := PackedVector2Array()
		for i in range(9):
			var u := float(i) / 8.0
			var inv := 1.0 - u
			rod_pts.append(inv * inv * r_base + 2.0 * inv * u * r_mid + u * u * r_tip)
		_foreground_draw.draw_polyline(rod_pts, Color("#4E3320"), 4.2, true)
		_foreground_draw.draw_polyline(rod_pts, Color("#C49456"), 2.0, true)

	# 8. Aiming Arc Preview
	if fishing_state == "AIMING":
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var spd := lerpf(270.0, 520.0, aim_power) * float(rod_data.get("cast_power", 1.0))
		var rad := deg_to_rad(aim_angle_deg)
		var v0 := Vector2(cos(rad) * spd * boat_facing, -sin(rad) * spd)
		var origin := get_rod_tip_world()
		for step_i in range(1, 18):
			var dt := step_i * 0.055
			var pt := origin + v0 * dt + Vector2(0.0, 0.5 * 720.0 * dt * dt)
			if pt.y > WATER_Y + 6.0:
				_foreground_draw.draw_arc(Vector2(pt.x, WATER_Y + 2.0), 18.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.30, 0.94), 3.2)
				_foreground_draw.draw_circle(Vector2(pt.x, WATER_Y + 2.0), 7.5, Color(1.0, 0.96, 0.72, 0.94))
				break
			_foreground_draw.draw_circle(pt, 4.6, Color(1.0, 0.98, 0.88, 0.92))

	# 9. Curved Flexing Line, Lure & Timed (!) Strike Callout
	if fishing_state in ["CASTING", "LURE_ACTIVE", "BITE_WINDOW", "REEL_DUEL", "LANDING"]:
		var tip := get_rod_tip_world()
		var line_col := Color(0.97, 0.99, 0.97, 0.90)
		var sag := 26.0
		if fishing_state == "REEL_DUEL":
			var is_s := is_instance_valid(hooked_fish) and hooked_fish.is_surging
			line_col = Color("#FF594F") if (is_s or tension > safe_max) else Color("#48E5A8")
			sag = lerpf(40.0, 2.0, tension)
		elif fishing_state == "BITE_WINDOW":
			line_col = Color("#FFDA47")
			sag = 6.0
		var ctrl := (tip + lure_pos) * 0.5 + Vector2(0.0, sag)
		var curve_pts := PackedVector2Array()
		for s_i in range(15):
			var u := float(s_i) / 14.0
			var inv := 1.0 - u
			curve_pts.append(inv * inv * tip + 2.0 * inv * u * ctrl + u * u * lure_pos)
		_foreground_draw.draw_polyline(curve_pts, line_col, 2.8, true)

		if fishing_state in ["CASTING", "LURE_ACTIVE", "BITE_WINDOW"]:
			_foreground_draw.draw_circle(lure_pos, 8.5, Color("#E85D3B"))
			_foreground_draw.draw_circle(lure_pos + Vector2(0, -3), 4.5, Color("#FFF9ED"))
			if lure_twitch_pulse > 0.05:
				_foreground_draw.draw_arc(lure_pos, lerpf(58.0, 14.0, lure_twitch_pulse), 0.0, TAU, 24, Color(0.98, 1.0, 0.86, lure_twitch_pulse * 0.85), 2.8)

		if fishing_state == "BITE_WINDOW":
			var bp := lure_pos + Vector2(0.0, -48.0)
			var pulse := 1.0 + 0.14 * sin(t * 28.0)
			var ring_frac := clampf(_strike_window_timer / STRIKE_WINDOW_MAX, 0.0, 1.0)
			_foreground_draw.draw_circle(bp, 28.0 * pulse, Color("#FF4D3D"))
			_foreground_draw.draw_arc(bp, 34.0 * pulse, -PI * 0.5, -PI * 0.5 + TAU * ring_frac, 28, Color("#FFE45E"), 5.0)
			_foreground_draw.draw_line(bp + Vector2(0, -14), bp + Vector2(0, 4), Color.WHITE, 6.0)
			_foreground_draw.draw_circle(bp + Vector2(0, 13), 3.6, Color.WHITE)

	# 10. Sonar Pulse Wave
	if _sonar_ping_timer > 0.0:
		var prog := 1.0 - (_sonar_ping_timer / 3.6)
		_foreground_draw.draw_arc(Vector2(boat_x, WATER_Y + 14.0), prog * 620.0, 0.08, PI - 0.08, 40, Color(0.32, 0.95, 0.88, (1.0 - prog) * 0.78), 3.6)

	# 11. Motion-Aligned Droplet Streak Splashes & Bubbles
	for pt in particles:
		var alpha := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		if pt["kind"] == "splash":
			var vel: Vector2 = pt["vel"]
			var p_end: Vector2 = pt["pos"] - vel.normalized() * clampf(vel.length() * 0.045, 5.0, 18.0)
			_foreground_draw.draw_line(pt["pos"], p_end, Color(0.95, 1.0, 1.0, alpha * 0.92), float(pt["size"]) * 0.85)
		else:
			_foreground_draw.draw_arc(pt["pos"], float(pt["size"]), 0.0, TAU, 14, Color(0.90, 0.99, 1.0, alpha * 0.82), 1.8)

	# 12. Weather Overlays
	var wname := get_weather_name()
	if wname == "Rain":
		for rd in rain_drops:
			var p1 := Vector2(cam_x + float(rd["x"]), float(rd["y"]))
			_foreground_draw.draw_line(p1, p1 + Vector2(-4.0, float(rd["len"])), Color(0.84, 0.94, 1.0, 0.48), 1.8)
	elif wname == "Mist":
		_foreground_draw.draw_rect(Rect2(cam_x - 460.0, WATER_Y - 82.0, 920.0, 96.0), Color(0.94, 0.97, 0.99, 0.24))
