extends Node
## MainGameController — Connects FishingWorld, SafeArea HUD, AdMob SafeArea Banner,
## Context-Sensitive Touch Controls, Reel Tension Duel Gauge, and ModalsManager.

var world: FishingWorld
var ui_layer: CanvasLayer
var safe_root: MarginContainer
var banner_panel: PanelContainer
var modals: ModalsManager

# HUD labels & controls
var _biome_btn: Button
var _env_btn: Button
var _coins_lbl: Label
var _daily_btn: Button
var _lure_pill: PanelContainer
var _lure_lbl: Label
var _duel_panel: PanelContainer
var _tension_bar: ColorRect
var _safe_zone_rect: ColorRect
var _tension_needle: ColorRect
var _stamina_bar: ProgressBar
var _duel_fish_lbl: Label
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

	# Wire world & manager signals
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
		show_toast("Achievement Unlocked: %s (+%d Coins)!" % [String(ach["title"]), int(ach["reward"])])
	)
	ThemeManager.theme_changed.connect(func(_tid: String): _apply_hud_theme())
	MonetizationManager.banner_visibility_changed.connect(_on_banner_changed)
	MonetizationManager.toast_requested.connect(show_toast)

	_apply_hud_theme()
	_update_coins(SaveManager.get_coins())
	_on_environment_changed(world.get_time_name(), world.get_weather_name(), String(world.current_biome.get("name", "Emerald River")))
	_on_fishing_state_changed("SAILING")

	# SafeArea AdMob banner initialization (auto-hidden if Remove Ads owned)
	MonetizationManager.show_banner()

	# First-time onboarding OR Offline Trap Welcome Back modal
	call_deferred("_check_startup_modals")


func _check_startup_modals() -> void:
	if not bool(SaveManager.get_setting("onboarding_done", false)):
		modals.open_onboarding(0)
	else:
		var pending := SaveManager.get_pending_trap_catches(false)
		if pending.size() > 0:
			modals.open_traps(true)
		elif SaveManager.can_claim_daily_reward():
			show_toast("Daily Reward ready! Tap 'Daily' to claim.")


