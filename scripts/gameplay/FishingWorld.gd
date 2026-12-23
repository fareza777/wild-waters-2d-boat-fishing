extends Node2D
class_name FishingWorld
## Complete Paket D + E Overhauled 2D Open-Water Fishing World (Portrait 720x1280):
## - Dynamic Camera Follow (deep lure pan + duel zoom 1.07x + landing zoom 1.12x)
## - Dramatic 0.38x Slow-Motion Trophy/Giant/Morph Boat-Landing Leap + Starburst Sparkles
## - Foreground Underwater Diorama Parallax (1.15x) + Biome Wildlife (Dragonflies, Mist, Crabs, Dolphins & Sea Turtle)
## - Physical Boat Pitch Lean under Heavy Fish Pull + Hull Paint Tint + Brass Expedition Lantern
## - Physical Wooden Harbor Pier (x = 340) + Living Ecology (Predators Chasing Baitfish + Current Drift)

signal state_changed(new_state: String)
signal environment_changed(time_name: String, weather_name: String, biome_name: String)
signal lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool)
signal duel_updated(tension: float, safe_min: float, safe_max: float, progress: float, dist_m: float, is_surging: bool, fish_hint: String, counter_ready: bool, snag_risk: bool)
signal near_pier_changed(is_near: bool)
signal fish_caught(catch_item: Dictionary, record_info: Dictionary)
signal fish_escaped(reason: String)
signal status_banner_requested(msg: String)

const WATER_Y := 472.0
const SEABED_Y := 1125.0
const BOAT_Y := 406.0
const PIER_X := 340.0
const STRIKE_WINDOW_MAX := 1.55
const LANDING_DURATION := 0.56

const BOTTLE_FACTS := [
	"Marine Fact: Parrotfish grind coral algae into hundreds of kg of white beach sand each year!",
	"River Fact: Rainbow trout sense tiny currents through their lateral line organ.",
	"Estuary Fact: Archerfish fire precise water jets up to 2m to knock insects off mangrove leaves!",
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
var _boat_pull_lean: float = 0.0
var _was_near_pier: bool = false

var time_index: int = 0
var weather_index: int = 0
var _env_timer: float = 0.0
const PHASE_DURATION := 95.0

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

var _biting_fish: SwimmingFish = null
var _nibbles_left: int = 0
var _nibble_timer: float = 0.0
var _strike_window_timer: float = 0.0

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

# Boat Landing Arc & Slow-Motion Trophy Leap
var _landing_timer: float = 0.0
var _landing_start_pos: Vector2 = Vector2.ZERO
var _landing_catch_item: Dictionary = {}
var _landing_slowmo: bool = false

# World Actors & Biome Wildlife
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
var wildlife: Array[Dictionary] = []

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
var _diorama_fg: Node2D


func _ready() -> void:
	_build_scene_layers()
	load_biome(String(SaveManager.data.get("current_biome", "emerald_river")))
	SaveManager.gear_changed.connect(_on_gear_changed)
	SaveManager.biome_changed.connect(load_biome)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _build_scene_layers() -> void:
	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)

	_sky_rect = ColorRect.new()
	_sky_rect.z_index = -26
	add_child(_sky_rect)

	_far_ridge_draw = Node2D.new()
	_far_ridge_draw.z_index = -23
	add_child(_far_ridge_draw)
	_far_ridge_draw.draw.connect(_draw_far_parallax)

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
	add_child(_boat_reflection)

	_boat_sprite = Sprite2D.new()
	_boat_sprite.z_index = 4
	_boat_sprite.scale = Vector2(0.84, 0.84)
	add_child(_boat_sprite)

	_foreground_draw = Node2D.new()
	_foreground_draw.z_index = 6
	add_child(_foreground_draw)
	_foreground_draw.draw.connect(_draw_foreground_fx)

	# Foreground 1.15x Underwater Diorama Silhouette Layer!
	_diorama_fg = Node2D.new()
	_diorama_fg.z_index = 8
	add_child(_diorama_fg)
	_diorama_fg.draw.connect(_draw_diorama_foreground)

	_init_atmosphere()


func _init_atmosphere() -> void:
	stars.clear()
	for _i in range(34):
		stars.append({"x": randf_range(-380.0, 380.0), "y": randf_range(16.0, 118.0), "r": randf_range(1.1, 2.3), "phase": randf() * TAU})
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
	_was_near_pier = false
	near_pier_changed.emit(false)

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
	_water_rect.size = Vector2(world_width + 1800.0, SEABED_Y - WATER_Y + 420.0)
	_surface_rect.position = Vector2(-900.0, WATER_Y - 4.0)
	_surface_rect.size = Vector2(world_width + 1800.0, 36.0)

	_refresh_boat_sprite()
	_generate_seabed_props()
	_generate_hotspots()
	_generate_baitfish_bottles_wildlife()
	_populate_fishes()
	_compute_environment_targets(true)

	AudioManager.set_biome_ambience(String(current_biome.get("ambience", "")))
	environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "Wild Waters")))


func _on_gear_changed() -> void:
	_refresh_boat_sprite()


