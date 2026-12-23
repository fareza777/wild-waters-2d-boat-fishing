extends Node2D
class_name FishingWorld
## Overhauled Hand-Painted Gouache Split-View 2D Open-Water World (Portrait 720x1280):
## - Boat floats PROUDLY ABOVE the waterline (z=4) with rippled water reflection beneath (z=2)
##   and delicate keel foam curl (z=5) — water NEVER covers the boat!
## - Rich multi-layered curved underwater seabed ridges, shaded boulders, swaying curved kelp,
##   drifting sunlit plankton motes, smooth god rays & caustics, and curved flexing fishing line.

signal state_changed(new_state: String)
signal environment_changed(time_name: String, weather_name: String, biome_name: String)
signal lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool)
signal duel_updated(tension: float, safe_min: float, safe_max: float, stamina: float, fish_name: String)
signal fish_caught(catch_item: Dictionary, record_info: Dictionary)
signal fish_escaped(reason: String)
signal status_banner_requested(msg: String)

const WATER_Y := 472.0
const SEABED_Y := 1125.0
const BOAT_Y := 406.0 # Hero boat sits cleanly on the surface with keel hugging WATER_Y!

var fishing_state: String = "SAILING" # SAILING | AIMING | CASTING | LURE_ACTIVE | REEL_DUEL

var current_biome: Dictionary = {}
var world_width: float = 4400.0
var boat_x: float = 1350.0
var boat_vel_x: float = 0.0
var boat_facing: float = 1.0
var move_input: float = 0.0

var time_index: int = 0
var weather_index: int = 0
var _env_timer: float = 0.0
const PHASE_DURATION := 95.0

var aim_power: float = 0.55
var aim_power_dir: float = 1.0
var aim_angle_deg: float = 42.0
var lure_pos: Vector2 = Vector2.ZERO
var lure_vel: Vector2 = Vector2.ZERO
var lure_in_water: bool = false
var lure_twitch_pulse: float = 0.0
var _lure_bite_cooldown: float = 0.0

var hooked_fish: SwimmingFish = null
var tension: float = 0.45
var fish_stamina: float = 1.0
var safe_min: float = 0.22
var safe_max: float = 0.80
var is_reeling: bool = false
var _slack_timer: float = 0.0
var _click_timer: float = 0.0
var _sonar_ping_timer: float = 0.0
var _wake_sfx_timer: float = 0.0
var _camera_shake: float = 0.0

var hotspots: Array[Dictionary] = []
var fishes: Array[SwimmingFish] = []
var seabed_props: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var clouds: Array[Dictionary] = []

