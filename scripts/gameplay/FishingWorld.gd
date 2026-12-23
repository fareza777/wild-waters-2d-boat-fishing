extends Node2D
class_name FishingWorld
## Split-view 2D open-water fishing world:
## - Dynamic Sky (Morning / Noon / Dusk / Night) + Weather (Clear / Overcast / Rain / Mist)
## - Hand-painted gouache biome panorama parallax + procedural underwater reefs/rocks/logs
## - Custom 2D water surface ripple shader & underwater caustics/god rays shader
## - Dynamic Hotspots (water ripples, rising bubbles, circling seabirds)
## - Full 4-phase fishing loop: Sail -> Aim & Cast -> Depth & Lure Jig -> Reel Tension Duel

signal state_changed(new_state: String)
signal environment_changed(time_name: String, weather_name: String, biome_name: String)
signal lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool)
signal duel_updated(tension: float, safe_min: float, safe_max: float, stamina: float, fish_name: String)
signal fish_caught(catch_item: Dictionary, record_info: Dictionary)
signal fish_escaped(reason: String)
signal status_banner_requested(msg: String)

const WATER_Y := 468.0
const SEABED_Y := 1120.0
const BOAT_Y := 430.0

# Fishing states: SAILING | AIMING | CASTING | LURE_ACTIVE | REEL_DUEL
var fishing_state: String = "SAILING"

var current_biome: Dictionary = {}
var world_width: float = 4400.0
var boat_x: float = 1100.0
var boat_vel_x: float = 0.0
var boat_facing: float = 1.0
var move_input: float = 0.0 # -1, 0, +1 from HUD touch or keyboard

# Time & Weather
var time_index: int = 0 # 0 Morning, 1 Noon, 2 Dusk, 3 Night
var weather_index: int = 0 # 0 Clear, 1 Overcast, 2 Rain, 3 Mist
var _env_timer: float = 0.0
const PHASE_DURATION := 95.0

# Aim & Cast
var aim_power: float = 0.55
var aim_power_dir: float = 1.0
var aim_angle_deg: float = 36.0
var lure_pos: Vector2 = Vector2.ZERO
var lure_vel: Vector2 = Vector2.ZERO
var lure_in_water: bool = false
var lure_twitch_pulse: float = 0.0
var _lure_bite_cooldown: float = 0.0

# Reel Tension Duel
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

# World Objects
var hotspots: Array[Dictionary] = []
var fishes: Array[SwimmingFish] = []
var seabed_props: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var clouds: Array[Dictionary] = []

