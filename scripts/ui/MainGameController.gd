extends Node
## MainGameController — Clean Uncluttered Portrait Storybook HUD (720x1280)
## - Zero fake AdMob boxes or Remove Ads buttons over gameplay (Remove Ads lives cleanly in Settings!)
## - Reserves SafeArea top margin dynamically ONLY when native Android AdMob banner is active
## - Handles full 6-phase authentic fishing: Sail -> Aim -> Cast -> Jig -> Timed SET HOOK! -> Physical Reel Duel!

var world: FishingWorld
var ui_layer: CanvasLayer
var safe_root: MarginContainer
var _admob_spacer: Control
var modals: ModalsManager

var _biome_lbl: Label
var _weather_icon: TextureRect
var _coins_lbl: Label
var _daily_btn: Button
var _sailing_dock: Control
var _lure_pill: PanelContainer
var _lure_lbl: Label
var _duel_panel: PanelContainer
var _duel_status_pill: PanelContainer
var _duel_status_lbl: Label
var _duel_dist_lbl: Label
var _tension_bar: ColorRect
var _safe_zone_rect: ColorRect
var _tension_needle: ColorRect
var _progress_bar: ProgressBar
var _sail_left_btn: Button
var _sail_right_btn: Button
var _sonar_btn: Button
var _primary_btn: Button
var _secondary_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: Timer


func _ready() -> void:
	world = FishingWorld.new()
	add_child(world)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	_build_hud()

	modals = ModalsManager.new()
	ui_layer.add_child(modals)
	modals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	world.state_changed.connect(_on_fishing_state_changed)
	world.environment_changed.connect(_on_environment_changed)
	world.lure_depth_updated.connect(_on_lure_depth_updated)
	world.duel_updated.connect(_on_duel_updated)
	world.fish_caught.connect(_on_fish_caught)
	world.fish_escaped.connect(_on_fish_escaped)
	world.status_banner_requested.connect(show_toast)

	SaveManager.coins_changed.connect(_update_coins)
	SaveManager.achievement_unlocked.connect(func(ach: Dictionary):
		AudioManager.play_sfx("catch")
		show_toast("Award: %s (+%d)" % [String(ach["title"]), int(ach["reward"])])
	)
	ThemeManager.theme_changed.connect(func(_tid: String): _apply_hud_theme())
	MonetizationManager.banner_visibility_changed.connect(_on_banner_changed)
	MonetizationManager.toast_requested.connect(show_toast)

	_apply_hud_theme()
	_update_coins(SaveManager.get_coins())
	_on_environment_changed(world.get_time_name(), world.get_weather_name(), String(world.current_biome.get("name", "Emerald River")))
	_on_fishing_state_changed("SAILING")

	MonetizationManager.show_banner()
	call_deferred("_check_startup_modals")


func _check_startup_modals() -> void:
	if not bool(SaveManager.get_setting("onboarding_done", false)):
		modals.open_onboarding(0)
	else:
		var pending := SaveManager.get_pending_trap_catches(false)
		if pending.size() > 0:
			modals.open_traps(true)
		elif SaveManager.can_claim_daily_reward():
			show_toast("Daily Gift Ready!")