var _camera: Camera2D
var _sky_rect: ColorRect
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

	# Z = -25: Daylight / Dusk / Night sky wash
	_sky_rect = ColorRect.new()
	_sky_rect.z_index = -25
	add_child(_sky_rect)

	# Z = -20: Above-water Hand-Painted Gouache Biome Panorama
	_bg_layer = Node2D.new()
	_bg_layer.z_index = -20
	add_child(_bg_layer)

	# Z = -12: Underwater Volume with God Rays & Caustics Shader
	_water_rect = ColorRect.new()
	_water_rect.z_index = -12
	var underwater_sh := load("res://shaders/underwater_caustics.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = underwater_sh
	_water_rect.material = _water_mat
	add_child(_water_rect)

	# Z = -8: Layered Underwater Terrain Hills, Kelp, Shaded Rocks & Coral (BEHIND Fish!)
	_underwater_draw = Node2D.new()
	_underwater_draw.z_index = -8
	add_child(_underwater_draw)
	_underwater_draw.draw.connect(_draw_underwater_scenery)

	# Z = -4: Live Swimming Fish
	_fish_container = Node2D.new()
	_fish_container.z_index = -4
	add_child(_fish_container)

	# Z = 1: Glassy Water Surface Reflection & Meniscus (BEHIND the boat so it NEVER obscures the hull!)
	_surface_rect = ColorRect.new()
	_surface_rect.z_index = 1
	var surface_sh := load("res://shaders/water_surface.gdshader") as Shader
	_surface_mat = ShaderMaterial.new()
	_surface_mat.shader = surface_sh
	_surface_rect.material = _surface_mat
	add_child(_surface_rect)

	# Z = 2: Soft Upside-Down Rippled Boat Reflection on the water surface
	_boat_reflection = Sprite2D.new()
	_boat_reflection.z_index = 2
	_boat_reflection.scale = Vector2(0.84, -0.44)
	_boat_reflection.modulate = Color(0.82, 0.95, 0.94, 0.24)
	add_child(_boat_reflection)

	# Z = 4: Hero Hand-Painted Boat & Angler (100% crisp, NEVER covered by water!)
	_boat_sprite = Sprite2D.new()
	_boat_sprite.z_index = 4
	_boat_sprite.scale = Vector2(0.84, 0.84)
	add_child(_boat_sprite)

	# Z = 6: Keel Foam Curl, Fishing Line, Aim Arc, Hotspots, Birds, Splash Particles & Weather
	_foreground_draw = Node2D.new()
	_foreground_draw.z_index = 6
	add_child(_foreground_draw)
	_foreground_draw.draw.connect(_draw_foreground_fx)

	_init_atmosphere_particles()


func _init_atmosphere_particles() -> void:
	clouds.clear()
	for i in range(12):
		clouds.append({
			"x": randf_range(-300.0, 6600.0),
			"y": randf_range(80.0, 210.0),
			"w": randf_range(110.0, 210.0),
			"speed": randf_range(5.0, 12.0)
		})
	motes.clear()
	for i in range(42):
		motes.append({
			"x": randf_range(-420.0, 420.0),
			"y": randf_range(WATER_Y + 35.0, SEABED_Y - 50.0),
			"r": randf_range(1.6, 3.8),
			"phase": randf() * TAU,
			"spd": randf_range(6.0, 16.0)
		})
	rain_drops.clear()
	for i in range(95):
		rain_drops.append({
			"x": randf_range(-440.0, 440.0),
			"y": randf_range(-40.0, WATER_Y),
			"speed": randf_range(460.0, 640.0),
			"len": randf_range(14.0, 24.0)
		})


func load_biome(biome_id: String) -> void:
	cancel_fishing_silently()
	current_biome = GameDatabase.get_biome(biome_id)
	world_width = float(current_biome.get("world_width", 4400.0))
	boat_x = world_width * 0.34
	boat_vel_x = 0.0

	for s in _bg_sprites:
		s.queue_free()
	_bg_sprites.clear()

	# Scale panorama slightly wider (1.12x) and place cleanly so shoreline meets WATER_Y seamlessly
	var tex: Texture2D = GameDatabase.biome_textures.get(biome_id, null)
	if tex != null:
		var scale_f := 1.10
		var tile_w := 1280.0 * scale_f
		var tiles := int(ceil(world_width / tile_w)) + 2
		for i in range(-1, tiles):
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = false
			sp.scale = Vector2(scale_f, scale_f)
			sp.flip_h = (posmod(i, 2) == 1)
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
	_populate_fishes()
	_apply_environment_visuals()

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
		seabed_props.append({
			"x": x + rng.randf_range(-28.0, 28.0),
			"kind": kind,
			"size": rng.randf_range(0.85, 1.55),
			"hue": rng.randf_range(0.0, 1.0),
			"seed": rng.randf_range(0.0, TAU)
		})
		x += rng.randf_range(120.0, 210.0)


func _generate_hotspots() -> void:
	hotspots.clear()
	var count := int(current_biome.get("hotspot_count", 4))
	var step := (world_width - 800.0) / maxf(1.0, float(count))
	for i in range(count):
		hotspots.append({
			"x": 420.0 + step * i + randf_range(40.0, maxf(60.0, step - 60.0)),
			"radius": 145.0,
			"phase": randf() * TAU,
			"bird_count": randi_range(2, 3)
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

	var y_min := WATER_Y + 62.0
	var y_max := WATER_Y + 225.0
	if sp["depth_zone"] == "Mid":
		y_min = WATER_Y + 235.0
		y_max = WATER_Y + 430.0
	elif sp["depth_zone"] == "Deep":
		y_min = WATER_Y + 440.0
		y_max = SEABED_Y - 68.0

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
	_apply_environment_visuals()
	_populate_fishes()
	environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))
	status_banner_requested.emit("%s • %s" % [get_time_name(), get_weather_name()])


func trigger_sonar_ping() -> void:
	_sonar_ping_timer = 3.2
	AudioManager.play_sfx("sonar", 0.03)
	AudioManager.haptic(22)
	status_banner_requested.emit("Sonar Active — Rare Fish Highlighted")


func _apply_environment_visuals() -> void:
	var tname := get_time_name()
	var wname := get_weather_name()

	var sky_mod := Color.WHITE
	var ray_int := 0.56
	var light_str := 1.0
	match tname:
		"Morning":
			sky_mod = Color(1.03, 0.98, 0.91)
			ray_int = 0.62
			light_str = 1.05
		"Noon":
			sky_mod = Color(1.0, 1.0, 1.0)
			ray_int = 0.72
			light_str = 1.15
		"Dusk":
			sky_mod = Color(1.05, 0.79, 0.67)
			ray_int = 0.44
			light_str = 0.85
		"Night":
			sky_mod = Color(0.36, 0.45, 0.64)
			ray_int = 0.18
			light_str = 0.42

	if wname == "Overcast":
		sky_mod = sky_mod.lerp(Color(0.80, 0.85, 0.89), 0.35)
		ray_int *= 0.65
	elif wname == "Rain":
		sky_mod = sky_mod.lerp(Color(0.66, 0.76, 0.84), 0.45)
		ray_int *= 0.45
	elif wname == "Mist":
		sky_mod = sky_mod.lerp(Color(0.89, 0.95, 0.97), 0.30)
		ray_int *= 0.55

	_sky_rect.color = Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * sky_mod
	for sp in _bg_sprites:
		sp.modulate = sky_mod

	var w_top := Color(String(current_biome.get("water_top", "#2D9B8B"))) * sky_mod.lerp(Color.WHITE, 0.42)
	var w_deep := Color(String(current_biome.get("water_deep", "#0E3B3E"))) * sky_mod.lerp(Color.WHITE, 0.25)
	var q := String(SaveManager.get_setting("graphics_quality", "high"))
	var q_val := 2.0 if q == "high" else (1.0 if q == "medium" else 0.0)

	_water_mat.set_shader_parameter("water_top", w_top)
	_water_mat.set_shader_parameter("water_deep", w_deep)
	_water_mat.set_shader_parameter("ray_intensity", ray_int)
	_water_mat.set_shader_parameter("quality_level", q_val)

	_surface_mat.set_shader_parameter("surface_tint", w_top.lightened(0.16))
	_surface_mat.set_shader_parameter("sky_reflect", Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * sky_mod)
	_surface_mat.set_shader_parameter("light_strength", light_str)
	_surface_mat.set_shader_parameter("wave_amp", 4.6 if wname == "Rain" else 2.8)

	AudioManager.set_rain_active(wname == "Rain")


func get_rod_tip_world() -> Vector2:
	return Vector2(boat_x + boat_facing * 98.0, BOAT_Y - 46.0)


func start_aiming() -> void:
	if fishing_state != "SAILING":
		return
	fishing_state = "AIMING"
	aim_power = 0.35
	aim_power_dir = 1.0
	state_changed.emit(fishing_state)


func release_cast() -> void:
	if fishing_state != "AIMING":
		return
	var rod := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
	var power_mult := float(rod.get("cast_power", 1.0))
	var launch_speed := lerpf(270.0, 520.0, aim_power) * power_mult
	var rad := deg_to_rad(aim_angle_deg)

	lure_pos = get_rod_tip_world()
	lure_vel = Vector2(cos(rad) * launch_speed * boat_facing, -sin(rad) * launch_speed)
	lure_in_water = false
	fishing_state = "CASTING"
	SaveManager.record_cast()
	AudioManager.play_sfx("cast")
	AudioManager.haptic(18)
	state_changed.emit(fishing_state)


func twitch_lure() -> void:
	if fishing_state != "LURE_ACTIVE":
		return
	lure_twitch_pulse = 1.0
	lure_pos.y = maxf(WATER_Y + 20.0, lure_pos.y - 34.0)
	lure_pos.x -= boat_facing * 18.0
	AudioManager.play_sfx("plop", 0.14)
	AudioManager.haptic(14)
	_spawn_bubble_burst(lure_pos, 6)
	for f in fishes:
		if is_instance_valid(f) and f.state != "hooked":
			if f.position.distance_to(lure_pos) < 260.0:
				f.attract_to(lure_pos)


func reel_back_lure() -> void:
	if fishing_state in ["LURE_ACTIVE", "CASTING", "AIMING"]:
		cancel_fishing_silently()
		AudioManager.play_sfx("ui_tap")


func set_reeling(active: bool) -> void:
	is_reeling = active


func cancel_fishing_silently() -> void:
	for f in fishes:
		if is_instance_valid(f):
			f.release_interest()
	hooked_fish = null
	is_reeling = false
	lure_in_water = false
	fishing_state = "SAILING"
	state_changed.emit(fishing_state)


func _spawn_splash(pos: Vector2, count: int = 14, strong: bool = false) -> void:
	for _i in range(count):
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var spd := randf_range(95.0, 260.0 if strong else 165.0)
		particles.append({
			"kind": "splash",
			"pos": pos + Vector2(randf_range(-14.0, 14.0), 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"life": randf_range(0.35, 0.75),
			"max_life": 0.75,
			"size": randf_range(3.0, 6.5 if strong else 4.5)
		})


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
	_step_particles_and_weather(delta)
	_update_camera_and_shaders(delta)
	_underwater_draw.queue_redraw()
	_foreground_draw.queue_redraw()


func _step_environment(delta: float) -> void:
	_env_timer += delta
	if _env_timer >= PHASE_DURATION:
		_env_timer = 0.0
		time_index = (time_index + 1) % GameDatabase.TIMES.size()
		if randf() < 0.45:
			weather_index = randi() % GameDatabase.WEATHERS.size()
		_apply_environment_visuals()
		environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))
	if _sonar_ping_timer > 0.0:
		_sonar_ping_timer = maxf(0.0, _sonar_ping_timer - delta)
	if _camera_shake > 0.0:
		_camera_shake = maxf(0.0, _camera_shake - delta * 26.0)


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
			_wake_sfx_timer = 0.48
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
	# Mirrored reflection hovers softly below WATER_Y
	_boat_reflection.position = Vector2(boat_x, WATER_Y + 34.0 - bob * 0.6)
	_boat_reflection.rotation = -rot