func _build_hud() -> void:
	safe_root = MarginContainer.new()
	safe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_safe_area_margins()
	ui_layer.add_child(safe_root)

	var root_v := VBoxContainer.new()
	root_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_theme_constant_override("separation", 8)
	safe_root.add_child(root_v)

	# 1. Policy-Compliant SafeArea AdMob Banner Strip (top-center, never overlapping Android nav bar or gameplay buttons!)
	var banner_center := CenterContainer.new()
	banner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(banner_center)

	banner_panel = PanelContainer.new()
	banner_panel.custom_minimum_size = Vector2(468, 46)
	banner_center.add_child(banner_panel)

	var b_row := HBoxContainer.new()
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 14)
	banner_panel.add_child(b_row)
	var b_lbl := Label.new()
	b_lbl.text = "AdMob SafeArea Banner Slot"
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_row.add_child(b_lbl)
	var rm_btn := Button.new()
	rm_btn.text = "Remove Ads (USD 4.99)"
	rm_btn.add_theme_font_size_override("font_size", 12)
	rm_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		modals.open_shop(4)
	)
	b_row.add_child(rm_btn)

	# 2. Compact Top Navigation Bar (Light Mode Daylight Cards)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_v.add_child(top_bar)

	_biome_btn = Button.new()
	_biome_btn.text = "Emerald River"
	_biome_btn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); modals.open_biomes())
	top_bar.add_child(_biome_btn)

	_env_btn = Button.new()
	_env_btn.text = "Morning • Clear"
	_env_btn.tooltip_text = "Tap to rest & shift time of day"
	_env_btn.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); world.cycle_time_weather_manual())
	top_bar.add_child(_env_btn)

	var coin_pill := PanelContainer.new()
	top_bar.add_child(coin_pill)
	_coins_lbl = Label.new()
	_coins_lbl.text = "100 Coins"
	_coins_lbl.add_theme_font_size_override("font_size", 16)
	coin_pill.add_child(_coins_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var nav_defs := [
		["Shop", func(): modals.open_shop(0)],
		["Fishpedia", func(): modals.open_fishpedia()],
		["Aquarium", func(): modals.open_aquarium()],
		["Traps", func(): modals.open_traps(false)],
		["Daily", func(): modals.open_daily_rewards()],
		["Awards", func(): modals.open_achievements()],
		["⚙", func(): modals.open_settings_and_about()],
	]
	for item in nav_defs:
		var nb := Button.new()
		nb.text = String(item[0])
		var cb: Callable = item[1]
		nb.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); cb.call())
		top_bar.add_child(nb)
		if String(item[0]) == "Daily":
			_daily_btn = nb

	# 3. Toast notification banner (centered below HUD)
	var toast_center := CenterContainer.new()
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_center.add_child(_toast_panel)
	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_panel.add_child(_toast_lbl)

	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.timeout.connect(func(): _toast_panel.visible = false)
	add_child(_toast_timer)

	# Middle flexible spacer so the open-water split-view remains 100% unobstructed!
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(mid_spacer)

	# 4. Bottom Touch Controls & Context Gauges (strictly inside SafeArea)
	var bot_row := HBoxContainer.new()
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_row)

	# Bottom-Left: Boat Sailing & Sonar
	var left_controls := HBoxContainer.new()
	left_controls.add_theme_constant_override("separation", 8)
	bot_row.add_child(left_controls)

	_sail_left_btn = Button.new()
	_sail_left_btn.text = "◀ Sail"
	_sail_left_btn.custom_minimum_size = Vector2(96, 62)
	_sail_left_btn.button_down.connect(func(): world.move_input = -1.0)
	_sail_left_btn.button_up.connect(func(): if world.move_input < 0.0: world.move_input = 0.0)
	left_controls.add_child(_sail_left_btn)

	_sail_right_btn = Button.new()
	_sail_right_btn.text = "Sail ▶"
	_sail_right_btn.custom_minimum_size = Vector2(96, 62)
	_sail_right_btn.button_down.connect(func(): world.move_input = 1.0)
	_sail_right_btn.button_up.connect(func(): if world.move_input > 0.0: world.move_input = 0.0)
	left_controls.add_child(_sail_right_btn)

	_sonar_btn = Button.new()
	_sonar_btn.text = "Sonar"
	_sonar_btn.custom_minimum_size = Vector2(84, 62)
	_sonar_btn.pressed.connect(func(): world.trigger_sonar_ping())
	left_controls.add_child(_sonar_btn)

	# Bottom-Center: Lure Depth Pill OR Reel Tension Duel Gauge
	var center_box := CenterContainer.new()
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_child(center_box)

	_lure_pill = PanelContainer.new()
	_lure_pill.visible = false
	center_box.add_child(_lure_pill)
	_lure_lbl = Label.new()
	_lure_lbl.text = "Depth: 2.0m (Shallow)"
	_lure_lbl.add_theme_font_size_override("font_size", 15)
	_lure_pill.add_child(_lure_lbl)

	_duel_panel = PanelContainer.new()
	_duel_panel.visible = false
	_duel_panel.custom_minimum_size = Vector2(360, 74)
	center_box.add_child(_duel_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 5)
	_duel_panel.add_child(dv)

	_duel_fish_lbl = Label.new()
	_duel_fish_lbl.text = "Reeling Fish..."
	_duel_fish_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_duel_fish_lbl.add_theme_font_size_override("font_size", 14)
	dv.add_child(_duel_fish_lbl)

	# Tension Bar Track
	_tension_bar = ColorRect.new()
	_tension_bar.custom_minimum_size = Vector2(330, 18)
	_tension_bar.color = Color("#C94A44")
	dv.add_child(_tension_bar)

	_safe_zone_rect = ColorRect.new()
	_safe_zone_rect.color = Color("#2FA66A")
	_safe_zone_rect.size = Vector2(180, 18)
	_safe_zone_rect.position = Vector2(72, 0)
	_tension_bar.add_child(_safe_zone_rect)

	_tension_needle = ColorRect.new()
	_tension_needle.color = Color.WHITE
	_tension_needle.size = Vector2(6, 22)
	_tension_needle.position = Vector2(140, -2)
	_tension_bar.add_child(_tension_needle)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(330, 10)
	_stamina_bar.max_value = 1.0
	_stamina_bar.value = 1.0
	_stamina_bar.show_percentage = false
	dv.add_child(_stamina_bar)

	# Bottom-Right: Cast / Twitch / Hold-to-Reel Action Buttons
	var right_controls := HBoxContainer.new()
	right_controls.add_theme_constant_override("separation", 8)
	bot_row.add_child(right_controls)

	_secondary_btn = Button.new()
	_secondary_btn.text = "Reel In"
	_secondary_btn.custom_minimum_size = Vector2(92, 62)
	_secondary_btn.visible = false
	_secondary_btn.pressed.connect(func(): world.reel_back_lure())
	right_controls.add_child(_secondary_btn)

	_primary_btn = Button.new()
	_primary_btn.text = "Hold to Cast"
	_primary_btn.custom_minimum_size = Vector2(168, 66)
	_primary_btn.button_down.connect(_on_primary_down)
	_primary_btn.button_up.connect(_on_primary_up)
	right_controls.add_child(_primary_btn)