var _camera: Camera2D
var _sky_rect: ColorRect
var _bg_layer: Node2D
var _bg_sprites: Array[Sprite2D] = []
var _water_rect: ColorRect
var _water_mat: ShaderMaterial
var _surface_rect: ColorRect
var _surface_mat: ShaderMaterial
var _boat_sprite: Sprite2D
var _fish_container: Node2D
var _overlay_draw: Node2D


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

	# 0. Soft daylight sky backdrop behind panorama
	_sky_rect = ColorRect.new()
	_sky_rect.z_index = -25
	add_child(_sky_rect)

	# 1. Above-water Biome Panorama container
	_bg_layer = Node2D.new()
	_bg_layer.z_index = -20
	add_child(_bg_layer)

	# 2. Underwater Caustics & God Rays Volume
	_water_rect = ColorRect.new()
	_water_rect.z_index = -10
	var underwater_sh := load("res://shaders/underwater_caustics.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = underwater_sh
	_water_rect.material = _water_mat
	add_child(_water_rect)

	# 3. Fish Container (underwater)
	_fish_container = Node2D.new()
	_fish_container.z_index = -4
	add_child(_fish_container)

	# 4. Boat Sprite (surface)
	_boat_sprite = Sprite2D.new()
	_boat_sprite.z_index = 2
	_boat_sprite.scale = Vector2(0.56, 0.56)
	add_child(_boat_sprite)

	# 5. Water Surface Reflection & Ripple Ribbon
	_surface_rect = ColorRect.new()
	_surface_rect.z_index = 4
	var surface_sh := load("res://shaders/water_surface.gdshader") as Shader
	_surface_mat = ShaderMaterial.new()
	_surface_mat.shader = surface_sh
	_surface_rect.material = _surface_mat
	add_child(_surface_rect)

	# 6. Custom Foreground / Scenery / Line / Hotspots / Weather / Birds canvas
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 6
	add_child(_overlay_draw)
	_overlay_draw.draw.connect(_draw_world_details)

	_init_clouds_and_rain()


func _init_clouds_and_rain() -> void:
	clouds.clear()
	for i in range(14):
		clouds.append({
			"x": randf_range(-400.0, 6800.0),
			"y": randf_range(28.0, 125.0),
			"w": randf_range(95.0, 190.0),
			"speed": randf_range(6.0, 15.0)
		})
	rain_drops.clear()
	for i in range(90):
		rain_drops.append({
			"x": randf_range(-700.0, 700.0),
			"y": randf_range(-40.0, WATER_Y),
			"speed": randf_range(440.0, 620.0),
			"len": randf_range(12.0, 22.0)
		})


func load_biome(biome_id: String) -> void:
	cancel_fishing_silently()
	current_biome = GameDatabase.get_biome(biome_id)
	world_width = float(current_biome.get("world_width", 4400.0))
	boat_x = world_width * 0.35
	boat_vel_x = 0.0

	# Rebuild tiled biome panorama banners
	for s in _bg_sprites:
		s.queue_free()
	_bg_sprites.clear()

	var tex: Texture2D = GameDatabase.biome_textures.get(biome_id, null)
	if tex != null:
		var tile_w := 1280.0
		var tiles := int(ceil(world_width / tile_w)) + 2
		for i in range(-1, tiles):
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = false
			sp.flip_h = (posmod(i, 2) == 1)
			sp.position = Vector2(i * tile_w, 34.0)
			_bg_layer.add_child(sp)
			_bg_sprites.append(sp)

	_sky_rect.position = Vector2(-900.0, -300.0)
	_sky_rect.size = Vector2(world_width + 1800.0, WATER_Y + 320.0)
	_water_rect.position = Vector2(-900.0, WATER_Y)
	_water_rect.size = Vector2(world_width + 1800.0, SEABED_Y - WATER_Y + 340.0)
	_surface_rect.position = Vector2(-900.0, WATER_Y - 12.0)
	_surface_rect.size = Vector2(world_width + 1800.0, 44.0)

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
	_boat_sprite.texture = GameDatabase.get_boat_texture(tier)
	_boat_sprite.flip_h = (boat_facing < 0.0)


func _generate_seabed_props() -> void:
	seabed_props.clear()
	var bid := String(current_biome.get("id", "emerald_river"))
	var rng := RandomNumberGenerator.new()
	rng.seed = bid.hash()
	var x := 140.0
	while x < world_width - 140.0:
		var kind := "rock"
		if bid == "emerald_river":
			kind = ["rock", "log", "weed", "piling"][rng.randi() % 4]
		elif bid == "misty_lake":
			kind = ["boulder", "log", "weed"][rng.randi() % 3]
		elif bid == "mangrove_estuary":
			kind = ["mangrove_root", "piling", "rock", "weed"][rng.randi() % 4]
		else:
			kind = ["coral_fan", "coral_head", "rock", "kelp"][rng.randi() % 4]
		seabed_props.append({
			"x": x + rng.randf_range(-30.0, 30.0),
			"kind": kind,
			"size": rng.randf_range(0.75, 1.45),
			"hue": rng.randf_range(0.0, 1.0)
		})
		x += rng.randf_range(135.0, 235.0)


func _generate_hotspots() -> void:
	hotspots.clear()
	var count := int(current_biome.get("hotspot_count", 4))
	var step := (world_width - 900.0) / maxf(1.0, float(count))
	for i in range(count):
		hotspots.append({
			"x": 450.0 + step * i + randf_range(40.0, maxf(60.0, step - 60.0)),
			"radius": 135.0,
			"phase": randf() * TAU,
			"bird_count": randi_range(2, 3)
		})


func _populate_fishes() -> void:
	for f in fishes:
		if is_instance_valid(f):
			f.queue_free()
	fishes.clear()

	var total_fish := 22
	for i in range(total_fish):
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

	var y_min := WATER_Y + 46.0
	var y_max := WATER_Y + 210.0
	if sp["depth_zone"] == "Mid":
		y_min = WATER_Y + 220.0
		y_max = WATER_Y + 420.0
	elif sp["depth_zone"] == "Deep":
		y_min = WATER_Y + 430.0
		y_max = SEABED_Y - 52.0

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
	## Lets the player rest/wait on the boat to shift time & weather gracefully.
	time_index = (time_index + 1) % GameDatabase.TIMES.size()
	if randf() < 0.6:
		weather_index = randi() % GameDatabase.WEATHERS.size()
	_env_timer = 0.0
	_apply_environment_visuals()
	_populate_fishes()
	environment_changed.emit(get_time_name(), get_weather_name(), String(current_biome.get("name", "")))
	status_banner_requested.emit("Time shifted to %s • %s" % [get_time_name(), get_weather_name()])


func trigger_sonar_ping() -> void:
	_sonar_ping_timer = 3.2
	AudioManager.play_sfx("sonar", 0.03)
	AudioManager.haptic(22)
	status_banner_requested.emit("Sonar Ping: Highlighting fish depth & rare echoes")


func _apply_environment_visuals() -> void:
	var tname := get_time_name()
	var wname := get_weather_name()

	var sky_mod := Color.WHITE
	var ray_int := 0.56
	var light_str := 1.0
	match tname:
		"Morning":
			sky_mod = Color(1.02, 0.97, 0.90)
			ray_int = 0.62
			light_str = 1.05
		"Noon":
			sky_mod = Color(1.0, 1.0, 1.0)
			ray_int = 0.72
			light_str = 1.15
		"Dusk":
			sky_mod = Color(1.04, 0.78, 0.66)
			ray_int = 0.42
			light_str = 0.85
		"Night":
			sky_mod = Color(0.36, 0.44, 0.62)
			ray_int = 0.16
			light_str = 0.40

	if wname == "Overcast":
		sky_mod = sky_mod.lerp(Color(0.78, 0.84, 0.88), 0.35)
		ray_int *= 0.65
	elif wname == "Rain":
		sky_mod = sky_mod.lerp(Color(0.65, 0.75, 0.82), 0.45)
		ray_int *= 0.45
	elif wname == "Mist":
		sky_mod = sky_mod.lerp(Color(0.88, 0.94, 0.96), 0.32)
		ray_int *= 0.55

	_sky_rect.color = Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * sky_mod
	for sp in _bg_sprites:
		sp.modulate = sky_mod

	var w_top := Color(String(current_biome.get("water_top", "#2D9B8B"))) * sky_mod.lerp(Color.WHITE, 0.4)
	var w_deep := Color(String(current_biome.get("water_deep", "#0E3B3E"))) * sky_mod.lerp(Color.WHITE, 0.25)
	var q := String(SaveManager.get_setting("graphics_quality", "high"))
	var q_val := 2.0 if q == "high" else (1.0 if q == "medium" else 0.0)

	_water_mat.set_shader_parameter("water_top", w_top)
	_water_mat.set_shader_parameter("water_deep", w_deep)
	_water_mat.set_shader_parameter("ray_intensity", ray_int)
	_water_mat.set_shader_parameter("quality_level", q_val)

	_surface_mat.set_shader_parameter("surface_tint", w_top.lightened(0.14))
	_surface_mat.set_shader_parameter("sky_reflect", Color(String(current_biome.get("sky_tint", "#D8F0EA"))) * sky_mod)
	_surface_mat.set_shader_parameter("light_strength", light_str)
	_surface_mat.set_shader_parameter("wave_amp", 5.8 if wname == "Rain" else 3.8)

	AudioManager.set_rain_active(wname == "Rain")


func get_rod_tip_world() -> Vector2:
	return Vector2(boat_x + boat_facing * 72.0, BOAT_Y - 38.0)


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
	var launch_speed := lerpf(280.0, 560.0, aim_power) * power_mult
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
	lure_pos.y = maxf(WATER_Y + 14.0, lure_pos.y - 26.0)
	lure_pos.x -= boat_facing * 16.0
	AudioManager.play_sfx("plop", 0.14)
	AudioManager.haptic(14)
	_spawn_bubble_burst(lure_pos, 5)

	# Attract nearby fish cleanly
	for f in fishes:
		if is_instance_valid(f) and f.state != "hooked":
			if f.position.distance_to(lure_pos) < 230.0:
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


func _spawn_splash(pos: Vector2, count: int = 12, strong: bool = false) -> void:
	for _i in range(count):
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var spd := randf_range(90.0, 230.0 if strong else 150.0)
		particles.append({
			"kind": "splash",
			"pos": pos + Vector2(randf_range(-10.0, 10.0), 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"life": randf_range(0.35, 0.72),
			"max_life": 0.72,
			"size": randf_range(2.5, 5.5 if strong else 4.0)
		})


func _spawn_bubble_burst(pos: Vector2, count: int = 5) -> void:
	for _i in range(count):
		particles.append({
			"kind": "bubble",
			"pos": pos + Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0)),
			"vel": Vector2(randf_range(-14.0, 14.0), randf_range(-52.0, -28.0)),
			"life": randf_range(0.55, 1.15),
			"max_life": 1.15,
			"size": randf_range(2.5, 5.0)
		})