func _step_fishing(delta: float) -> void:
	if fishing_state == "AIMING":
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
			_lure_bite_cooldown = 0.85
			AudioManager.play_sfx("plop")
			AudioManager.haptic(20)
			_spawn_splash(Vector2(lure_pos.x, WATER_Y), 12, false)
			_spawn_bubble_burst(lure_pos, 7)
			state_changed.emit(fishing_state)
	elif fishing_state == "LURE_ACTIVE":
		var lure_data := GameDatabase.get_lure(String(SaveManager.data.get("equipped_lure", "earthworm")))
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var max_rod_depth := float(rod_data.get("max_depth_m", 16.0))
		var biome_max_depth := float(current_biome.get("max_depth_m", 18.0))
		var sink_rate := float(lure_data.get("sink_rate", 1.0)) * 56.0

		var depth_ratio := clampf((lure_pos.y - WATER_Y) / (SEABED_Y - WATER_Y - 40.0), 0.0, 1.0)
		var cur_depth_m := depth_ratio * biome_max_depth
		if cur_depth_m < minf(max_rod_depth, biome_max_depth):
			lure_pos.y = minf(SEABED_Y - 38.0, lure_pos.y + sink_rate * delta)

		lure_twitch_pulse = maxf(0.0, lure_twitch_pulse - delta * 2.2)
		var zone := "Shallow"
		if depth_ratio >= 0.62:
			zone = "Deep"
		elif depth_ratio >= 0.30:
			zone = "Mid"
		lure_depth_updated.emit(cur_depth_m, zone, is_x_in_hotspot(lure_pos.x))

		_lure_bite_cooldown = maxf(0.0, _lure_bite_cooldown - delta)
		if _lure_bite_cooldown <= 0.0:
			var bite_bonus := float(lure_data.get("bite_bonus", 1.0))
			for f in fishes:
				if not is_instance_valid(f):
					continue
				var dist := f.position.distance_to(lure_pos)
				var attract_r := 195.0 * bite_bonus + (85.0 if lure_twitch_pulse > 0.1 else 0.0)
				if dist < attract_r and f.state == "patrol":
					f.attract_to(lure_pos)
				if dist < 28.0:
					_begin_reel_duel(f)
					break
	elif fishing_state == "REEL_DUEL":
		_step_reel_duel(delta)