func _build_hud() -> void:
	safe_root = MarginContainer.new()
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_safe_area_margins()
	ui_layer.add_child(safe_root)

	var root_v := VBoxContainer.new()
	root_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_theme_constant_override("separation", 10)
	safe_root.add_child(root_v)

	# Invisible SafeArea spacer reserved ONLY when native Android AdMob banner is rendering
	_admob_spacer = Control.new()
	_admob_spacer.custom_minimum_size = Vector2(0, 0)
	_admob_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(_admob_spacer)

	# 1. Pure, Uncluttered Single Top HUD Bar (Biome + Weather + Coins + Settings)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_v.add_child(top_bar)

	var biome_btn := Button.new()
	biome_btn.custom_minimum_size = Vector2(0, 62)
	biome_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	biome_btn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); modals.open_biomes())
	top_bar.add_child(biome_btn)
	var bh := HBoxContainer.new()
	bh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 8)
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	biome_btn.add_child(bh)
	var map_ic := TextureRect.new()
	map_ic.texture = ThemeManager.get_icon("map")
	map_ic.custom_minimum_size = Vector2(36, 36)
	map_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(map_ic)
	_biome_lbl = ThemeManager.make_bold_label("Emerald River", 20)
	_biome_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(_biome_lbl)

	var weather_btn := Button.new()
	weather_btn.custom_minimum_size = Vector2(62, 62)
	weather_btn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); world.cycle_time_weather_manual())
	top_bar.add_child(weather_btn)
	var wc := CenterContainer.new()
	wc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_btn.add_child(wc)
	_weather_icon = TextureRect.new()
	_weather_icon.texture = ThemeManager.get_icon("sun")
	_weather_icon.custom_minimum_size = Vector2(38, 38)
	_weather_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wc.add_child(_weather_icon)

	var coin_pill := PanelContainer.new()
	coin_pill.custom_minimum_size = Vector2(148, 62)
	top_bar.add_child(coin_pill)
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 8)
	coin_pill.add_child(ch)
	var coin_ic := TextureRect.new()
	coin_ic.texture = ThemeManager.get_icon("coin")
	coin_ic.custom_minimum_size = Vector2(34, 34)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ch.add_child(coin_ic)
	_coins_lbl = ThemeManager.make_bold_label("100", 24, Color("#B86B14"))
	ch.add_child(_coins_lbl)

	var gear_btn := Button.new()
	gear_btn.icon = ThemeManager.get_icon("gear")
	ThemeManager.style_circle_medallion(gear_btn, ThemeManager.palette()["bg_card"], ThemeManager.palette()["border_dark"], 62)
	gear_btn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); modals.open_settings_and_about())
	top_bar.add_child(gear_btn)

	# 2. Floating Status Toast
	var toast_center := CenterContainer.new()
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_center.add_child(_toast_panel)
	_toast_lbl = ThemeManager.make_bold_label("", 20, Color.WHITE)
	_toast_panel.add_child(_toast_lbl)

	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.timeout.connect(func(): _toast_panel.visible = false)
	add_child(_toast_timer)

	# Huge Open-Water Viewport Window
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(mid_spacer)

	# 3. Context Gauge (Lure Depth Pill OR Authentic Physical Reel Duel Card)
	var gauge_center := CenterContainer.new()
	gauge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(gauge_center)

	_lure_pill = PanelContainer.new()
	_lure_pill.visible = false
	gauge_center.add_child(_lure_pill)
	_lure_lbl = ThemeManager.make_bold_label("2.0m • Shallow", 22)
	_lure_pill.add_child(_lure_lbl)

	_duel_panel = PanelContainer.new()
	_duel_panel.visible = false
	_duel_panel.custom_minimum_size = Vector2(648, 134)
	gauge_center.add_child(_duel_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_duel_panel.add_child(dv)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 10)
	dv.add_child(d_top)

	_duel_status_pill = PanelContainer.new()
	_duel_status_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_top.add_child(_duel_status_pill)
	_duel_status_lbl = ThemeManager.make_bold_label("TIRED — REEL NOW!", 19, Color.WHITE)
	_duel_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_duel_status_pill.add_child(_duel_status_lbl)

	_duel_dist_lbl = ThemeManager.make_bold_label("14.0m → Boat", 20)
	d_top.add_child(_duel_dist_lbl)

	# Tension Gauge Track
	_tension_bar = ColorRect.new()
	_tension_bar.custom_minimum_size = Vector2(612, 26)
	_tension_bar.color = Color("#D64541")
	dv.add_child(_tension_bar)

	_safe_zone_rect = ColorRect.new()
	_safe_zone_rect.color = Color("#24AD68")
	_safe_zone_rect.size = Vector2(330, 26)
	_safe_zone_rect.position = Vector2(120, 0)
	_tension_bar.add_child(_safe_zone_rect)

	_tension_needle = ColorRect.new()
	_tension_needle.color = Color.WHITE
	_tension_needle.size = Vector2(10, 32)
	_tension_needle.position = Vector2(260, -3)
	_tension_bar.add_child(_tension_needle)

	# Physical Reel-In Progress Bar (fills as you physically pull the fish up to the boat!)
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(612, 14)
	_progress_bar.max_value = 1.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	dv.add_child(_progress_bar)

	# 4. Circular Medallion Icon Dock (Sailing Only)
	var dock_center := CenterContainer.new()
	dock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(dock_center)
	_sailing_dock = HBoxContainer.new()
	(_sailing_dock as HBoxContainer).add_theme_constant_override("separation", 18)
	dock_center.add_child(_sailing_dock)

	var dock_items := [
		["shop", "Shop", func(): modals.open_shop(0)],
		["book", "Book", func(): modals.open_fishpedia()],
		["tank", "Tank", func(): modals.open_aquarium()],
		["trap", "Traps", func(): modals.open_traps(false)],
		["daily", "Daily", func(): modals.open_daily_rewards()],
		["trophy", "Awards", func(): modals.open_achievements()],
	]
	for item in dock_items:
		var slot := VBoxContainer.new()
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_theme_constant_override("separation", 4)
		_sailing_dock.add_child(slot)

		var mbtn := Button.new()
		mbtn.icon = ThemeManager.get_icon(String(item[0]))
		ThemeManager.style_circle_medallion(mbtn, ThemeManager.palette()["bg_card"], ThemeManager.palette()["border_dark"], 72)
		var cb: Callable = item[2]
		mbtn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); cb.call())
		slot.add_child(mbtn)

		var cap := ThemeManager.make_bold_label(String(item[1]), 16, Color("#FFFDF5"))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_color_override("font_outline_color", Color("#0E2930"))
		cap.add_theme_constant_override("outline_size", 5)
		slot.add_child(cap)
		if String(item[0]) == "daily":
			_daily_btn = mbtn

	# 5. Giant Ergonomic One-Handed Thumb Action Bar
	var bot_row := HBoxContainer.new()
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_row)

	_sail_left_btn = Button.new()
	_sail_left_btn.icon = ThemeManager.get_icon("left")
	ThemeManager.style_circle_medallion(_sail_left_btn, ThemeManager.palette()["bg_card"], ThemeManager.palette()["border_dark"], 84)
	_sail_left_btn.button_down.connect(func(): world.move_input = -1.0)
	_sail_left_btn.button_up.connect(func(): if world.move_input < 0.0: world.move_input = 0.0)
	bot_row.add_child(_sail_left_btn)

	_sail_right_btn = Button.new()
	_sail_right_btn.icon = ThemeManager.get_icon("right")
	ThemeManager.style_circle_medallion(_sail_right_btn, ThemeManager.palette()["bg_card"], ThemeManager.palette()["border_dark"], 84)
	_sail_right_btn.button_down.connect(func(): world.move_input = 1.0)
	_sail_right_btn.button_up.connect(func(): if world.move_input > 0.0: world.move_input = 0.0)
	bot_row.add_child(_sail_right_btn)

	_sonar_btn = Button.new()
	_sonar_btn.icon = ThemeManager.get_icon("sonar")
	ThemeManager.style_circle_medallion(_sonar_btn, Color("#15535C"), Color("#0B2E33"), 84)
	_sonar_btn.pressed.connect(func(): world.trigger_sonar_ping())
	bot_row.add_child(_sonar_btn)

	_secondary_btn = Button.new()
	_secondary_btn.text = "BACK"
	_secondary_btn.custom_minimum_size = Vector2(114, 84)
	_secondary_btn.add_theme_font_size_override("font_size", 20)
	_secondary_btn.visible = false
	_secondary_btn.pressed.connect(func(): world.reel_back_lure())
	bot_row.add_child(_secondary_btn)

	_primary_btn = Button.new()
	_primary_btn.text = "HOLD TO CAST"
	_primary_btn.icon = ThemeManager.get_icon("cast")
	_primary_btn.expand_icon = false
	_primary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_primary_btn.custom_minimum_size = Vector2(200, 84)
	_primary_btn.add_theme_font_size_override("font_size", 25)
	_primary_btn.button_down.connect(_on_primary_down)
	_primary_btn.button_up.connect(_on_primary_up)
	bot_row.add_child(_primary_btn)