func _process(delta: float) -> void:
	_step_environment(delta)
	_step_boat(delta)
	_step_fishing(delta)
	_step_fishes(delta)
	_step_particles_and_weather(delta)
	_update_camera_and_shaders(delta)
	_overlay_draw.queue_redraw()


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
		_wake_sfx_timer -= delta
		if _wake_sfx_timer <= 0.0:
			_wake_sfx_timer = 0.52
			AudioManager.play_sfx("wake", 0.12)
			_spawn_splash(Vector2(boat_x - boat_facing * 56.0, WATER_Y), 3, false)
	else:
		boat_vel_x = lerpf(boat_vel_x, 0.0, delta * 3.8)

	boat_x = clampf(boat_x + boat_vel_x * delta, 240.0, world_width - 240.0)
	var t := Time.get_ticks_msec() * 0.001
	var bob := sin(t * 2.1 + boat_x * 0.015) * 4.2
	_boat_sprite.position = Vector2(boat_x, BOAT_Y + bob)
	_boat_sprite.rotation = sin(t * 1.7) * 0.03 + clampf(boat_vel_x * 0.00018, -0.05, 0.05)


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
			lure_pos.y = WATER_Y + 6.0
			lure_in_water = true
			fishing_state = "LURE_ACTIVE"
			_lure_bite_cooldown = 0.9
			AudioManager.play_sfx("plop")
			AudioManager.haptic(20)
			_spawn_splash(Vector2(lure_pos.x, WATER_Y), 10, false)
			_spawn_bubble_burst(lure_pos, 6)
			state_changed.emit(fishing_state)
	elif fishing_state == "LURE_ACTIVE":
		var lure_data := GameDatabase.get_lure(String(SaveManager.data.get("equipped_lure", "earthworm")))
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var max_rod_depth := float(rod_data.get("max_depth_m", 16.0))
		var biome_max_depth := float(current_biome.get("max_depth_m", 18.0))
		var sink_rate := float(lure_data.get("sink_rate", 1.0)) * 46.0

		var depth_ratio := clampf((lure_pos.y - WATER_Y) / (SEABED_Y - WATER_Y - 30.0), 0.0, 1.0)
		var cur_depth_m := depth_ratio * biome_max_depth
		if cur_depth_m < minf(max_rod_depth, biome_max_depth):
			lure_pos.y = minf(SEABED_Y - 26.0, lure_pos.y + sink_rate * delta)

		lure_twitch_pulse = maxf(0.0, lure_twitch_pulse - delta * 2.2)
		var zone := "Shallow"
		if depth_ratio >= 0.62:
			zone = "Deep"
		elif depth_ratio >= 0.30:
			zone = "Mid"
		lure_depth_updated.emit(cur_depth_m, zone, is_x_in_hotspot(lure_pos.x))

		# Check nearby fish attraction & strike
		_lure_bite_cooldown = maxf(0.0, _lure_bite_cooldown - delta)
		if _lure_bite_cooldown <= 0.0:
			var bite_bonus := float(lure_data.get("bite_bonus", 1.0))
			for f in fishes:
				if not is_instance_valid(f):
					continue
				var dist := f.position.distance_to(lure_pos)
				var attract_r := 175.0 * bite_bonus + (75.0 if lure_twitch_pulse > 0.1 else 0.0)
				if dist < attract_r and f.state == "patrol":
					f.attract_to(lure_pos)
				if dist < 24.0:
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

	var line_data := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))
	var bonus := float(line_data.get("safe_zone_bonus", 0.0))
	safe_min = maxf(0.14, 0.22 - bonus * 0.4)
	safe_max = minf(0.90, 0.78 + bonus * 0.65)

	AudioManager.play_sfx("bite")
	AudioManager.play_sfx("splash")
	AudioManager.haptic(55)
	_spawn_splash(Vector2(fish.position.x, WATER_Y), 14, true)
	status_banner_requested.emit("STRIKE! %s is on the line!" % String(fish.species.get("name", "Fish")))
	state_changed.emit(fishing_state)