func _begin_reel_duel(fish: SwimmingFish) -> void:
	hooked_fish = fish
	hooked_fish.set_hooked()
	fishing_state = "REEL_DUEL"
	tension = 0.44
	fish_stamina = 1.0
	_slack_timer = 0.0
	_camera_shake = 7.5

	var line_data := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))
	var bonus := float(line_data.get("safe_zone_bonus", 0.0))
	safe_min = maxf(0.14, 0.22 - bonus * 0.4)
	safe_max = minf(0.90, 0.78 + bonus * 0.65)

	AudioManager.play_sfx("bite")
	AudioManager.play_sfx("splash")
	AudioManager.haptic(55)
	_spawn_splash(Vector2(fish.position.x, WATER_Y), 18, true)
	status_banner_requested.emit("STRIKE! %s!" % String(fish.species.get("name", "Fish")))
	state_changed.emit(fishing_state)


func _step_reel_duel(delta: float) -> void:
	if not is_instance_valid(hooked_fish):
		cancel_fishing_silently()
		return

	var rod := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
	var reel := GameDatabase.get_gear_tier("reels", SaveManager.get_gear_level("reels"))
	var line := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))

	var gear_mitigation := (float(rod.get("tension_control", 1.0)) + float(reel.get("drag_smoothness", 1.0)) + float(line.get("strength", 1.0))) / 3.0
	var boat_anchor := Vector2(boat_x + boat_facing * 64.0, WATER_Y + 24.0)

	var fight_res := hooked_fish.step_fight(delta, boat_anchor, is_reeling, WATER_Y, SEABED_Y)
	var pull_force := float(fight_res["pull_force"]) / maxf(0.7, gear_mitigation * 0.88)
	if bool(fight_res["did_leap"]):
		_camera_shake = 6.0
		AudioManager.play_sfx("splash")
		AudioManager.haptic(35)
		_spawn_splash(Vector2(hooked_fish.position.x, WATER_Y), 20, true)

	var holding_reel := is_reeling or Input.is_action_pressed("action_cast")
	if holding_reel:
		tension += (0.28 + pull_force * 0.34) * delta
		_click_timer -= delta
		if _click_timer <= 0.0:
			_click_timer = clampf(0.14 - tension * 0.08, 0.055, 0.14)
			AudioManager.play_sfx("reel_click", 0.09)
	else:
		tension -= (0.48 - minf(0.24, pull_force * 0.16)) * delta

	tension = clampf(tension, 0.0, 1.0)
	lure_pos = hooked_fish.position

	if tension >= safe_min and tension <= safe_max:
		var drain := (0.24 if holding_reel else 0.09) * (0.85 + float(reel.get("reel_speed", 1.0)) * 0.25)
		var sp_power := float(hooked_fish.species.get("fight_power", 1.0))
		fish_stamina -= (drain / maxf(0.75, sp_power * 0.65)) * delta
		_slack_timer = maxf(0.0, _slack_timer - delta * 2.0)
	elif tension < safe_min:
		_slack_timer += delta
	else:
		fish_stamina -= 0.18 * delta

	duel_updated.emit(tension, safe_min, safe_max, clampf(fish_stamina, 0.0, 1.0), String(hooked_fish.species.get("name", "Fish")))

	if tension >= 0.995:
		_finish_duel_escape("Line snapped! Ease off when tension hits red.")
		return
	if _slack_timer >= 3.2:
		_finish_duel_escape("Too much slack — fish slipped the hook!")
		return
	if fish_stamina <= 0.0 or hooked_fish.position.distance_to(boat_anchor) < 48.0:
		_finish_duel_catch()