func _apply_safe_area_margins() -> void:
	var pad_l := 16
	var pad_r := 16
	var pad_t := 10
	var pad_b := 18 # Extra bottom clearance so Android native gesture/nav bar is never overlapped
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var scale_x := 1280.0 / float(win.x)
		var scale_y := 720.0 / float(win.y)
		pad_l = maxi(pad_l, int(safe.position.x * scale_x) + 8)
		pad_t = maxi(pad_t, int(safe.position.y * scale_y) + 6)
		pad_r = maxi(pad_r, int((win.x - safe.end.x) * scale_x) + 8)
		pad_b = maxi(pad_b, int((win.y - safe.end.y) * scale_y) + 16)
	safe_root.add_theme_constant_override("margin_left", pad_l)
	safe_root.add_theme_constant_override("margin_right", pad_r)
	safe_root.add_theme_constant_override("margin_top", pad_t)
	safe_root.add_theme_constant_override("margin_bottom", pad_b)


func _apply_hud_theme() -> void:
	safe_root.theme = ThemeManager.active_theme
	ThemeManager.style_primary_button(_primary_btn)
	var p := ThemeManager.palette()
	banner_panel.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(p["hud_pill"], p["border"], 10, 6, 1))
	_toast_panel.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(p["accent"], p["accent"], 12, 10, 1))
	_toast_lbl.add_theme_color_override("font_color", p["text_on_accent"])
	if SaveManager.can_claim_daily_reward():
		ThemeManager.style_warm_button(_daily_btn)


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
	_sail_left_btn.disabled = not sailing
	_sail_right_btn.disabled = not sailing
	_lure_pill.visible = (st == "LURE_ACTIVE")
	_duel_panel.visible = (st == "REEL_DUEL")
	_secondary_btn.visible = (st in ["LURE_ACTIVE", "CASTING"])

	match st:
		"SAILING":
			_primary_btn.text = "Hold to Cast"
			ThemeManager.style_primary_button(_primary_btn)
		"AIMING":
			_primary_btn.text = "Release to Cast!"
			ThemeManager.style_warm_button(_primary_btn)
		"CASTING":
			_primary_btn.text = "Casting..."
		"LURE_ACTIVE":
			_primary_btn.text = "Twitch / Jig"
			ThemeManager.style_primary_button(_primary_btn)
		"REEL_DUEL":
			_primary_btn.text = "HOLD TO REEL!"
			ThemeManager.style_warm_button(_primary_btn)


func _on_environment_changed(time_name: String, weather_name: String, biome_name: String) -> void:
	_biome_btn.text = biome_name
	_env_btn.text = "%s • %s" % [time_name, weather_name]


func _on_lure_depth_updated(depth_m: float, depth_zone: String, in_hotspot: bool) -> void:
	var hs_tag := "  ★ HOTSPOT!" if in_hotspot else ""
	_lure_lbl.text = "Depth: %.1fm (%s)%s" % [depth_m, depth_zone, hs_tag]


func _on_duel_updated(tension_v: float, s_min: float, s_max: float, stamina: float, fish_name: String) -> void:
	_duel_fish_lbl.text = "%s — Keep needle in GREEN!" % fish_name
	var w := _tension_bar.size.x
	_safe_zone_rect.position.x = s_min * w
	_safe_zone_rect.size.x = maxf(24.0, (s_max - s_min) * w)
	_tension_needle.position.x = clampf(tension_v * w - 3.0, 0.0, w - 6.0)
	_stamina_bar.value = stamina


func _on_fish_caught(catch_item: Dictionary, record_info: Dictionary) -> void:
	modals.open_catch_result(catch_item, record_info)


func _on_fish_escaped(reason: String) -> void:
	show_toast(reason)


func _on_banner_changed(visible_now: bool, _h: int) -> void:
	banner_panel.visible = visible_now and not SaveManager.is_remove_ads_owned()


func _update_coins(val: int) -> void:
	_coins_lbl.text = "%d Coins" % val


func show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer.start(3.0)