func _refresh_boat_sprite() -> void:
	var tier := SaveManager.get_gear_level("boats")
	var tex := GameDatabase.get_boat_texture(tier)
	var paint := SaveManager.get_boat_paint_tint()
	_boat_sprite.texture = tex
	_boat_reflection.texture = tex
	_boat_sprite.modulate = paint
	_boat_reflection.modulate = Color(paint.r * 0.82, paint.g * 0.95, paint.b * 0.94, 0.24)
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
	var step := (world_width - 900.0) / maxf(1.0, float(count))
	for i in range(count):
		hotspots.append({"x": 580.0 + step * i + randf_range(40.0, maxf(60.0, step - 60.0)), "radius": 150.0, "phase": randf() * TAU, "bird_count": randi_range(2, 3)})


func _generate_baitfish_bottles_wildlife() -> void:
	baitfish_schools.clear()
	for i in range(4):
		var members: Array = []
		for _m in range(9):
			members.append({"off": Vector2(randf_range(-42.0, 42.0), randf_range(-20.0, 20.0)), "phase": randf() * TAU})
		baitfish_schools.append({
			"pos": Vector2(randf_range(500.0, world_width - 350.0), randf_range(WATER_Y + 75.0, WATER_Y + 340.0)),
			"dir": 1.0 if (i % 2 == 0) else -1.0,
			"speed": randf_range(36.0, 54.0),
			"scatter": 0.0,
			"members": members
		})
	drift_bottles.clear()
	for _i in range(3):
		drift_bottles.append({"x": randf_range(620.0, world_width - 420.0), "phase": randf() * TAU, "collected": false})

	# Biome-specific background storytelling wildlife!
	wildlife.clear()
	var bid := String(current_biome.get("id", "emerald_river"))
	if bid == "emerald_river":
		for _i in range(6):
			wildlife.append({"kind": "dragonfly", "x": randf_range(350.0, world_width - 300.0), "y": randf_range(350.0, 445.0), "phase": randf() * TAU})
		for _i in range(7):
			wildlife.append({"kind": "leaf", "x": randf_range(300.0, world_width - 300.0), "phase": randf() * TAU})
	elif bid == "misty_lake":
		for _i in range(7):
			wildlife.append({"kind": "mist_band", "x": randf_range(200.0, world_width - 200.0), "y": randf_range(385.0, 455.0), "w": randf_range(220.0, 380.0), "phase": randf() * TAU})
	elif bid == "mangrove_estuary":
		for _i in range(6):
			wildlife.append({"kind": "crab", "x": randf_range(350.0, world_width - 350.0), "dir": 1.0 if randf() > 0.5 else -1.0, "phase": randf() * TAU})
	else: # coral_coast
		wildlife.append({"kind": "turtle", "x": randf_range(700.0, world_width - 700.0), "y": WATER_Y + 340.0, "dir": 1.0, "phase": 0.0})
		wildlife.append({"kind": "dolphin", "x": randf_range(800.0, world_width - 800.0), "timer": randf_range(2.0, 5.5), "leap": 0.0})


func _populate_fishes() -> void:
	for f in fishes:
		if is_instance_valid(f):
			f.queue_free()
	fishes.clear()
	for _i in range(26):
		_spawn_one_fish(randf_range(440.0, world_width - 220.0))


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
	fish.setup(sp, preview, Vector2(spawn_x, randf_range(y_min, y_max)), 420.0, world_width - 160.0)
	fishes.append(fish)


func is_x_in_hotspot(x_pos: float) -> bool:
	for hs in hotspots:
		if absf(x_pos - float(hs["x"])) <= float(hs["radius"]):
			return true
	return false


func is_near_pier() -> bool:
	return absf(boat_x - PIER_X) <= 185.0


func get_current_drift_px() -> float:
	var bid := String(current_biome.get("id", "emerald_river"))
	if bid == "emerald_river":
		return 18.0
	elif bid == "mangrove_estuary":
		return 12.0
	return 0.0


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
			lantern = 0.78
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
		lure_pos.y = WATER_Y + 12.0
		lure_pos.x -= boat_facing * 22.0
		_spawn_splash(Vector2(lure_pos.x, WATER_Y), 8, false)
		AudioManager.play_sfx("splash", 0.14)
	elif lure_id == "crankbait":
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
	Engine.time_scale = 1.0
	for f in fishes:
		if is_instance_valid(f):
			f.release_interest()
	_biting_fish = null
	hooked_fish = null
	is_reeling = false
	fast_sinking = false
	_drag_aiming = false
	_landing_slowmo = false
	_counter_window_timer = 0.0
	_boat_pull_lean = 0.0
	lure_in_water = false
	fishing_state = "SAILING"
	state_changed.emit(fishing_state)