func _step_reel_duel(delta: float) -> void:
	if not is_instance_valid(hooked_fish):
		cancel_fishing_silently()
		return

	var rod := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
	var reel := GameDatabase.get_gear_tier("reels", SaveManager.get_gear_level("reels"))
	var line := GameDatabase.get_gear_tier("lines", SaveManager.get_gear_level("lines"))

	var gear_mitigation := (float(rod.get("tension_control", 1.0)) + float(reel.get("drag_smoothness", 1.0)) + float(line.get("strength", 1.0))) / 3.0
	var boat_anchor := Vector2(boat_x + boat_facing * 48.0, WATER_Y + 12.0)

	var fight_res := hooked_fish.step_fight(delta, boat_anchor, is_reeling, WATER_Y, SEABED_Y)
	var pull_force := float(fight_res["pull_force"]) / maxf(0.7, gear_mitigation * 0.88)
	if bool(fight_res["did_leap"]):
		AudioManager.play_sfx("splash")
		AudioManager.haptic(35)
		_spawn_splash(Vector2(hooked_fish.position.x, WATER_Y), 16, true)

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

	# Stamina drains fastest when tension stays smoothly inside the safe green zone
	if tension >= safe_min and tension <= safe_max:
		var drain := (0.24 if holding_reel else 0.09) * (0.85 + float(reel.get("reel_speed", 1.0)) * 0.25)
		var sp_power := float(hooked_fish.species.get("fight_power", 1.0))
		fish_stamina -= (drain / maxf(0.75, sp_power * 0.65)) * delta
		_slack_timer = maxf(0.0, _slack_timer - delta * 2.0)
	elif tension < safe_min:
		_slack_timer += delta
	else:
		# High red zone: drains slightly faster but risks snapping!
		fish_stamina -= 0.18 * delta

	duel_updated.emit(tension, safe_min, safe_max, clampf(fish_stamina, 0.0, 1.0), String(hooked_fish.species.get("name", "Fish")))

	if tension >= 0.995:
		_finish_duel_escape("Line snapped under high tension! Ease off the reel when the bar enters red.")
		return
	if _slack_timer >= 3.2:
		_finish_duel_escape("Too much slack — the fish shook the hook free!")
		return
	if fish_stamina <= 0.0 or hooked_fish.position.distance_to(boat_anchor) < 42.0:
		_finish_duel_catch()