func _finish_duel_escape(reason: String) -> void:
	AudioManager.play_sfx("snap")
	AudioManager.haptic(65)
	if is_instance_valid(hooked_fish):
		hooked_fish.queue_free()
		fishes.erase(hooked_fish)
	hooked_fish = null
	cancel_fishing_silently()
	_spawn_one_fish(clampf(boat_x + randf_range(-460.0, 460.0), 220.0, world_width - 220.0))
	fish_escaped.emit(reason)


func _finish_duel_catch() -> void:
	var catch_item: Dictionary = hooked_fish.catch_preview.duplicate(true)
	var pos := hooked_fish.position
	hooked_fish.queue_free()
	fishes.erase(hooked_fish)
	hooked_fish = null

	_camera_shake = 5.5
	_spawn_splash(Vector2(pos.x, WATER_Y), 24, true)
	AudioManager.play_sfx("splash")
	AudioManager.play_sfx("catch")
	AudioManager.haptic(45)

	var record_info := SaveManager.record_catch(catch_item, false)
	cancel_fishing_silently()
	_spawn_one_fish(clampf(boat_x + randf_range(-520.0, 520.0), 220.0, world_width - 220.0))
	fish_caught.emit(catch_item, record_info)


func _step_fishes(delta: float) -> void:
	var sonar_data := GameDatabase.get_gear_tier("sonars", SaveManager.get_gear_level("sonars"))
	var reveal_depth := float(sonar_data.get("reveal_depth", 10.0))
	var show_rarity := bool(sonar_data.get("show_rarity", false))
	var biome_max_d := float(current_biome.get("max_depth_m", 18.0))

	for f in fishes:
		if not is_instance_valid(f) or f.state == "hooked":
			continue
		f.step_patrol(delta, WATER_Y, SEABED_Y)
		var depth_m := ((f.position.y - WATER_Y) / maxf(1.0, SEABED_Y - WATER_Y)) * biome_max_d
		var ping_boost := 0.45 if _sonar_ping_timer > 0.0 else 0.0
		var reveal := 0.94 if depth_m <= reveal_depth * 0.72 else (0.64 if depth_m <= reveal_depth else 0.30)
		if fishing_state == "LURE_ACTIVE" and f.position.distance_to(lure_pos) < 180.0:
			reveal = maxf(reveal, 0.88)
		var sp_rarity := String(f.species.get("rarity", "Common"))
		var show_ring: bool = (_sonar_ping_timer > 0.0 or (show_rarity and (sp_rarity == "Rare" or sp_rarity == "Legendary"))) and absf(f.position.x - boat_x) < 420.0
		f.set_visibility_reveal(reveal + ping_boost, show_ring)


func _step_particles_and_weather(delta: float) -> void:
	for c in clouds:
		c["x"] = float(c["x"]) + float(c["speed"]) * delta
		if float(c["x"]) > world_width + 300.0:
			c["x"] = -300.0

	if get_weather_name() == "Rain":
		for rd in rain_drops:
			rd["y"] = float(rd["y"]) + float(rd["speed"]) * delta
			rd["x"] = float(rd["x"]) - 90.0 * delta
			if float(rd["y"]) >= WATER_Y:
				rd["y"] = randf_range(-50.0, 20.0)
				rd["x"] = randf_range(-440.0, 440.0)

	if randf() < delta * 5.0:
		for hs in hotspots:
			if absf(float(hs["x"]) - boat_x) < 520.0 and randf() < 0.45:
				_spawn_bubble_burst(Vector2(float(hs["x"]) + randf_range(-55.0, 55.0), WATER_Y + randf_range(75.0, 290.0)), 1)

	for i in range(particles.size() - 1, -1, -1):
		var pt := particles[i]
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		if pt["kind"] == "splash":
			pt["vel"] = Vector2(pt["vel"].x, pt["vel"].y + 540.0 * delta)
		pt["pos"] = pt["pos"] + pt["vel"] * delta
		if pt["kind"] == "bubble" and pt["pos"].y <= WATER_Y + 6.0:
			particles.remove_at(i)