func _spawn_splash(pos: Vector2, count: int = 14, strong: bool = false, gold_sparkle: bool = false) -> void:
	_spawn_surface_ripple(pos.x)
	for sc in baitfish_schools:
		if (sc["pos"] as Vector2).distance_to(pos) < 260.0:
			sc["scatter"] = 1.0
	for _i in range(count):
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var spd := randf_range(105.0, 295.0 if strong else 175.0)
		particles.append({
			"kind": "gold" if (gold_sparkle and randf() < 0.45) else "splash",
			"pos": pos + Vector2(randf_range(-14.0, 14.0), 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"life": randf_range(0.38, 0.82),
			"max_life": 0.82,
			"size": randf_range(3.2, 6.8 if strong else 4.2)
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
	_step_ecology_and_wildlife(delta)
	_step_particles_and_weather(delta)
	_update_camera_and_shaders(delta)
	_far_ridge_draw.queue_redraw()
	_underwater_draw.queue_redraw()
	_foreground_draw.queue_redraw()
	_diorama_fg.queue_redraw()


func _step_environment(delta: float) -> void:
	_env_timer += delta
	if _env_timer >= PHASE_DURATION:
		_env_timer = 0.0
		time_index = (time_index + 1) % GameDatabase.TIMES.size()
		if randf() < 0.45:
			weather_index = randi() % GameDatabase.WEATHERS.size()
		_compute_environment_targets(false)
		environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))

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

	boat_x = clampf(boat_x + boat_vel_x * delta, 300.0, world_width - 260.0)

	# Harbor Pier proximity signal!
	var near_now := is_near_pier() and fishing_state == "SAILING"
	if near_now != _was_near_pier:
		_was_near_pier = near_now
		near_pier_changed.emit(near_now)

	# Physical boat pitch lean under heavy fish pull during Reel Duel!
	var target_lean := 0.0
	if fishing_state == "REEL_DUEL" and is_instance_valid(hooked_fish):
		var side := signf(hooked_fish.position.x - boat_x)
		var f_pow := float(hooked_fish.species.get("fight_power", 1.0))
		target_lean = side * clampf(tension * 0.075 * (0.7 + f_pow * 0.25), -0.14, 0.14)
	elif fishing_state == "AIMING":
		target_lean = -boat_facing * 0.045
	_boat_pull_lean = lerpf(_boat_pull_lean, target_lean, delta * 6.0)

	var t := Time.get_ticks_msec() * 0.001
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.5 + absf(_boat_pull_lean) * 26.0
	var rot := sin(t * 1.7) * 0.025 + clampf(boat_vel_x * 0.00018, -0.045, 0.045) + _boat_pull_lean
	_boat_sprite.position = Vector2(boat_x, BOAT_Y + bob)
	_boat_sprite.rotation = rot
	_boat_reflection.position = Vector2(boat_x, WATER_Y + 34.0 - bob * 0.6)
	_boat_reflection.rotation = -rot


func _step_ecology_and_wildlife(delta: float) -> void:
	# Living Ecology: Predators patrolling near baitfish schools trigger dramatic silver scatters!
	for sc in baitfish_schools:
		sc["scatter"] = maxf(0.0, float(sc["scatter"]) - delta * 0.85)
		var pos: Vector2 = sc["pos"]
		for f in fishes:
			if is_instance_valid(f) and f.state == "patrol" and float(f.species.get("fight_power", 1.0)) >= 1.4:
				if f.position.distance_to(pos) < 135.0:
					sc["scatter"] = 1.0
					break
		var spd := float(sc["speed"]) * (2.6 if float(sc["scatter"]) > 0.2 else 1.0)
		pos.x += float(sc["dir"]) * spd * delta
		if pos.x < 440.0:
			sc["dir"] = 1.0
		elif pos.x > world_width - 180.0:
			sc["dir"] = -1.0
		sc["pos"] = pos

	# Drift bottles
	for b in drift_bottles:
		if bool(b["collected"]):
			continue
		b["x"] = float(b["x"]) + (get_current_drift_px() * 0.35 + sin(Time.get_ticks_msec() * 0.0004 + float(b["phase"])) * 6.0) * delta
		if absf(float(b["x"]) - boat_x) < 92.0:
			b["collected"] = true
			var bonus := randi_range(35, 65)
			SaveManager.add_coins(bonus)
			SaveManager.advance_daily_missions("skill_bonus", 1)
			AudioManager.play_sfx("bottle")
			AudioManager.haptic(25)
			status_banner_requested.emit("Drift Bottle (+%d Coins): %s" % [bonus, BOTTLE_FACTS.pick_random()])

	# Biome-specific wildlife animations
	for w in wildlife:
		match String(w["kind"]):
			"leaf":
				w["x"] = float(w["x"]) + 16.0 * delta
				if float(w["x"]) > world_width - 200.0:
					w["x"] = 400.0
			"mist_band":
				w["x"] = float(w["x"]) + 10.0 * delta
				if float(w["x"]) > world_width:
					w["x"] = 200.0
			"crab":
				w["x"] = float(w["x"]) + float(w["dir"]) * 22.0 * delta
				if randf() < delta * 0.4:
					w["dir"] = -float(w["dir"])
			"turtle":
				w["x"] = float(w["x"]) + float(w["dir"]) * 28.0 * delta
				if float(w["x"]) < 500.0:
					w["dir"] = 1.0
				elif float(w["x"]) > world_width - 500.0:
					w["dir"] = -1.0
			"dolphin":
				if float(w["leap"]) > 0.0:
					w["leap"] = maxf(0.0, float(w["leap"]) - delta * 0.85)
				else:
					w["timer"] = float(w["timer"]) - delta
					if float(w["timer"]) <= 0.0:
						w["x"] = clampf(boat_x + randf_range(-240.0, 260.0), 600.0, world_width - 600.0)
						w["leap"] = 1.0
						w["timer"] = randf_range(7.0, 13.0)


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

		# Gentle natural river/estuary Current Drift!
		if _biting_fish == null:
			var drift := get_current_drift_px()
			if drift != 0.0:
				lure_pos.x = clampf(lure_pos.x + drift * delta, boat_x - 320.0, boat_x + 320.0)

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
			if get_time_name() == "Night" and SaveManager.has_brass_lantern():
				bite_bonus *= 1.15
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
		_counter_window_timer = 0.95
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
		tension += 0.14 * delta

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
	_camera_shake = 6.5

	# Dramatic 0.38x Slow-Motion Splash Leap for Trophy, Giant, Rare Morph, or Legendary catches!
	var is_big := (
		String(_landing_catch_item.get("size_tier", "")) in ["Trophy", "Giant"]
		or String(_landing_catch_item.get("morph_id", "standard")) != "standard"
		or String(_landing_catch_item.get("rarity", "")) == "Legendary"
	)
	_landing_slowmo = is_big
	if is_big:
		Engine.time_scale = 0.38

	_spawn_splash(Vector2(_landing_start_pos.x, WATER_Y), 30 if is_big else 22, true, is_big)
	AudioManager.play_sfx("splash")
	AudioManager.play_sfx("catch")
	AudioManager.haptic(55)
	state_changed.emit(fishing_state)


func _step_landing_arc(delta: float) -> void:
	# Advance landing timer using unscaled real-time pace so slow-mo lasts crisp ~0.48s real-time!
	var real_dt := delta / maxf(0.1, Engine.time_scale)
	_landing_timer += real_dt
	var u := clampf(_landing_timer / LANDING_DURATION, 0.0, 1.0)
	if _landing_slowmo and u > 0.72:
		Engine.time_scale = lerpf(Engine.time_scale, 1.0, real_dt * 12.0)

	var boat_deck := Vector2(boat_x, BOAT_Y + 6.0)
	var arc_pos := _landing_start_pos.lerp(boat_deck, u)
	arc_pos.y -= sin(u * PI) * 155.0
	if is_instance_valid(hooked_fish):
		hooked_fish.position = arc_pos
		hooked_fish.rotation = lerpf(-0.4, 0.5, u)
	lure_pos = arc_pos

	if u >= 1.0:
		Engine.time_scale = 1.0
		_landing_slowmo = false
		if is_instance_valid(hooked_fish):
			hooked_fish.queue_free()
			fishes.erase(hooked_fish)
		hooked_fish = null
		var record_info := SaveManager.record_catch(_landing_catch_item, false)
		SaveManager.advance_daily_missions("any_catch", 1)
		if _caught_in_hotspot:
			SaveManager.advance_daily_missions("hotspot_catch", 1)
		if _caught_depth_zone == "Deep":
			SaveManager.advance_daily_missions("deep_catch", 1)
		if String(_landing_catch_item.get("size_tier", "")) in ["Trophy", "Giant"]:
			SaveManager.advance_daily_missions("trophy_catch", 1)
		SaveManager.check_specimen_bounty(_landing_catch_item, _caught_depth_zone)
		cancel_fishing_silently()
		_spawn_one_fish(clampf(boat_x + randf_range(-520.0, 520.0), 440.0, world_width - 220.0))
		fish_caught.emit(_landing_catch_item, record_info)


func _finish_duel_escape(reason: String) -> void:
	Engine.time_scale = 1.0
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
		if pt["kind"] in ["splash", "gold"]:
			pt["vel"] = Vector2(pt["vel"].x, pt["vel"].y + 560.0 * delta)
		pt["pos"] = pt["pos"] + pt["vel"] * delta
		if pt["kind"] == "bubble" and pt["pos"].y <= WATER_Y + 6.0:
			particles.remove_at(i)


func _update_camera_and_shaders(delta: float) -> void:
	var target_x := boat_x
	var target_y := 640.0
	var target_zoom := 1.0

	if fishing_state in ["CASTING", "LURE_ACTIVE", "BITE_WINDOW"]:
		target_x = lerpf(boat_x, lure_pos.x, 0.36)
		# Smoothly pan down up to +105px when sinking deep!
		var depth_f := clampf((lure_pos.y - WATER_Y) / 560.0, 0.0, 1.0)
		target_y = 640.0 + depth_f * 105.0
	elif fishing_state == "REEL_DUEL":
		target_x = lerpf(boat_x, lure_pos.x, 0.42)
		var depth_f := clampf((lure_pos.y - WATER_Y) / 560.0, 0.0, 1.0)
		target_y = 640.0 + depth_f * 85.0
		target_zoom = 1.07
	elif fishing_state == "LANDING":
		target_x = lerpf(boat_x, lure_pos.x, 0.35)
		target_y = 610.0
		target_zoom = 1.12

	target_x = clampf(target_x, 360.0, maxf(360.0, world_width - 360.0))
	var shake_off := Vector2(randf_range(-_camera_shake, _camera_shake), randf_range(-_camera_shake, _camera_shake)) if _camera_shake > 0.2 else Vector2.ZERO
	_camera.position = _camera.position.lerp(Vector2(target_x, target_y), minf(1.0, delta * 5.0)) + shake_off
	var z := lerpf(_camera.zoom.x, target_zoom, minf(1.0, delta * 3.8))
	_camera.zoom = Vector2(z, z)

	_bg_layer.position.x = (_camera.position.x - 920.0) * 0.42
	_water_mat.set_shader_parameter("world_scroll", _camera.position.x)
	_surface_mat.set_shader_parameter("world_scroll", _camera.position.x)


func _draw_far_parallax() -> void:
	var cam_x := _camera.position.x
	var shift := cam_x * 0.82
	var pts := PackedVector2Array()
	var sx := cam_x - 460.0
	var ex := cam_x + 460.0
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

	# Physical Wooden Harbor Pier & Hanging Lantern Post (drawn behind boat so boat moors cleanly alongside)
	if absf(PIER_X - cam_x) < 520.0:
		var px0 := 40.0
		var px1 := PIER_X + 18.0
		var deck_y := WATER_Y - 46.0
		# Timber pilings with highlight, shadow & underwater fade
		for post_x in [110.0, 220.0, 330.0]:
			_underwater_draw.draw_rect(Rect2(post_x - 11.0, deck_y - 16.0, 22.0, 226.0), Color("#3D2B1C"))
			_underwater_draw.draw_rect(Rect2(post_x - 9.0, deck_y - 14.0, 14.0, WATER_Y - deck_y + 14.0), Color("#5E432C"))
			_underwater_draw.draw_rect(Rect2(post_x - 7.0, deck_y - 14.0, 4.0, WATER_Y - deck_y + 14.0), Color("#7D5B3E"))
			# Rope wrap near mooring post top
			_underwater_draw.draw_rect(Rect2(post_x - 12.0, deck_y - 11.0, 24.0, 5.0), Color("#C2A06B"))
			# Submerged darkened piling tint & waterline foam ring
			_underwater_draw.draw_rect(Rect2(post_x - 11.0, WATER_Y, 22.0, 175.0), Color(0.08, 0.22, 0.22, 0.62))
			_underwater_draw.draw_line(Vector2(post_x - 15.0, WATER_Y + 2.0), Vector2(post_x + 15.0, WATER_Y + 2.0), Color(0.95, 1.0, 0.99, 0.55), 2.5)
		# Cross-brace timber beam under deck
		_underwater_draw.draw_rect(Rect2(px0, deck_y + 5.0, px1 - px0 - 6.0, 8.0), Color("#4A3422"))
		# Planked wooden deck with individual slat seams
		_underwater_draw.draw_rect(Rect2(px0, deck_y - 10.0, px1 - px0, 17.0), Color("#7D5634"))
		_underwater_draw.draw_rect(Rect2(px0, deck_y - 10.0, px1 - px0, 5.0), Color("#A97B4F"))
		var plank_x := px0 + 18.0
		while plank_x < px1 - 6.0:
			_underwater_draw.draw_line(Vector2(plank_x, deck_y - 10.0), Vector2(plank_x, deck_y + 6.0), Color("#4E3520"), 1.6)
			plank_x += 22.0
		# Classic crooked wooden post + iron arm + swaying hanging lantern
		var post_base_x := px1 - 24.0
		var post_top := Vector2(post_base_x, deck_y - 90.0)
		var arm_tip := Vector2(post_base_x + 22.0, deck_y - 84.0)
		_underwater_draw.draw_line(Vector2(post_base_x, deck_y - 10.0), post_top, Color("#3E2B1C"), 7.0)
		_underwater_draw.draw_line(Vector2(post_base_x - 1.5, deck_y - 10.0), post_top + Vector2(-1.5, 2.0), Color("#6B4C32"), 2.4)
		_underwater_draw.draw_line(post_top + Vector2(-2.0, 6.0), arm_tip, Color("#2E2623"), 4.0)
		_underwater_draw.draw_line(post_top + Vector2(0.0, 22.0), post_top + Vector2(14.0, 6.0), Color("#2E2623"), 2.6)
		var sway := sin(t * 1.7) * 2.2
		var lp := Vector2(arm_tip.x + sway, arm_tip.y + 16.0)
		# Lantern chain, iron hood, glass cage & finial
		_underwater_draw.draw_line(arm_tip, lp + Vector2(0.0, -9.0), Color("#2E2623"), 2.0)
		var glow_str := 0.25 + _cur_lantern_glow * 0.75
		var flicker := 0.94 + 0.06 * sin(t * 6.5)
		if glow_str > 0.28:
			_underwater_draw.draw_circle(lp, 44.0 * glow_str, Color(1.0, 0.78, 0.34, 0.10 * glow_str * flicker))
			_underwater_draw.draw_circle(lp, 22.0 * glow_str, Color(1.0, 0.86, 0.48, 0.22 * glow_str * flicker))
		# Glass core
		var glass_col := Color("#FFF0A6").lerp(Color("#D6DFDB"), 1.0 - glow_str)
		_underwater_draw.draw_rect(Rect2(lp.x - 5.5, lp.y - 6.0, 11.0, 13.0), glass_col)
		# Iron lantern roof cap, frame & base
		var hood := PackedVector2Array([lp + Vector2(-9.0, -5.0), lp + Vector2(9.0, -5.0), lp + Vector2(0.0, -12.0)])
		_underwater_draw.draw_colored_polygon(hood, Color("#292321"))
		_underwater_draw.draw_rect(Rect2(lp.x - 7.0, lp.y + 6.5, 14.0, 3.5), Color("#292321"))
		_underwater_draw.draw_line(lp + Vector2(-5.5, -5.0), lp + Vector2(-5.5, 7.0), Color("#292321"), 1.6)
		_underwater_draw.draw_line(lp + Vector2(5.5, -5.0), lp + Vector2(5.5, 7.0), Color("#292321"), 1.6)
		# Soft warm lantern shimmer on water at Dusk/Night
		if _cur_lantern_glow > 0.1:
			for sh_i in range(3):
				var sy := WATER_Y + 14.0 + sh_i * 12.0
				var sw := 20.0 - sh_i * 4.5 + sin(t * 3.8 + sh_i) * 4.0
				_underwater_draw.draw_line(Vector2(lp.x - sw, sy), Vector2(lp.x + sw, sy), Color(1.0, 0.82, 0.40, (0.28 - sh_i * 0.07) * _cur_lantern_glow), 2.5)

	for m in motes:
		var mx := cam_x + float(m["x"]) + sin(t * 0.6 + float(m["phase"])) * 18.0
		var my := float(m["y"]) + cos(t * 0.45 + float(m["phase"])) * 12.0
		var a := (0.16 + 0.14 * sin(t * 1.4 + float(m["phase"]))) * (1.0 - clampf((my - WATER_Y) / 680.0, 0.0, 0.85))
		_underwater_draw.draw_circle(Vector2(mx, my), float(m["r"]), Color(0.92, 0.99, 0.96, a))

	# Ambient baitfish schools
	for sc in baitfish_schools:
		var spos: Vector2 = sc["pos"]
		if absf(spos.x - cam_x) > 480.0:
			continue
		var dir := float(sc["dir"])
		var scatter_spread := 1.0 + float(sc["scatter"]) * 2.2
		for mb in sc["members"]:
			var off: Vector2 = mb["off"] * scatter_spread
			var ph := float(mb["phase"])
			var fp := spos + off + Vector2(sin(t * 4.0 + ph) * 6.0, cos(t * 3.0 + ph) * 4.0)
			var col := Color(0.84, 0.96, 0.98, 0.36)
			_underwater_draw.draw_line(fp - Vector2(dir * 7.0, 0), fp + Vector2(dir * 7.0, 0), col, 3.2)
			_underwater_draw.draw_line(fp - Vector2(dir * 8.0, 0), fp - Vector2(dir * 12.0, -3.5), col, 1.8)
			_underwater_draw.draw_line(fp - Vector2(dir * 8.0, 0), fp - Vector2(dir * 12.0, 3.5), col, 1.8)

	# Underwater wildlife: Coral Coast Sea Turtle & Mangrove Crabs!
	for w in wildlife:
		if String(w["kind"]) == "turtle":
			var tx := float(w["x"])
			if absf(tx - cam_x) < 480.0:
				var ty := float(w["y"]) + sin(t * 1.1) * 18.0
				var td := float(w["dir"])
				var tc := Color(0.06, 0.25, 0.34, 0.55)
				_underwater_draw.draw_circle(Vector2(tx, ty), 26.0, tc)
				_underwater_draw.draw_circle(Vector2(tx + td * 30.0, ty - 4.0), 10.0, tc)
				var flap := sin(t * 2.6) * 14.0
				_underwater_draw.draw_line(Vector2(tx + td * 8.0, ty + 8.0), Vector2(tx - td * 14.0, ty + 28.0 + flap), tc, 9.0)
		elif String(w["kind"]) == "crab":
			var cx := float(w["x"])
			if absf(cx - cam_x) < 480.0:
				var cy := SEABED_Y - 22.0
				_underwater_draw.draw_circle(Vector2(cx, cy), 9.0, Color("#B84A39"))
				for leg in [-1, 1]:
					_underwater_draw.draw_line(Vector2(cx + leg * 6, cy + 2), Vector2(cx + leg * 14, cy + 8), Color("#913426"), 2.5)

	# Layered curved seabed hills
	var back_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var front_pts := PackedVector2Array()
	var start_x := cam_x - 480.0
	var end_x := cam_x + 480.0
	var x := start_x
	while x <= end_x + 46.0:
		back_pts.append(Vector2(x, SEABED_Y - 125.0 + sin(x * 0.0042) * 44.0 + cos(x * 0.009) * 22.0))
		mid_pts.append(Vector2(x, SEABED_Y - 62.0 + sin(x * 0.0065 + 1.3) * 28.0 + cos(x * 0.014) * 12.0))
		front_pts.append(Vector2(x, SEABED_Y - 16.0 + sin(x * 0.011 + 2.4) * 14.0))
		x += 46.0
	for arr in [back_pts, mid_pts, front_pts]:
		arr.append(Vector2(end_x + 46.0, SEABED_Y + 340.0))
		arr.append(Vector2(start_x, SEABED_Y + 340.0))

	_underwater_draw.draw_colored_polygon(back_pts, w_deep.lerp(bed_col, 0.25).darkened(0.18))
	_underwater_draw.draw_colored_polygon(mid_pts, w_deep.lerp(bed_col, 0.52).darkened(0.14))
	_underwater_draw.draw_colored_polygon(front_pts, bed_col.darkened(0.24))

	for pr in seabed_props:
		var px := float(pr["x"])
		if absf(px - cam_x) > 500.0:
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

	# 1. Painterly Sky Atmosphere (No hard flat circles over hills/bridges!)
	var phase_u := clampf(_env_timer / PHASE_DURATION, 0.0, 1.0)
	var wname_sky := get_weather_name()
	var sky_clear_f := 0.35 if wname_sky in ["Overcast", "Rain"] else 1.0
	if tname == "Night":
		# Twinkling stars strictly in the upper sky band above the treeline
		for st in stars:
			var sy := float(st["y"])
			var edge_fade := clampf(1.0 - (sy - 72.0) / 52.0, 0.15, 1.0)
			var tw := 0.45 + 0.55 * sin(t * 2.1 + float(st["phase"]))
			_foreground_draw.draw_circle(Vector2(cam_x + float(st["x"]), sy), float(st["r"]), Color(0.95, 0.98, 1.0, tw * 0.72 * edge_fade * sky_clear_f))
		# Soft Crescent Moon in the open upper night sky drifting gently with time
		var moon_x := cam_x + lerpf(40.0, 130.0, phase_u)
		var moon_y := 162.0 - sin(phase_u * PI) * 14.0
		var moon_p := Vector2(moon_x, moon_y)
		_foreground_draw.draw_circle(moon_p, 42.0, Color(0.76, 0.88, 1.0, 0.08 * sky_clear_f))
		_foreground_draw.draw_circle(moon_p, 24.0, Color(0.88, 0.94, 1.0, 0.14 * sky_clear_f))
		# Guaranteed non-self-intersecting crescent polygon (outer circular arc + inner quadratic Bezier return)
		var cres_pts := PackedVector2Array()
		var r_out := 13.5
		var ang0 := PI * 0.36
		var ang1 := TAU - PI * 0.36
		for i in range(15):
			var a := lerpf(ang0, ang1, float(i) / 14.0)
			cres_pts.append(moon_p + Vector2(cos(a) * r_out, sin(a) * r_out))
		var p_end := cres_pts[cres_pts.size() - 1]
		var p_start := cres_pts[0]
		var p_ctrl := moon_p + Vector2(-7.2, 0.0)
		for i in range(1, 12):
			var u := float(i) / 12.0
			var inv := 1.0 - u
			cres_pts.append(inv * inv * p_end + 2.0 * inv * u * p_ctrl + u * u * p_start)
		_foreground_draw.draw_colored_polygon(cres_pts, Color(0.98, 0.97, 0.88, 0.90 * sky_clear_f))
	elif tname in ["Morning", "Dusk"] and sky_clear_f > 0.5:
		# Soft atmospheric sunlight wash & subtle golden sunbeams from upper corner (never overlaps hills as a flat dot)
		var beam_x := cam_x + (lerpf(-230.0, -140.0, phase_u) if tname == "Morning" else lerpf(140.0, 230.0, phase_u))
		var glow_c := Color(1.0, 0.92, 0.68) if tname == "Morning" else Color(1.0, 0.66, 0.38)
		var src := Vector2(beam_x, 38.0)
		_foreground_draw.draw_circle(src, 155.0, Color(glow_c.r, glow_c.g, glow_c.b, 0.09))
		_foreground_draw.draw_circle(src, 92.0, Color(glow_c.r, glow_c.g, glow_c.b, 0.11))
		var ray_dir := 1.0 if tname == "Morning" else -1.0
		for r_i in range(3):
			var spread := float(r_i - 1) * 58.0
			var ray_poly := PackedVector2Array([
				src + Vector2(spread * 0.25 - 12.0, 0.0),
				src + Vector2(spread * 0.25 + 14.0, 0.0),
				Vector2(beam_x + ray_dir * 165.0 + spread + 38.0, WATER_Y - 12.0),
				Vector2(beam_x + ray_dir * 165.0 + spread - 32.0, WATER_Y - 12.0)
			])
			_foreground_draw.draw_colored_polygon(ray_poly, Color(glow_c.r, glow_c.g, glow_c.b, 0.045))

	# 2. Harbor Pier is rendered cleanly behind boat in _underwater_draw!

	# 3. Above-Water Biome Wildlife (Dragonflies, Leaves, Mist Ribbons, Horizon Dolphins)
	for w in wildlife:
		match String(w["kind"]):
			"dragonfly":
				var dx := float(w["x"]) + sin(t * 2.2 + float(w["phase"])) * 32.0
				if absf(dx - cam_x) < 460.0:
					var dy := float(w["y"]) + cos(t * 3.8 + float(w["phase"])) * 10.0
					var wing := sin(t * 36.0) * 5.0
					_foreground_draw.draw_line(Vector2(dx - 8, dy), Vector2(dx + 8, dy), Color("#2CC4B5"), 2.4)
					_foreground_draw.draw_line(Vector2(dx, dy), Vector2(dx - 6, dy - 7 + wing), Color(0.85, 0.98, 1.0, 0.7), 1.8)
					_foreground_draw.draw_line(Vector2(dx, dy), Vector2(dx + 6, dy - 7 - wing), Color(0.85, 0.98, 1.0, 0.7), 1.8)
			"leaf":
				var lx := float(w["x"])
				if absf(lx - cam_x) < 460.0:
					var ly := WATER_Y + sin(t * 2.0 + float(w["phase"])) * 2.0
					_foreground_draw.draw_circle(Vector2(lx, ly), 5.0, Color("#C9963B"))
			"mist_band":
				var mx := float(w["x"])
				if absf(mx - cam_x) < 520.0:
					_foreground_draw.draw_rect(Rect2(mx - float(w["w"]) * 0.5, float(w["y"]), float(w["w"]), 22.0), Color(0.94, 0.98, 1.0, 0.16))
			"dolphin":
				if float(w["leap"]) > 0.0:
					var u := 1.0 - float(w["leap"])
					var dx := float(w["x"]) + (u - 0.5) * 140.0
					var dy := WATER_Y - 12.0 - sin(u * PI) * 76.0
					if absf(dx - cam_x) < 460.0:
						_foreground_draw.draw_arc(Vector2(dx, dy + 16.0), 22.0, PI * 1.1, PI * 1.9, 14, Color("#3B697D"), 7.0)

	# 4. Warm Boat Bow Lantern (Proper compact brass housing + soft warm glow; Upgraded Brass Lantern shines 1.55x wider!)
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.5
	if _cur_lantern_glow > 0.04:
		var lp := Vector2(boat_x + boat_facing * 88.0, BOAT_Y + 6.0 + bob)
		var mult := 1.55 if SaveManager.has_brass_lantern() else 1.0
		var g := _cur_lantern_glow * (0.92 + 0.08 * sin(t * 5.2))
		_foreground_draw.draw_circle(lp, 62.0 * mult, Color(1.0, 0.78, 0.34, 0.11 * g))
		_foreground_draw.draw_circle(lp, 28.0 * mult, Color(1.0, 0.84, 0.42, 0.22 * g))
		_foreground_draw.draw_rect(Rect2(lp.x - 4.0, lp.y - 5.0, 8.0, 9.0), Color(1.0, 0.94, 0.72, 0.95 * g))
		_foreground_draw.draw_rect(Rect2(lp.x - 5.5, lp.y - 7.5, 11.0, 3.0), Color("#3D2E1E"))
		_foreground_draw.draw_rect(Rect2(lp.x - 5.0, lp.y + 3.5, 10.0, 2.5), Color("#3D2E1E"))
		for r_i in range(4):
			var ry := WATER_Y + 12.0 + r_i * 11.0
			var rw := (34.0 * mult - r_i * 6.0) + sin(t * 4.0 + r_i) * 6.0
			_foreground_draw.draw_line(Vector2(lp.x - rw, ry), Vector2(lp.x + rw, ry), Color(1.0, 0.82, 0.38, (0.34 - r_i * 0.07) * g), 2.8)

	# 5. Floating Drift Bottles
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

	# 6. Keel Foam, Boat Wake & Surface Ripple Rings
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

	for sr in surface_ripples:
		var u := clampf(float(sr["age"]) / float(sr["max_age"]), 0.0, 1.0)
		_foreground_draw.draw_arc(Vector2(float(sr["x"]), WATER_Y + 3.0), lerpf(10.0, 72.0, u), 0.0, PI, 20, Color(0.96, 1.0, 1.0, (1.0 - u) * 0.62), 2.2)

	# 7. Hotspots & Circling Seabirds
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

	# 8. Animated Flexing Fishing Rod, Aim Arc, Line & Strike (!)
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

	if _sonar_ping_timer > 0.0:
		var prog := 1.0 - (_sonar_ping_timer / 3.6)
		_foreground_draw.draw_arc(Vector2(boat_x, WATER_Y + 14.0), prog * 620.0, 0.08, PI - 0.08, 40, Color(0.32, 0.95, 0.88, (1.0 - prog) * 0.78), 3.6)

	for pt in particles:
		var alpha := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		if pt["kind"] == "gold":
			_foreground_draw.draw_circle(pt["pos"], float(pt["size"]), Color(1.0, 0.88, 0.34, alpha))
		elif pt["kind"] == "splash":
			var vel: Vector2 = pt["vel"]
			var p_end: Vector2 = pt["pos"] - vel.normalized() * clampf(vel.length() * 0.045, 5.0, 18.0)
			_foreground_draw.draw_line(pt["pos"], p_end, Color(0.95, 1.0, 1.0, alpha * 0.92), float(pt["size"]) * 0.85)
		else:
			_foreground_draw.draw_arc(pt["pos"], float(pt["size"]), 0.0, TAU, 14, Color(0.90, 0.99, 1.0, alpha * 0.82), 1.8)

	var wname := get_weather_name()
	if wname == "Rain":
		for rd in rain_drops:
			var p1 := Vector2(cam_x + float(rd["x"]), float(rd["y"]))
			_foreground_draw.draw_line(p1, p1 + Vector2(-4.0, float(rd["len"])), Color(0.84, 0.94, 1.0, 0.48), 1.8)
	elif wname == "Mist":
		_foreground_draw.draw_rect(Rect2(cam_x - 460.0, WATER_Y - 82.0, 920.0, 96.0), Color(0.94, 0.97, 0.99, 0.24))


func _draw_diorama_foreground() -> void:
	## 1.15x Foreground Underwater Diorama Silhouette along bottom frame for 3D aquarium depth!
	var cam_x := _camera.position.x
	var shift := cam_x * -0.15
	var t := Time.get_ticks_msec() * 0.001
	var sil := Color(0.03, 0.11, 0.14, 0.52)
	var base_y := SEABED_Y + 150.0
	var sx := cam_x - 460.0
	var ex := cam_x + 460.0
	var x := floorf(sx / 180.0) * 180.0
	while x <= ex + 180.0:
		var px := x + shift
		var h := 68.0 + absf(sin(x * 0.017)) * 62.0
		_diorama_fg.draw_circle(Vector2(px, base_y - 12.0), 42.0, sil)
		var pts := PackedVector2Array()
		for k in range(5):
			var u := float(k) / 4.0
			pts.append(Vector2(px + sin(t * 1.4 + x * 0.03 + u * 2.0) * 14.0 * u, base_y - 24.0 - h * u))
		_diorama_fg.draw_polyline(pts, sil, 9.0, true)
		x += 180.0