func _finish_duel_escape(reason: String) -> void:
	AudioManager.play_sfx("snap")
	AudioManager.haptic(65)
	if is_instance_valid(hooked_fish):
		hooked_fish.queue_free()
		fishes.erase(hooked_fish)
	hooked_fish = null
	cancel_fishing_silently()
	_spawn_one_fish(clampf(boat_x + randf_range(-520.0, 520.0), 220.0, world_width - 220.0))
	fish_escaped.emit(reason)


func _finish_duel_catch() -> void:
	var catch_item: Dictionary = hooked_fish.catch_preview.duplicate(true)
	var pos := hooked_fish.position
	hooked_fish.queue_free()
	fishes.erase(hooked_fish)
	hooked_fish = null

	_spawn_splash(Vector2(pos.x, WATER_Y), 22, true)
	AudioManager.play_sfx("splash")
	AudioManager.play_sfx("catch")
	AudioManager.haptic(45)

	var record_info := SaveManager.record_catch(catch_item, false)
	cancel_fishing_silently()
	_spawn_one_fish(clampf(boat_x + randf_range(-600.0, 600.0), 220.0, world_width - 220.0))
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
		var reveal := 0.92 if depth_m <= reveal_depth * 0.65 else (0.58 if depth_m <= reveal_depth else 0.24)
		if fishing_state == "LURE_ACTIVE" and f.position.distance_to(lure_pos) < 160.0:
			reveal = maxf(reveal, 0.82)
		var sp_rarity := String(f.species.get("rarity", "Common"))
		var show_ring: bool = (_sonar_ping_timer > 0.0 or (show_rarity and (sp_rarity == "Rare" or sp_rarity == "Legendary"))) and absf(f.position.x - boat_x) < 580.0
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
				rd["x"] = randf_range(-720.0, 720.0)

	# Rising hotspot bubbles
	if randf() < delta * 5.0:
		for hs in hotspots:
			if absf(float(hs["x"]) - boat_x) < 760.0 and randf() < 0.45:
				_spawn_bubble_burst(Vector2(float(hs["x"]) + randf_range(-55.0, 55.0), WATER_Y + randf_range(65.0, 240.0)), 1)

	for i in range(particles.size() - 1, -1, -1):
		var pt := particles[i]
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		if pt["kind"] == "splash":
			pt["vel"] = Vector2(pt["vel"].x, pt["vel"].y + 520.0 * delta)
		pt["pos"] = pt["pos"] + pt["vel"] * delta
		if pt["kind"] == "bubble" and pt["pos"].y <= WATER_Y + 4.0:
			particles.remove_at(i)