func _apply_safe_area_margins() -> void:
	var pad_l := 18
	var pad_r := 18
	var pad_t := 18
	var pad_b := 30
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var scale_x := 720.0 / float(win.x)
		var scale_y := 1280.0 / float(win.y)
		pad_l = maxi(pad_l, int(safe.position.x * scale_x) + 10)
		pad_t = maxi(pad_t, int(safe.position.y * scale_y) + 12)
		pad_r = maxi(pad_r, int((win.x - safe.end.x) * scale_x) + 10)
		pad_b = maxi(pad_b, int((win.y - safe.end.y) * scale_y) + 24)
	safe_root.add_theme_constant_override("margin_left", pad_l)
	safe_root.add_theme_constant_override("margin_right", pad_r)
	safe_root.add_theme_constant_override("margin_top", pad_t)
	safe_root.add_theme_constant_override("margin_bottom", pad_b)


func _apply_hud_theme() -> void:
	safe_root.theme = ThemeManager.active_theme
	ThemeManager.style_primary_button(_primary_btn, 28)
	var p := ThemeManager.palette()
	_toast_panel.add_theme_stylebox_override("panel", ThemeManager.make_card_style(p["accent"], p["accent_dark"], p["accent_dark"], 18, 12))
	if SaveManager.can_claim_daily_reward() and is_instance_valid(_daily_btn):
		ThemeManager.style_circle_medallion(_daily_btn, p["accent_warm"], p["accent_warm_dark"], 72)