func _update_camera_and_shaders(_delta: float) -> void:
	var target_x := boat_x
	if fishing_state in ["CASTING", "LURE_ACTIVE", "REEL_DUEL"]:
		target_x = lerpf(boat_x, lure_pos.x, 0.38)
	target_x = clampf(target_x, 360.0, maxf(360.0, world_width - 360.0))
	var shake_off := Vector2(randf_range(-_camera_shake, _camera_shake), randf_range(-_camera_shake, _camera_shake)) if _camera_shake > 0.2 else Vector2.ZERO
	_camera.position = Vector2(target_x, 640.0) + shake_off

	_water_mat.set_shader_parameter("world_scroll", target_x)
	_surface_mat.set_shader_parameter("world_scroll", target_x)


func _draw_underwater_scenery() -> void:
	## Draws smooth layered gouache underwater ridges, shaded rocks, curved kelp, corals & plankton motes.
	var cam_x := _camera.position.x
	var t := Time.get_ticks_msec() * 0.001
	var bed_col := Color(String(current_biome.get("seabed_color", "#4F6B4E")))
	var w_deep := Color(String(current_biome.get("water_deep", "#0E3B3E")))

	# 1. Drifting sunlit plankton / underwater dust motes
	for m in motes:
		var mx := cam_x + float(m["x"]) + sin(t * 0.6 + float(m["phase"])) * 18.0
		var my := float(m["y"]) + cos(t * 0.45 + float(m["phase"])) * 12.0
		var a := (0.16 + 0.14 * sin(t * 1.4 + float(m["phase"]))) * (1.0 - clampf((my - WATER_Y) / 680.0, 0.0, 0.85))
		_underwater_draw.draw_circle(Vector2(mx, my), float(m["r"]), Color(0.92, 0.99, 0.96, a))

	# 2. Back distant underwater silhouette ridge (curved smooth polygon)
	var back_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var front_pts := PackedVector2Array()
	var start_x := cam_x - 460.0
	var end_x := cam_x + 460.0
	var step := 46.0
	var x := start_x
	while x <= end_x + step:
		var y_back := SEABED_Y - 125.0 + sin(x * 0.0042) * 44.0 + cos(x * 0.009) * 22.0
		var y_mid := SEABED_Y - 62.0 + sin(x * 0.0065 + 1.3) * 28.0 + cos(x * 0.014) * 12.0
		var y_front := SEABED_Y - 16.0 + sin(x * 0.011 + 2.4) * 14.0
		back_pts.append(Vector2(x, y_back))
		mid_pts.append(Vector2(x, y_mid))
		front_pts.append(Vector2(x, y_front))
		x += step
	back_pts.append(Vector2(end_x + step, SEABED_Y + 260.0))
	back_pts.append(Vector2(start_x, SEABED_Y + 260.0))
	mid_pts.append(Vector2(end_x + step, SEABED_Y + 260.0))
	mid_pts.append(Vector2(start_x, SEABED_Y + 260.0))
	front_pts.append(Vector2(end_x + step, SEABED_Y + 260.0))
	front_pts.append(Vector2(start_x, SEABED_Y + 260.0))

	_underwater_draw.draw_colored_polygon(back_pts, w_deep.lerp(bed_col, 0.25).darkened(0.18))
	_underwater_draw.draw_colored_polygon(mid_pts, w_deep.lerp(bed_col, 0.52).darkened(0.14))
	_underwater_draw.draw_colored_polygon(front_pts, bed_col.darkened(0.24))

	# 3. Organic Underwater Props (Shaded Boulders, Curved Kelp, Mangrove Arches, Coral Clusters)
	for pr in seabed_props:
		var px := float(pr["x"])
		if absf(px - cam_x) > 480.0:
			continue
		var sz := float(pr["size"])
		var kind := String(pr["kind"])
		var base_y := SEABED_Y - 18.0 + sin(px * 0.011 + 2.4) * 12.0

		match kind:
			"boulder", "pebbles":
				# Multi-tone painterly boulder cluster (shadow + body + top highlight)
				_underwater_draw.draw_circle(Vector2(px + 6, base_y + 4), 32.0 * sz, bed_col.darkened(0.45))
				_underwater_draw.draw_circle(Vector2(px, base_y), 30.0 * sz, bed_col.darkened(0.18))
				_underwater_draw.draw_circle(Vector2(px - 8.0 * sz, base_y - 10.0 * sz), 15.0 * sz, bed_col.lightened(0.14))
				_underwater_draw.draw_circle(Vector2(px + 26.0 * sz, base_y + 8.0), 18.0 * sz, bed_col.darkened(0.26))
			"sunken_branch":
				var p0 := Vector2(px - 52.0 * sz, base_y + 6.0)
				var p1 := Vector2(px + 42.0 * sz, base_y - 26.0 * sz)
				_underwater_draw.draw_line(p0, p1, Color("#3A2D22"), 12.0 * sz)
				_underwater_draw.draw_line(p0 + Vector2(0, -3), p1 + Vector2(0, -3), Color("#5E4B39"), 5.0 * sz)
				_underwater_draw.draw_line(p0.lerp(p1, 0.55), p1 + Vector2(22.0, -30.0), Color("#4A3A2C"), 6.0 * sz)
			"mangrove_arch":
				for r_i in range(-2, 3):
					var root_pts := PackedVector2Array()
					for s_i in range(7):
						var frac := float(s_i) / 6.0
						var rx := px + r_i * lerpf(6.0, 34.0 * sz, pow(frac, 1.3)) + sin(frac * PI) * r_i * 12.0
						var ry := lerpf(WATER_Y + 2.0, base_y + 20.0, frac)
						root_pts.append(Vector2(rx, ry))
					_underwater_draw.draw_polyline(root_pts, Color(0.24, 0.21, 0.14, 0.55), 7.0, true)
			"coral_cluster", "coral_fan":
				var c_col := Color("#E87664") if float(pr["hue"]) < 0.45 else (Color("#E6A94C") if float(pr["hue"]) < 0.78 else Color("#9E77C9"))
				for b_i in range(-2, 3):
					var ang := -PI * 0.5 + b_i * 0.32
					var tip := Vector2(px, base_y) + Vector2(cos(ang), sin(ang)) * (52.0 * sz)
					_underwater_draw.draw_line(Vector2(px, base_y), tip, c_col.darkened(0.12), 10.0 * sz)
					_underwater_draw.draw_circle(tip, 10.0 * sz, c_col.lightened(0.15))
			_: # Organic swaying multi-segment kelp / river grass
				for blade in range(-2, 3):
					var bx := px + blade * 11.0
					var bh := (78.0 + absf(float(blade) - 0.5) * -12.0) * sz
					var pts := PackedVector2Array()
					for s_i in range(6):
						var frac := float(s_i) / 5.0
						var sway := sin(t * 1.7 + px * 0.04 + blade * 0.9 + frac * 1.8) * 18.0 * frac
						pts.append(Vector2(bx + sway, base_y - bh * frac))
					var kcol := Color(0.16, 0.48, 0.36, 0.78) if (blade % 2 == 0) else Color(0.22, 0.56, 0.40, 0.72)
					_underwater_draw.draw_polyline(pts, kcol, 5.0 * sz, true)