func _update_camera_and_shaders(_delta: float) -> void:
	var target_x := boat_x
	if fishing_state in ["CASTING", "LURE_ACTIVE", "REEL_DUEL"]:
		target_x = lerpf(boat_x, lure_pos.x, 0.35)
	target_x = clampf(target_x, 360.0, maxf(360.0, world_width - 360.0))
	_camera.position = Vector2(target_x, 640.0)

	_water_mat.set_shader_parameter("world_scroll", target_x)
	_surface_mat.set_shader_parameter("world_scroll", target_x)


func _draw_world_details() -> void:
	var cam_x := _camera.position.x
	var t := Time.get_ticks_msec() * 0.001

	# 1. Seabed contour & biome underwater props
	var bed_col := Color(String(current_biome.get("seabed_color", "#4F6B4E")))
	_overlay_draw.draw_rect(Rect2(cam_x - 800.0, SEABED_Y - 12.0, 1600.0, 200.0), bed_col.darkened(0.32))
	for pr in seabed_props:
		var px := float(pr["x"])
		if absf(px - cam_x) > 840.0:
			continue
		var sz := float(pr["size"])
		var kind := String(pr["kind"])
		match kind:
			"rock", "boulder":
				_overlay_draw.draw_circle(Vector2(px, SEABED_Y - 4.0), 26.0 * sz, bed_col.darkened(0.18))
				_overlay_draw.draw_circle(Vector2(px - 10.0 * sz, SEABED_Y - 10.0 * sz), 14.0 * sz, bed_col.lightened(0.08))
			"log":
				_overlay_draw.draw_rect(Rect2(px - 44.0 * sz, SEABED_Y - 22.0, 88.0 * sz, 16.0), Color("#4A392B"))
			"piling":
				_overlay_draw.draw_rect(Rect2(px - 9.0, WATER_Y + 4.0, 18.0, SEABED_Y - WATER_Y), Color(0.28, 0.22, 0.16, 0.55))
			"mangrove_root":
				for r_i in range(-2, 3):
					var top_p := Vector2(px + r_i * 10.0, WATER_Y + 2.0)
					var bot_p := Vector2(px + r_i * 28.0 * sz, SEABED_Y)
					_overlay_draw.draw_line(top_p, bot_p, Color(0.26, 0.22, 0.15, 0.65), 6.0)
			"coral_fan", "coral_head":
				var c_col := Color("#E87461") if float(pr["hue"]) < 0.5 else Color("#D99B43")
				_overlay_draw.draw_circle(Vector2(px, SEABED_Y - 16.0 * sz), 22.0 * sz, Color(c_col.r, c_col.g, c_col.b, 0.85))
				_overlay_draw.draw_circle(Vector2(px + 14.0 * sz, SEABED_Y - 22.0 * sz), 14.0 * sz, c_col.lightened(0.15))
			_: # weed / kelp swaying gently
				for blade in range(-1, 2):
					var bx := px + blade * 9.0
					var sway := sin(t * 1.8 + px * 0.05 + blade) * 12.0
					_overlay_draw.draw_line(
						Vector2(bx, SEABED_Y),
						Vector2(bx + sway, SEABED_Y - 58.0 * sz),
						Color(0.20, 0.48, 0.34, 0.72), 4.0
					)

	# 2. Dynamic Hotspots: water surface ripples + circling seabirds above!
	for hs in hotspots:
		var hx := float(hs["x"])
		if absf(hx - cam_x) > 850.0:
			continue
		var phase := float(hs["phase"])
		for ring_i in range(3):
			var frac := fmod(t * 0.55 + phase + ring_i * 0.33, 1.0)
			var rx := lerpf(16.0, 78.0, frac)
			var alpha := (1.0 - frac) * 0.65
			_overlay_draw.draw_arc(Vector2(hx, WATER_Y + 2.0), rx, 0.0, PI, 20, Color(0.92, 0.99, 0.98, alpha), 2.2)
		# Circling seabirds gracefully above hotspot
		var birds := int(hs["bird_count"])
		for b_i in range(birds):
			var ang := t * 1.25 + phase + b_i * (TAU / float(birds))
			var bx := hx + cos(ang) * 62.0
			var by := 275.0 + sin(ang * 2.0) * 18.0 + b_i * 14.0
			var flap := sin(t * 8.5 + b_i * 2.1) * 5.0
			var bird_col := Color("#2B3D45") if get_time_name() != "Night" else Color("#B8D2DE")
			_overlay_draw.draw_line(Vector2(bx - 9.0, by - flap), Vector2(bx, by), bird_col, 2.2)
			_overlay_draw.draw_line(Vector2(bx, by), Vector2(bx + 9.0, by - flap), bird_col, 2.2)

	# 3. Aiming Arc Preview
	if fishing_state == "AIMING":
		var rod_data := GameDatabase.get_gear_tier("rods", SaveManager.get_gear_level("rods"))
		var p_mult := float(rod_data.get("cast_power", 1.0))
		var spd := lerpf(280.0, 560.0, aim_power) * p_mult
		var rad := deg_to_rad(aim_angle_deg)
		var v0 := Vector2(cos(rad) * spd * boat_facing, -sin(rad) * spd)
		var origin := get_rod_tip_world()
		for step_i in range(1, 16):
			var dt := step_i * 0.055
			var pt := origin + v0 * dt + Vector2(0.0, 0.5 * 720.0 * dt * dt)
			if pt.y > WATER_Y + 6.0:
				_overlay_draw.draw_circle(Vector2(pt.x, WATER_Y), 8.0, Color(1.0, 0.88, 0.35, 0.85))
				break
			_overlay_draw.draw_circle(pt, 3.6, Color(1.0, 0.98, 0.90, 0.82))

	# 4. Fishing Line & Lure
	if fishing_state in ["CASTING", "LURE_ACTIVE", "REEL_DUEL"]:
		var tip := get_rod_tip_world()
		var line_col := Color(0.95, 0.98, 0.96, 0.88)
		if fishing_state == "REEL_DUEL":
			line_col = Color("#34D399").lerp(Color("#EF4444"), clampf((tension - safe_max) / 0.2, 0.0, 1.0))
		_overlay_draw.draw_line(tip, lure_pos, line_col, 2.0)

		if fishing_state != "REEL_DUEL":
			# Bobber/Lure dot + twitch shimmer ring
			_overlay_draw.draw_circle(lure_pos, 5.5, Color("#E86A33"))
			_overlay_draw.draw_circle(lure_pos + Vector2(0, -2), 3.0, Color("#FFF7E6"))
			if lure_twitch_pulse > 0.05:
				var r := lerpf(42.0, 10.0, lure_twitch_pulse)
				_overlay_draw.draw_arc(lure_pos, r, 0.0, TAU, 20, Color(0.95, 0.99, 0.88, lure_twitch_pulse * 0.8), 2.0)

	# 5. Sonar Pulse Wave
	if _sonar_ping_timer > 0.0:
		var prog := 1.0 - (_sonar_ping_timer / 3.2)
		var r := prog * 560.0
		_overlay_draw.draw_arc(Vector2(boat_x, WATER_Y + 12.0), r, 0.08, PI - 0.08, 36, Color(0.32, 0.92, 0.86, (1.0 - prog) * 0.72), 3.0)

	# 6. Splash & Bubble Particles
	for pt in particles:
		var alpha := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		if pt["kind"] == "splash":
			_overlay_draw.draw_circle(pt["pos"], float(pt["size"]), Color(0.94, 0.99, 1.0, alpha * 0.88))
		else:
			_overlay_draw.draw_arc(pt["pos"], float(pt["size"]), 0.0, TAU, 12, Color(0.88, 0.98, 1.0, alpha * 0.75), 1.5)

	# 7. Weather Overlays (Rain streaks & Soft Mist Veil)
	var wname := get_weather_name()
	if wname == "Rain":
		for rd in rain_drops:
			var p1 := Vector2(cam_x + float(rd["x"]), float(rd["y"]))
			var p2 := p1 + Vector2(-4.0, float(rd["len"]))
			_overlay_draw.draw_line(p1, p2, Color(0.82, 0.92, 0.98, 0.45), 1.4)
	elif wname == "Mist":
		_overlay_draw.draw_rect(Rect2(cam_x - 800.0, WATER_Y - 72.0, 1600.0, 86.0), Color(0.92, 0.96, 0.98, 0.24))