func _unhandled_input(event: InputEvent) -> void:
	if modals.is_open():
		return
	if event.is_action_pressed("action_cast"):
		_on_primary_down()
	elif event.is_action_released("action_cast"):
		_on_primary_up()


func _on_primary_down() -> void:
	if modals.is_open():
		return
	match world.fishing_state:
		"SAILING":
			world.start_aiming()
		"LURE_ACTIVE":
			world.twitch_lure()
		"BITE_WINDOW":
			world.attempt_set_hook()
		"REEL_DUEL":
			world.set_reeling(true)


func _on_primary_up() -> void:
	match world.fishing_state:
		"AIMING":
			world.release_cast()
		"REEL_DUEL":
			world.set_reeling(false)


func _on_fishing_state_changed(st: String) -> void:
	var sailing := (st == "SAILING")
	_sail_left_btn.visible = sailing
	_sail_right_btn.visible = sailing
	_sonar_btn.visible = sailing or st == "LURE_ACTIVE"
	_sailing_dock.visible = sailing
	_lure_pill.visible = (st == "LURE_ACTIVE")
	_duel_panel.visible = (st == "REEL_DUEL")
	_secondary_btn.visible = (st in ["LURE_ACTIVE", "CASTING"])
	_primary_btn.visible = (st != "LANDING")

	match st:
		"SAILING":
			_primary_btn.text = "HOLD TO CAST"
			ThemeManager.style_primary_button(_primary_btn, 28)
		"AIMING":
			_primary_btn.text = "RELEASE!"
			ThemeManager.style_warm_button(_primary_btn, 28)
		"CASTING":
			_primary_btn.text = "CASTING..."
		"LURE_ACTIVE":
			_primary_btn.text = "TWITCH / JIG"
			ThemeManager.style_primary_button(_primary_btn, 28)
		"BITE_WINDOW":
			_primary_btn.text = "SET HOOK NOW!"
			ThemeManager.style_danger_button(_primary_btn, 28)
		"REEL_DUEL":
			_primary_btn.text = "HOLD TO REEL!"
			ThemeManager.style_warm_button(_primary_btn, 28)


func _on_environment_changed(time_name: String, weather_name: String, biome_name: String) -> void:
	_biome_lbl.text = biome_name.replace(" & Creek", "").replace("Tropical ", "")
	if weather_name == "Rain":
		_weather_icon.texture = ThemeManager.get_icon("rain")
	elif time_name == "Night":
		_weather_icon.texture = ThemeManager.get_icon("moon")
	else:
		_weather_icon.texture = ThemeManager.get_icon("sun")


func _on_lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool) -> void:
	var hs := "  ★ HOTSPOT" if in_hotspot else ""
	_lure_lbl.text = "%.1fm • %s%s" % [depth_m, depth_zone, hs]


func _on_duel_updated(tension_v: float, s_min: float, s_max: float, progress: float, dist_m: float, is_surging: bool, fish_hint: String) -> void:
	_duel_dist_lbl.text = "%.1fm → Boat" % dist_m
	if is_surging:
		_duel_status_lbl.text = "SURGING! RELEASE REEL!"
		_duel_status_pill.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#D64541"), Color("#942926"), Color("#781D1A"), 12, 6))
	else:
		_duel_status_lbl.text = "%s TIRED — REEL IN!" % fish_hint
		_duel_status_pill.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#1C8F66"), Color("#126145"), Color("#0B422E"), 12, 6))

	var w := _tension_bar.size.x
	_safe_zone_rect.position.x = s_min * w
	_safe_zone_rect.size.x = maxf(34.0, (s_max - s_min) * w)
	_tension_needle.position.x = clampf(tension_v * w - 5.0, 0.0, w - 10.0)
	_progress_bar.value = progress


func _on_fish_caught(catch_item: Dictionary, record_info: Dictionary) -> void:
	modals.open_catch_result(catch_item, record_info)


func _on_fish_escaped(reason: String) -> void:
	show_toast(reason)


func _on_banner_changed(visible_now: bool, height_px: int) -> void:
	# Cleanly reserves top SafeArea space ONLY when native Android AdMob banner is displayed
	_admob_spacer.custom_minimum_size = Vector2(0, height_px if (visible_now and not SaveManager.is_remove_ads_owned()) else 0)


func _update_coins(val: int) -> void:
	_coins_lbl.text = "%d" % val


func show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer.start(2.6)