func _draw_foreground_fx() -> void:
	## Draws subtle boat keel foam, curved flexing line, aim arc, hotspots, circling birds, splashes & weather.
	var cam_x := _camera.position.x
	var t := Time.get_ticks_msec() * 0.001

	# 1. Soft translucent gouache clouds drifting across upper sky
	var cloud_col := Color(1.0, 0.99, 0.96, 0.58) if get_time_name() != "Night" else Color(0.55, 0.68, 0.82, 0.25)
	for c in clouds:
		var cx := float(c["x"])
		if absf(cx - cam_x) > 520.0:
			continue
		var cy := float(c["y"])
		var cw := float(c["w"])
		_foreground_draw.draw_circle(Vector2(cx - cw * 0.22, cy + 4.0), cw * 0.18, cloud_col)
		_foreground_draw.draw_circle(Vector2(cx, cy - 6.0), cw * 0.24, cloud_col)
		_foreground_draw.draw_circle(Vector2(cx + cw * 0.24, cy + 5.0), cw * 0.17, cloud_col)

	# 2. Delicate Keel Waterline Foam Curl kissing ONLY the very bottom of the boat hull (never covering boat!)
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.5
	var keel_y := WATER_Y + 1.0 + bob * 0.35
	var foam_pts := PackedVector2Array()
	for i in range(13):
		var frac := (float(i) / 12.0) * 2.0 - 1.0
		var fx := boat_x + frac * 92.0
		var fy := keel_y + sin(t * 4.5 + i * 0.9) * 2.2
		foam_pts.append(Vector2(fx, fy))
	_foreground_draw.draw_polyline(foam_pts, Color(0.96, 1.0, 0.99, 0.65), 3.6, true)

	# 3. Dynamic Hotspots: water ripples + circling seabirds above
	for hs in hotspots:
		var hx := float(hs["x"])
		if absf(hx - cam_x) > 500.0:
			continue
		var phase := float(hs["phase"])
		for ring_i in range(3):
			var frac := fmod(t * 0.55 + phase + ring_i * 0.33, 1.0)
			var rx := lerpf(16.0, 82.0, frac)
			var alpha := (1.0 - frac) * 0.68
			_foreground_draw.draw_arc(Vector2(hx, WATER_Y + 4.0), rx, 0.0, PI, 22, Color(0.95, 1.0, 0.99, alpha), 2.5)
		var birds := int(hs["bird_count"])
		for b_i in range(birds):
			var ang := t * 1.25 + phase + b_i * (TAU / float(birds))
			var bx := hx + cos(ang) * 66.0
			var by := 255.0 + sin(ang * 2.0) * 20.0 + b_i * 15.0
			var flap := sin(t * 8.5 + b_i * 2.1) * 5.5
			var bird_col := Color("#21363E") if get_time_name() != "Night" else Color("#C4DCE8")
			_foreground_draw.draw_line(Vector2(bx - 11.0, by - flap), Vector2(bx, by), bird_col, 2.6)
			_foreground_draw.draw_line(Vector2(bx, by), Vector2(bx + 11.0, by - flap), bird_col, 2.6)

	# 4. Crisp Aiming Arc Preview
	if fishing_state == "AIMING":
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var p_mult := float(rod_data.get("cast_power", 1.0))
		var spd := lerpf(270.0, 520.0, aim_power) * p_mult
		var rad := deg_to_rad(aim_angle_deg)
		var v0 := Vector2(cos(rad) * spd * boat_facing, -sin(rad) * spd)
		var origin := get_rod_tip_world()
		for step_i in range(1, 18):
			var dt := step_i * 0.055
			var pt := origin + v0 * dt + Vector2(0.0, 0.5 * 720.0 * dt * dt)
			if pt.y > WATER_Y + 6.0:
				_foreground_draw.draw_arc(Vector2(pt.x, WATER_Y + 2.0), 16.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.30, 0.92), 3.0)
				_foreground_draw.draw_circle(Vector2(pt.x, WATER_Y + 2.0), 7.0, Color(1.0, 0.96, 0.72, 0.92))
				break
			_foreground_draw.draw_circle(pt, 4.5, Color(1.0, 0.98, 0.88, 0.92))

	# 5. Smooth Curved Flexing Fishing Line & Painted Bobber Lure
	if fishing_state in ["CASTING", "LURE_ACTIVE", "REEL_DUEL"]:
		var tip := get_rod_tip_world()
		var line_col := Color(0.97, 0.99, 0.97, 0.90)
		var sag := 28.0
		if fishing_state == "REEL_DUEL":
			line_col = Color("#48E5A8").lerp(Color("#FF5449"), clampf((tension - safe_max) / 0.18, 0.0, 1.0))
			sag = lerpf(42.0, 3.0, tension)
		var ctrl := (tip + lure_pos) * 0.5 + Vector2(0.0, sag)
		var curve_pts := PackedVector2Array()
		for s_i in range(15):
			var u := float(s_i) / 14.0
			var inv := 1.0 - u
			curve_pts.append(inv * inv * tip + 2.0 * inv * u * ctrl + u * u * lure_pos)
		_foreground_draw.draw_polyline(curve_pts, line_col, 2.6, true)

		if fishing_state != "REEL_DUEL":
			_foreground_draw.draw_circle(lure_pos, 8.0, Color("#E85D3B"))
			_foreground_draw.draw_circle(lure_pos + Vector2(0, -3), 4.2, Color("#FFF9ED"))
			if lure_twitch_pulse > 0.05:
				var r := lerpf(56.0, 14.0, lure_twitch_pulse)
				_foreground_draw.draw_arc(lure_pos, r, 0.0, TAU, 24, Color(0.98, 1.0, 0.86, lure_twitch_pulse * 0.85), 2.6)

	# 6. Sonar Pulse Wave
	if _sonar_ping_timer > 0.0:
		var prog := 1.0 - (_sonar_ping_timer / 3.2)
		var r := prog * 620.0
		_foreground_draw.draw_arc(Vector2(boat_x, WATER_Y + 14.0), r, 0.08, PI - 0.08, 40, Color(0.32, 0.95, 0.88, (1.0 - prog) * 0.78), 3.6)

	# 7. Splash & Bubble Particles
	for pt in particles:
		var alpha := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		if pt["kind"] == "splash":
			_foreground_draw.draw_circle(pt["pos"], float(pt["size"]), Color(0.95, 1.0, 1.0, alpha * 0.90))
		else:
			_foreground_draw.draw_arc(pt["pos"], float(pt["size"]), 0.0, TAU, 14, Color(0.90, 0.99, 1.0, alpha * 0.82), 1.8)

	# 8. Weather Overlays
	var wname := get_weather_name()
	if wname == "Rain":
		for rd in rain_drops:
			var p1 := Vector2(cam_x + float(rd["x"]), float(rd["y"]))
			var p2 := p1 + Vector2(-4.0, float(rd["len"]))
			_foreground_draw.draw_line(p1, p2, Color(0.84, 0.94, 1.0, 0.48), 1.8)
	elif wname == "Mist":
		_foreground_draw.draw_rect(Rect2(cam_x - 460.0, WATER_Y - 82.0, 920.0, 96.0), Color(0.94, 0.97, 0.99, 0.24))
