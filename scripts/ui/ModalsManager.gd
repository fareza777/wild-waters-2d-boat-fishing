extends Control
class_name ModalsManager
## Overhauled Storybook Portrait Modal System (720x1280):
## - BIG, bold Rubik mobile typography (20-32px, zero tiny micro-text!)
## - ZERO walls of text: visual icons, fish photo-tiles, stat bars & chips!
## - Justified clean short biology notes where required by Standar F7 Developer.

signal modal_closed()

var _backdrop: ColorRect
var _center_host: CenterContainer
var _active_panel: Control = null
var _active_modal_name: String = ""
var _pending_catch: Dictionary = {}
var _selected_fishpedia_biome: String = "emerald_river"
var _selected_fishpedia_species: String = "rainbow_trout"
var _selected_shop_tab: int = 0
var _onboarding_step: int = 0
var _aquarium_nodes: Array[Dictionary] = []
var _aquarium_tank: Control = null
var _aquarium_decor: Control = null
var _aquarium_tap_target: Vector2 = Vector2.ZERO
var _aquarium_tap_timer: float = 0.0


func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_center_host = CenterContainer.new()
	_center_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center_host)

	ThemeManager.theme_changed.connect(_on_theme_changed)
	MonetizationManager.rewarded_ad_completed.connect(_on_rewarded_completed)
	MonetizationManager.purchase_completed.connect(_on_purchase_completed)
	_sync_theme()


func _process(delta: float) -> void:
	if visible and _active_modal_name == "aquarium" and is_instance_valid(_aquarium_tank):
		var w := _aquarium_tank.size.x
		var h := _aquarium_tank.size.y
		if _aquarium_tap_timer > 0.0:
			_aquarium_tap_timer = maxf(0.0, _aquarium_tap_timer - delta)
		if is_instance_valid(_aquarium_decor):
			_aquarium_decor.queue_redraw()
		for item in _aquarium_nodes:
			var tr: TextureRect = item["node"]
			if not is_instance_valid(tr):
				continue
			var pos: Vector2 = item["pos"]
			var dir: float = item["dir"]
			var spd: float = item["spd"]
			if _aquarium_tap_timer > 0.0:
				var to_tap := (_aquarium_tap_target - tr.size * 0.5) - pos
				if to_tap.length() > 20.0:
					dir = 1.0 if to_tap.x >= 0.0 else -1.0
					tr.flip_h = (dir < 0.0)
					pos += to_tap.normalized() * (spd * 1.9) * delta
			else:
				pos.x += dir * spd * delta
				pos.y += sin(Time.get_ticks_msec() * 0.002 + float(item["phase"])) * 14.0 * delta
			if pos.x < 14.0:
				dir = 1.0
				tr.flip_h = false
			elif pos.x > maxf(80.0, w - tr.size.x - 14.0):
				dir = -1.0
				tr.flip_h = true
			pos.y = clampf(pos.y, 24.0, maxf(60.0, h - tr.size.y - 68.0))
			item["pos"] = pos
			item["dir"] = dir
			tr.position = pos


func _sync_theme() -> void:
	theme = ThemeManager.active_theme
	_backdrop.color = ThemeManager.palette()["bg_overlay"]


func _on_theme_changed(_tid: String) -> void:
	_sync_theme()
	if visible and _active_modal_name != "":
		reopen_current()


func reopen_current() -> void:
	match _active_modal_name:
		"fishpedia": open_fishpedia()
		"shop": open_shop(_selected_shop_tab)
		"biomes": open_biomes()
		"aquarium": open_aquarium()
		"traps": open_traps()
		"daily": open_daily_rewards()
		"achievements": open_achievements()
		"settings": open_settings_and_about()
		"onboarding": open_onboarding(_onboarding_step)


func is_open() -> bool:
	return visible


func close_modal() -> void:
	if is_instance_valid(_active_panel):
		_active_panel.queue_free()
	_active_panel = null
	_active_modal_name = ""
	_aquarium_nodes.clear()
	_aquarium_tank = null
	visible = false
	AudioManager.play_sfx("ui_tap")
	modal_closed.emit()


func _begin_modal(modal_name: String, title_text: String, icon_key: String = "", width_px: float = 668.0, height_px: float = 920.0, show_close: bool = true) -> VBoxContainer:
	if is_instance_valid(_active_panel):
		_active_panel.queue_free()
	_aquarium_nodes.clear()
	_aquarium_tank = null
	_active_modal_name = modal_name
	visible = true
	_sync_theme()

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(width_px, height_px)
	_center_host.add_child(card)
	_active_panel = card

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	card.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root.add_child(header)

	if icon_key != "":
		var ic := TextureRect.new()
		ic.texture = ThemeManager.get_icon(icon_key)
		ic.custom_minimum_size = Vector2(44, 44)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header.add_child(ic)

	var title := ThemeManager.make_bold_label(title_text, 26, ThemeManager.palette()["accent"])
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)

	if show_close:
		var close_btn := Button.new()
		close_btn.icon = ThemeManager.get_icon("close")
		ThemeManager.style_circle_medallion(close_btn, ThemeManager.palette()["danger"], ThemeManager.palette()["danger_dark"], 50)
		close_btn.pressed.connect(close_modal)
		header.add_child(close_btn)

	root.add_child(HSeparator.new())
	return root


func _make_chip(label_text: String, bg: Color, text_col: Color = Color.WHITE) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", ThemeManager.make_card_style(bg, bg.darkened(0.18), bg.darkened(0.25), 14, 8))
	var l := ThemeManager.make_bold_label(label_text, 17, text_col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


func _make_fish_preview(catch_or_sp: Dictionary, preview_size: Vector2, morph_mode: int = 0, revealed: bool = true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = GameDatabase.get_fish_texture(int(catch_or_sp.get("archetype", 0)))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = preview_size
	var sh := load("res://shaders/fish_swim.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("swim_speed", 3.6 if revealed else 1.8)
	mat.set_shader_parameter("swim_amp", 3.2 if revealed else 1.5)
	mat.set_shader_parameter("species_tint", Color(String(catch_or_sp.get("tint", "#FFFFFF"))))
	mat.set_shader_parameter("morph_mode", morph_mode)
	mat.set_shader_parameter("reveal_amount", 1.0 if revealed else 0.04)
	tr.material = mat
	return tr


# ==================== 1. VISUAL 3-STEP ONBOARDING (ZERO WALL OF TEXT) ====================
func open_onboarding(step: int = 0) -> void:
	_onboarding_step = clampi(step, 0, 2)
	var steps := [
		{
			"icon": "map",
			"title": "Sail & Spot Hotspots",
			"body": "Use the arrow buttons to sail across serene waters. Look for circling seabirds and rising bubbles to find rare fish."
		},
		{
			"icon": "cast",
			"title": "Nibble, Strike & Hook!",
			"body": "Cast near mysterious fish shadows, tap TWITCH to attract a nibble, then tap SET HOOK fast when the red (!) flashes!"
		},
		{
			"icon": "trophy",
			"title": "Reel All the Way Up!",
			"body": "Hold REEL when the fish is TIRED to pull it up to your boat—release whenever it SURGES so your line never snaps!"
		}
	]
	var cur: Dictionary = steps[_onboarding_step]
	var root := _begin_modal("onboarding", "How to Play (%d / 3)" % (_onboarding_step + 1), String(cur["icon"]), 640, 520, false)

	var ic_center := CenterContainer.new()
	root.add_child(ic_center)
	var big_ic := TextureRect.new()
	big_ic.texture = ThemeManager.get_icon(String(cur["icon"]))
	big_ic.custom_minimum_size = Vector2(124, 124)
	big_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_center.add_child(big_ic)

	var h_lbl := ThemeManager.make_bold_label(String(cur["title"]), 28)
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(h_lbl)

	var rtl := ThemeManager.make_justified_rich_text(String(cur["body"]), 21)
	rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(rtl)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)

	if _onboarding_step >= 1:
		var skip_btn := Button.new()
		skip_btn.text = "Skip"
		skip_btn.custom_minimum_size = Vector2(130, 60)
		skip_btn.pressed.connect(func():
			SaveManager.set_setting("onboarding_done", true)
			close_modal()
		)
		footer.add_child(skip_btn)

	var next_btn := Button.new()
	next_btn.text = "START FISHING!" if _onboarding_step == 2 else "NEXT"
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.custom_minimum_size = Vector2(0, 64)
	next_btn.add_theme_font_size_override("font_size", 24)
	ThemeManager.style_primary_button(next_btn)
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		if _onboarding_step < 2:
			open_onboarding(_onboarding_step + 1)
		else:
			SaveManager.set_setting("onboarding_done", true)
			close_modal()
	)
	footer.add_child(next_btn)


# ==================== 2. HERO CATCH TROPHY CARD ====================
func open_catch_result(catch_item: Dictionary, record_info: Dictionary) -> void:
	_pending_catch = catch_item.duplicate(true)
	var title_str := "CATCH LANDED!"
	if bool(record_info.get("is_new_species", false)):
		title_str = "NEW SPECIES!"
	elif bool(record_info.get("is_personal_record", false)):
		title_str = "NEW RECORD!"

	var root := _begin_modal("catch", title_str, "trophy", 648, 820, false)

	var art_card := PanelContainer.new()
	art_card.custom_minimum_size = Vector2(0, 260)
	var is_special := String(catch_item.get("size_tier", "")) in ["Trophy", "Giant"] or String(catch_item.get("morph_id", "standard")) != "standard"
	var border_c := Color("#FFD452") if is_special else Color("#2AA1A8")
	art_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#155C68"), border_c, Color("#0C353D"), 20, 12))
	root.add_child(art_card)
	art_card.add_child(_make_fish_preview(catch_item, Vector2(400, 224), int(catch_item.get("morph_shader_mode", 0)), true))

	# Pop-in celebratory scale tween
	if is_instance_valid(_active_panel):
		_active_panel.scale = Vector2(0.88, 0.88)
		_active_panel.pivot_offset = Vector2(324, 410)
		var tw := create_tween()
		tw.tween_property(_active_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var name_lbl := ThemeManager.make_bold_label(String(catch_item["name"]), 32)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(name_lbl)

	# Visual Size Comparison Ruler vs Boat
	var pct_boat := clampf((float(catch_item["length_cm"]) / 280.0) * 100.0, 4.0, 100.0)
	var ruler_lbl := ThemeManager.make_bold_label("Length: %.1f cm (%.0f%% of Rowboat)" % [float(catch_item["length_cm"]), pct_boat], 16, ThemeManager.palette()["text_secondary"])
	ruler_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(ruler_lbl)

	# Visual Stat Chips Row (no dense text lines!)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	root.add_child(chips)
	chips.add_child(_make_chip("%.2f kg" % float(catch_item["weight_kg"]), ThemeManager.palette()["accent"]))
	chips.add_child(_make_chip("%.1f cm" % float(catch_item["length_cm"]), Color("#2B6EA8")))
	chips.add_child(_make_chip(String(catch_item["size_tier"]), ThemeManager.palette()["accent_warm"]))
	if String(catch_item.get("morph_id", "standard")) != "standard":
		chips.add_child(_make_chip(String(catch_item["morph_label"]), Color("#A83B66")))

	var sp := GameDatabase.get_species(String(catch_item["species_id"]))
	if not sp.is_empty():
		var short_fact := String(sp["description"]).split(".")[0] + "."
		var fact := ThemeManager.make_justified_rich_text(short_fact, 19)
		fact.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(fact)

	# Giant Primary Sell / 2x Value Buttons
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	root.add_child(row1)

	var sell_btn := Button.new()
	sell_btn.text = "SELL  +%d" % int(catch_item["value"])
	sell_btn.icon = ThemeManager.get_icon("coin")
	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_btn.custom_minimum_size = Vector2(0, 68)
	sell_btn.add_theme_font_size_override("font_size", 22)
	ThemeManager.style_primary_button(sell_btn)
	sell_btn.pressed.connect(func():
		SaveManager.add_coins(int(_pending_catch["value"]))
		AudioManager.play_sfx("coin")
		close_modal()
		MonetizationManager.maybe_show_interstitial(false)
	)
	row1.add_child(sell_btn)

	var dbl_btn := Button.new()
	dbl_btn.text = "2X  +%d" % (int(catch_item["value"]) * 2)
	dbl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dbl_btn.custom_minimum_size = Vector2(0, 68)
	dbl_btn.add_theme_font_size_override("font_size", 22)
	ThemeManager.style_warm_button(dbl_btn)
	dbl_btn.pressed.connect(func(): MonetizationManager.show_rewarded_ad("double_catch"))
	row1.add_child(dbl_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	root.add_child(row2)

	var aq_btn := Button.new()
	var aq_full: bool = (SaveManager.data["aquarium"] as Array).size() >= SaveManager.MAX_AQUARIUM_FISH
	aq_btn.text = "Tank Full" if aq_full else "Keep in Tank"
	aq_btn.icon = ThemeManager.get_icon("tank")
	aq_btn.disabled = aq_full
	aq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aq_btn.custom_minimum_size = Vector2(0, 58)
	aq_btn.pressed.connect(func():
		if SaveManager.add_to_aquarium(_pending_catch):
			AudioManager.play_sfx("plop")
			MonetizationManager.toast_requested.emit("Added to Aquarium!")
			close_modal()
	)
	row2.add_child(aq_btn)

	var share_btn := Button.new()
	share_btn.text = "Share Card"
	share_btn.icon = ThemeManager.get_icon("share")
	share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_btn.custom_minimum_size = Vector2(0, 58)
	share_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		MonetizationManager.generate_and_share_catch_card(_pending_catch)
	)
	row2.add_child(share_btn)


# ==================== 3. VISUAL PHOTO-CARD FISHPEDIA (96 SPECIES) ====================
func open_fishpedia() -> void:
	var fp: Dictionary = SaveManager.data["fishpedia"]
	var root := _begin_modal("fishpedia", "Fishpedia (%d / 96)" % fp.size(), "book", 668, 1020)

	# 2x2 Biome Tabs
	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	root.add_child(tabs)
	for b in GameDatabase.biomes:
		var bid: String = b["id"]
		var btn := Button.new()
		btn.text = String(b["name"]).replace(" & Creek", "").replace("Tropical ", "")
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48)
		btn.add_theme_font_size_override("font_size", 18)
		if bid == _selected_fishpedia_biome:
			ThemeManager.style_primary_button(btn, 16)
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			_selected_fishpedia_biome = bid
			var list: Array = GameDatabase.species_by_biome.get(bid, [])
			if list.size() > 0:
				_selected_fishpedia_species = String(list[0]["id"])
			open_fishpedia()
		)
		tabs.add_child(btn)

	var biome_species: Array = GameDatabase.species_by_biome.get(_selected_fishpedia_biome, [])
	var sel := GameDatabase.get_species(_selected_fishpedia_species)
	if sel.is_empty() and biome_species.size() > 0:
		sel = biome_species[0]
	var is_caught := fp.has(String(sel["id"]))
	var rec: Dictionary = fp.get(String(sel["id"]), {})

	# Spotlight Card (Big Visual Art + Chips + Clean Short Justified Note)
	var spot := PanelContainer.new()
	spot.add_theme_stylebox_override("panel", ThemeManager.make_card_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], ThemeManager.palette()["border_dark"], 18, 14))
	root.add_child(spot)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	spot.add_child(sv)

	var top_s := HBoxContainer.new()
	top_s.add_theme_constant_override("separation", 14)
	sv.add_child(top_s)

	var img_box := PanelContainer.new()
	img_box.custom_minimum_size = Vector2(204, 122)
	img_box.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#144D5A"), Color("#298F96"), Color("#0B2E36"), 14, 6))
	top_s.add_child(img_box)
	img_box.add_child(_make_fish_preview(sel, Vector2(186, 106), 0, is_caught))

	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_theme_constant_override("separation", 6)
	top_s.add_child(mv)
	mv.add_child(ThemeManager.make_bold_label(String(sel["name"]) if is_caught else "Undiscovered Fish", 22))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	mv.add_child(chips)
	chips.add_child(_make_chip(String(sel["depth_zone"]), ThemeManager.palette()["accent"]))
	chips.add_child(_make_chip(String(sel["rarity"]), GameDatabase.RARITY_COLORS.get(String(sel["rarity"]), Color("#3B6E5C"))))
	var rec_txt := "Best: %.2f kg • Morphs %d/5" % [float(rec.get("best_kg", 0.0)), (rec.get("morphs", []) as Array).size()] if is_caught else "Best Lure: " + String(GameDatabase.get_lure(String(sel["best_lure"])).get("name", "Any"))
	mv.add_child(ThemeManager.make_bold_label(rec_txt, 16, ThemeManager.palette()["text_secondary"]))

	var bio := String(sel["description"]) if is_caught else "Cast into %s waters during %s to discover this species." % [String(sel["depth_zone"]), ", ".join(PackedStringArray(sel["active_times"]))]
	sv.add_child(ThemeManager.make_justified_rich_text(bio, 17))

	# Visual Photo-Tile Grid (Real Fish Sprites / Silhouettes — ZERO ugly text-only boxes!)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for sp in biome_species:
		var sid: String = sp["id"]
		var discovered := fp.has(sid)
		var is_sel := (sid == _selected_fishpedia_species)

		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0, 118)
		if is_sel:
			ThemeManager.style_primary_button(tile, 16)
		tile.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			_selected_fishpedia_species = sid
			open_fishpedia()
		)
		grid.add_child(tile)

		var tv := VBoxContainer.new()
		tv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tv)

		var fthumb := _make_fish_preview(sp, Vector2(132, 66), 0, discovered)
		fthumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(fthumb)

		var flbl := ThemeManager.make_bold_label(
			String(sp["name"]) if discovered else "???",
			15,
			Color.WHITE if is_sel else ThemeManager.palette()["text_primary"]
		)
		flbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flbl.clip_text = true
		flbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(flbl)


# ==================== 4. LIVE PERSONAL AQUARIUM ====================
func open_aquarium() -> void:
	var aq: Array = SaveManager.data["aquarium"]
	var root := _begin_modal("aquarium", "My Aquarium (%d / %d)" % [aq.size(), SaveManager.MAX_AQUARIUM_FISH], "tank", 668, 940)

	var tank_frame := PanelContainer.new()
	tank_frame.custom_minimum_size = Vector2(0, 560)
	tank_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tank_frame.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#1A6B78"), ThemeManager.palette()["accent"], ThemeManager.palette()["accent_dark"], 20, 0))
	root.add_child(tank_frame)

	_aquarium_tank = Control.new()
	_aquarium_tank.clip_contents = true
	_aquarium_tank.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tank_frame.add_child(_aquarium_tank)

	var bg_caustics := ColorRect.new()
	bg_caustics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/underwater_caustics.gdshader")
	mat.set_shader_parameter("water_top", Color("#26A3AE"))
	mat.set_shader_parameter("water_deep", Color("#0D3E52"))
	mat.set_shader_parameter("ray_intensity", 0.58)
	bg_caustics.material = mat
	_aquarium_tank.add_child(bg_caustics)

	# Interactive Painted Gravel Seabed, Plants, Aerator Bubbles & Tap-Glass Ripples!
	_aquarium_decor = Control.new()
	_aquarium_decor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aquarium_decor.mouse_filter = Control.MOUSE_FILTER_STOP
	_aquarium_decor.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed:
			_aquarium_tap_target = ev.position
			_aquarium_tap_timer = 2.4
			AudioManager.play_sfx("plop", 0.16)
	)
	_aquarium_decor.draw.connect(_draw_aquarium_decor)
	_aquarium_tank.add_child(_aquarium_decor)

	if aq.is_empty():
		var empty_lbl := ThemeManager.make_bold_label("Catch fish and tap 'Keep in Tank'\nto build your live aquarium!", 22, Color.WHITE)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_aquarium_tank.add_child(empty_lbl)
	else:
		for i in range(aq.size()):
			var fdata: Dictionary = aq[i]
			var tr := _make_fish_preview(fdata, Vector2(150, 84), int(fdata.get("morph_shader_mode", 0)), true)
			var dir := 1.0 if (i % 2 == 0) else -1.0
			tr.flip_h = (dir < 0.0)
			var start_p := Vector2(randf_range(28.0, 420.0), randf_range(35.0, 440.0))
			tr.position = start_p
			_aquarium_tank.add_child(tr)
			_aquarium_nodes.append({
				"node": tr, "pos": start_p, "dir": dir, "spd": randf_range(34.0, 66.0), "phase": randf() * TAU
			})

	var roster_scroll := ScrollContainer.new()
	roster_scroll.custom_minimum_size = Vector2(0, 146)
	root.add_child(roster_scroll)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	roster_scroll.add_child(hbox)

	for i in range(aq.size()):
		var fdata: Dictionary = aq[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(210, 126)
		hbox.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		v.add_child(ThemeManager.make_bold_label(String(fdata["name"]), 17))
		v.add_child(ThemeManager.make_bold_label("%.2f kg • %s" % [float(fdata["weight_kg"]), String(fdata["morph_label"])], 14, ThemeManager.palette()["text_secondary"]))
		var idx := i
		var sell_b := Button.new()
		sell_b.text = "Sell +%d" % int(fdata["value"])
		sell_b.add_theme_font_size_override("font_size", 17)
		ThemeManager.style_primary_button(sell_b, 14)
		sell_b.pressed.connect(func():
			SaveManager.remove_from_aquarium(idx)
			AudioManager.play_sfx("coin")
			open_aquarium()
		)
		v.add_child(sell_b)


# ==================== 5. SHOP, BOATS & REMOVE ADS (VISUAL STAT BARS) ====================
func open_shop(tab_idx: int = 0) -> void:
	_selected_shop_tab = tab_idx
	var root := _begin_modal("shop", "Shop • %d Coins" % SaveManager.get_coins(), "shop", 668, 980)

	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	root.add_child(tabs)
	var tab_names := ["Rod & Reel", "Line & Sonar", "Lures & Bait", "Boats"]
	for i in range(tab_names.size()):
		var b := Button.new()
		b.text = tab_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", 17)
		if i == _selected_shop_tab:
			ThemeManager.style_primary_button(b, 16)
		var tid := i
		b.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); open_shop(tid))
		tabs.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)

	match _selected_shop_tab:
		0:
			_add_gear_upgrade_card(body, "rods", "Fishing Rod", "Cast & Depth")
			_add_gear_upgrade_card(body, "reels", "Fishing Reel", "Speed & Drag")
		1:
			_add_gear_upgrade_card(body, "lines", "Fishing Line", "Safe Zone")
			_add_gear_upgrade_card(body, "sonars", "Fish Sonar", "Depth Reveal")
		2:
			for lure in GameDatabase.gear.get("lures", []):
				var lid: String = lure["id"]
				var owned := SaveManager.is_lure_owned(lid)
				var equipped := String(SaveManager.data.get("equipped_lure", "")) == lid
				var card := PanelContainer.new()
				body.add_child(card)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 12)
				card.add_child(row)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info)
				info.add_child(ThemeManager.make_bold_label(String(lure["name"]), 21))
				info.add_child(ThemeManager.make_bold_label("%s Water • Bite +%.0f%%" % [String(lure["preferred_depth"]), (float(lure["bite_bonus"]) - 1.0) * 100.0], 16, ThemeManager.palette()["text_secondary"]))
				var btn := Button.new()
				btn.custom_minimum_size = Vector2(150, 56)
				btn.add_theme_font_size_override("font_size", 18)
				if equipped:
					btn.text = "EQUIPPED"
					btn.disabled = true
				elif owned:
					btn.text = "EQUIP"
					ThemeManager.style_primary_button(btn, 16)
				else:
					btn.text = "%d" % int(lure["cost"])
					btn.icon = ThemeManager.get_icon("coin")
					btn.disabled = SaveManager.get_coins() < int(lure["cost"])
					ThemeManager.style_warm_button(btn, 16)
				btn.pressed.connect(func():
					if SaveManager.buy_or_equip_lure(lid):
						AudioManager.play_sfx("coin")
						open_shop(2)
				)
				row.add_child(btn)
		3:
			var cur_boat := SaveManager.get_gear_level("boats")
			for b_item in GameDatabase.gear.get("boats", []):
				var tier := int(b_item["tier"])
				var card := PanelContainer.new()
				body.add_child(card)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 14)
				card.add_child(row)
				var btex := TextureRect.new()
				btex.texture = GameDatabase.get_boat_texture(tier)
				btex.custom_minimum_size = Vector2(168, 96)
				btex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				btex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(btex)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info.add_theme_constant_override("separation", 6)
				row.add_child(info)
				info.add_child(ThemeManager.make_bold_label(String(b_item["name"]), 21))
				info.add_child(ThemeManager.make_bold_label("Speed %d  •  %d Traps" % [int(b_item["speed"]), int(b_item["trap_slots"])], 16, ThemeManager.palette()["text_secondary"]))
				var btn := Button.new()
				btn.custom_minimum_size = Vector2(0, 50)
				if tier <= cur_boat:
					btn.text = "ACTIVE BOAT" if tier == cur_boat else "OWNED"
					btn.disabled = true
				elif tier == cur_boat + 1:
					btn.text = "UPGRADE • %d" % int(b_item["cost"])
					btn.icon = ThemeManager.get_icon("coin")
					btn.disabled = SaveManager.get_coins() < int(b_item["cost"])
					ThemeManager.style_primary_button(btn, 16)
					btn.pressed.connect(func():
						if SaveManager.upgrade_gear("boats"):
							AudioManager.play_sfx("coin")
							open_shop(3)
					)
				else:
					btn.text = "LOCKED"
					btn.disabled = true
				info.add_child(btn)
		4:
			var card := PanelContainer.new()
			body.add_child(card)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 16)
			card.add_child(v)
			v.add_child(ThemeManager.make_bold_label("Remove Ads Forever", 28))
			var perks := HBoxContainer.new()
			perks.add_theme_constant_override("separation", 8)
			v.add_child(perks)
			perks.add_child(_make_chip("No Banners", ThemeManager.palette()["accent"]))
			perks.add_child(_make_chip("No Popups", ThemeManager.palette()["accent"]))
			perks.add_child(_make_chip("One-Time", ThemeManager.palette()["accent_warm"]))
			v.add_child(ThemeManager.make_justified_rich_text(
				"One transparent purchase removes all banner and interstitial ads forever while keeping optional 2x bonuses whenever you choose.",
				20
			))
			var buy_btn := Button.new()
			buy_btn.custom_minimum_size = Vector2(0, 68)
			buy_btn.add_theme_font_size_override("font_size", 24)
			if SaveManager.is_remove_ads_owned():
				buy_btn.text = "REMOVE ADS ACTIVE ✓"
				buy_btn.disabled = true
			else:
				buy_btn.text = "REMOVE ADS — %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL
				ThemeManager.style_warm_button(buy_btn, 22)
				buy_btn.pressed.connect(func(): MonetizationManager.purchase_remove_ads())
			v.add_child(buy_btn)
			var rest_btn := Button.new()
			rest_btn.text = "Restore Purchase"
			rest_btn.custom_minimum_size = Vector2(0, 54)
			rest_btn.pressed.connect(func(): MonetizationManager.restore_purchases())
			v.add_child(rest_btn)


func _add_gear_upgrade_card(parent: Control, category: String, label_title: String, stat_name: String) -> void:
	var list: Array = GameDatabase.gear.get(category, [])
	var lvl := SaveManager.get_gear_level(category)
	var cur: Dictionary = list[lvl]
	var has_next := lvl + 1 < list.size()

	var card := PanelContainer.new()
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var t := ThemeManager.make_bold_label("%s: %s" % [label_title, String(cur["name"])], 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(_make_chip("Lv %d / %d" % [lvl + 1, list.size()], ThemeManager.palette()["accent"]))

	var pb := ProgressBar.new()
	pb.max_value = float(list.size())
	pb.value = float(lvl + 1)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 16)
	v.add_child(pb)

	var st_lbl := ThemeManager.make_bold_label(
		"%s -> Next: %s" % [stat_name, String(list[lvl + 1]["name"])] if has_next else "%s MAXED!" % stat_name,
		17, ThemeManager.palette()["text_secondary"]
	)
	v.add_child(st_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 58)
	btn.add_theme_font_size_override("font_size", 21)
	if has_next:
		var cost := int(list[lvl + 1]["cost"])
		btn.text = "UPGRADE • %d" % cost
		btn.icon = ThemeManager.get_icon("coin")
		btn.disabled = SaveManager.get_coins() < cost
		ThemeManager.style_primary_button(btn, 18)
		btn.pressed.connect(func():
			if SaveManager.upgrade_gear(category):
				AudioManager.play_sfx("coin")
				open_shop(_selected_shop_tab)
		)
	else:
		btn.text = "MAX TIER ✓"
		btn.disabled = true
	v.add_child(btn)


# ==================== 6. BIOMES MAP MODAL ====================
func open_biomes() -> void:
	var root := _begin_modal("biomes", "World Waters", "map", 668, 980)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 12)
	scroll.add_child(list_v)

	var cur_bid := String(SaveManager.data.get("current_biome", "emerald_river"))
	var fp: Dictionary = SaveManager.data["fishpedia"]

	for b in GameDatabase.biomes:
		var bid: String = b["id"]
		var unlocked := SaveManager.is_biome_unlocked(bid)
		var sp_list: Array = GameDatabase.species_by_biome.get(bid, [])
		var found := 0
		for sp in sp_list:
			if fp.has(String(sp["id"])):
				found += 1

		var card := PanelContainer.new()
		list_v.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)

		var preview := TextureRect.new()
		preview.texture = GameDatabase.biome_textures.get(bid, null)
		preview.custom_minimum_size = Vector2(0, 102)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		v.add_child(preview)

		var row := HBoxContainer.new()
		v.add_child(row)
		var nl := ThemeManager.make_bold_label(String(b["name"]), 21)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nl)
		row.add_child(_make_chip("%d / %d" % [found, sp_list.size()], ThemeManager.palette()["accent"]))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 54)
		btn.add_theme_font_size_override("font_size", 20)
		if bid == cur_bid:
			btn.text = "SAILING HERE"
			btn.disabled = true
		elif unlocked:
			btn.text = "SAIL HERE"
			ThemeManager.style_primary_button(btn, 18)
			btn.pressed.connect(func():
				SaveManager.unlock_or_select_biome(bid)
				AudioManager.play_sfx("wake")
				close_modal()
			)
		else:
			var cost := int(b["unlock_cost"])
			btn.text = "UNLOCK • %d" % cost
			btn.icon = ThemeManager.get_icon("coin")
			btn.disabled = SaveManager.get_coins() < cost
			ThemeManager.style_warm_button(btn, 18)
			btn.pressed.connect(func():
				if SaveManager.unlock_or_select_biome(bid):
					AudioManager.play_sfx("coin")
					close_modal()
			)
		v.add_child(btn)


# ==================== 7. OFFLINE FISH TRAPS ====================
func open_traps(welcome_back: bool = false) -> void:
	var traps: Array = SaveManager.data["traps"]
	var max_slots := SaveManager.get_max_traps()
	var pending := SaveManager.get_pending_trap_catches(false)
	var title := "Welcome Back!" if welcome_back else "Fish Traps (%d / %d)" % [traps.size(), max_slots]
	var root := _begin_modal("traps", title, "trap", 648, 660)

	root.add_child(ThemeManager.make_justified_rich_text(
		"Deploy Fish Traps to earn passive catches while offline (up to 8 hours). Upgrade boats for up to 4 traps!",
		20
	))

	var info_card := PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(info_card)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	info_card.add_child(iv)

	var now := int(Time.get_unix_time_from_system())
	if traps.is_empty():
		iv.add_child(ThemeManager.make_bold_label("No traps deployed yet.", 20, ThemeManager.palette()["text_secondary"]))
	else:
		for i in range(traps.size()):
			var tr_d: Dictionary = traps[i]
			var mins := int((now - int(tr_d.get("deployed_at", now))) / 60)
			var bname := String(GameDatabase.get_biome(String(tr_d.get("biome_id", "emerald_river"))).get("name", "Water"))
			iv.add_child(ThemeManager.make_bold_label("Trap #%d • %s (%dm)" % [i + 1, bname, mins], 19))

	iv.add_child(ThemeManager.make_bold_label("Ready to Claim: %d catches" % pending.size(), 22, ThemeManager.palette()["accent"]))

	var deploy_btn := Button.new()
	deploy_btn.text = "DEPLOY TRAP (%d/%d)" % [traps.size(), max_slots]
	deploy_btn.custom_minimum_size = Vector2(0, 58)
	deploy_btn.disabled = traps.size() >= max_slots
	deploy_btn.pressed.connect(func():
		if SaveManager.deploy_trap(String(SaveManager.data["current_biome"])):
			AudioManager.play_sfx("plop")
			open_traps(false)
	)
	root.add_child(deploy_btn)

	var claim_btn := Button.new()
	claim_btn.text = "CLAIM ALL (%d)" % pending.size()
	claim_btn.custom_minimum_size = Vector2(0, 62)
	claim_btn.disabled = pending.is_empty()
	ThemeManager.style_primary_button(claim_btn, 18)
	claim_btn.pressed.connect(func():
		var res := SaveManager.collect_all_traps(false, false)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("+%d Coins from traps!" % int(res["coins"]))
		open_traps(false)
	)
	root.add_child(claim_btn)

	var boost_btn := Button.new()
	boost_btn.text = "2X INSTANT HAUL [AD]"
	boost_btn.custom_minimum_size = Vector2(0, 60)
	boost_btn.disabled = traps.is_empty()
	ThemeManager.style_warm_button(boost_btn, 18)
	boost_btn.pressed.connect(func(): MonetizationManager.show_rewarded_ad("trap_boost"))
	root.add_child(boost_btn)


# ==================== 8. 7-DAY DAILY REWARDS + 3 DAILY EXPEDITIONS ====================
func open_daily_rewards() -> void:
	var root := _begin_modal("daily", "Daily Rewards & Missions", "daily", 664, 940)
	var streak := int(SaveManager.data["daily"].get("streak_day", 0))
	var can_claim := SaveManager.can_claim_daily_reward()

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var main_v := VBoxContainer.new()
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_v.add_theme_constant_override("separation", 12)
	scroll.add_child(main_v)

	main_v.add_child(ThemeManager.make_bold_label("Today's Expeditions (Daily Missions)", 22, ThemeManager.palette()["accent"]))
	var missions := SaveManager.get_daily_missions()
	for i in range(missions.size()):
		var m: Dictionary = missions[i]
		var mc := PanelContainer.new()
		main_v.add_child(mc)
		var mr := HBoxContainer.new()
		mr.add_theme_constant_override("separation", 10)
		mc.add_child(mr)
		var mv := VBoxContainer.new()
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mr.add_child(mv)
		mv.add_child(ThemeManager.make_bold_label("%s (%d/%d)" % [String(m["title"]), int(m["progress"]), int(m["target"])], 19))
		mv.add_child(ThemeManager.make_bold_label(String(m["desc"]), 15, ThemeManager.palette()["text_secondary"]))
		var pb := ProgressBar.new()
		pb.max_value = float(m["target"])
		pb.value = float(m["progress"])
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 10)
		mv.add_child(pb)
		var idx := i
		var mb := Button.new()
		mb.custom_minimum_size = Vector2(138, 52)
		if bool(m["claimed"]):
			mb.text = "DONE ✓"
			mb.disabled = true
		elif int(m["progress"]) >= int(m["target"]):
			mb.text = "+%d" % int(m["reward"])
			mb.icon = ThemeManager.get_icon("coin")
			ThemeManager.style_warm_button(mb, 16)
			mb.pressed.connect(func():
				SaveManager.claim_daily_mission(idx)
				AudioManager.play_sfx("coin")
				open_daily_rewards()
			)
		else:
			mb.text = "+%d" % int(m["reward"])
			mb.disabled = true
		mr.add_child(mb)

	main_v.add_child(ThemeManager.make_bold_label("7-Day Login Streak", 22, ThemeManager.palette()["accent"]))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	main_v.add_child(grid)

	for i in range(GameDatabase.daily_rewards.size()):
		var r: Dictionary = GameDatabase.daily_rewards[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_today := (i == streak and can_claim)
		var claimed := i < streak
		if is_today:
			card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#FFF2D6"), ThemeManager.palette()["accent_warm"], ThemeManager.palette()["accent_warm_dark"], 16, 8))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var dl := ThemeManager.make_bold_label(String(r["label"]), 16)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(dl)
		var amt := ThemeManager.make_bold_label("+%d" % int(r["amount"]), 22, ThemeManager.palette()["accent"])
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(amt)
		var st := ThemeManager.make_bold_label("DONE ✓" if claimed else ("TODAY!" if is_today else "LOCKED"), 13, ThemeManager.palette()["text_secondary"])
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)

	var claim_btn := Button.new()
	claim_btn.custom_minimum_size = Vector2(0, 62)
	claim_btn.add_theme_font_size_override("font_size", 22)
	claim_btn.text = "CLAIM TODAY'S LOGIN GIFT!" if can_claim else "CLAIMED — RETURN TOMORROW"
	claim_btn.disabled = not can_claim
	ThemeManager.style_primary_button(claim_btn, 20)
	claim_btn.pressed.connect(func():
		var rew := SaveManager.claim_daily_reward()
		if not rew.is_empty():
			AudioManager.play_sfx("coin")
			MonetizationManager.toast_requested.emit("+%d Daily Coins!" % int(rew["amount"]))
			open_daily_rewards()
	)
	root.add_child(claim_btn)


# ==================== 9. ACHIEVEMENTS ====================
func open_achievements() -> void:
	var claimed: Array = SaveManager.data["achievements_claimed"]
	var root := _begin_modal("achievements", "Awards (%d / %d)" % [claimed.size(), GameDatabase.achievements.size()], "trophy", 668, 940)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 10)
	scroll.add_child(list_v)

	for ach in GameDatabase.achievements:
		var aid: String = ach["id"]
		var done := aid in claimed
		var cur_v := mini(SaveManager.get_metric_value(String(ach["metric"])), int(ach["target"]))
		var tgt := int(ach["target"])

		var card := PanelContainer.new()
		list_v.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)
		var t := ThemeManager.make_bold_label(("✓ " if done else "") + String(ach["title"]), 20, ThemeManager.palette()["accent"] if done else ThemeManager.palette()["text_primary"])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(t)
		top.add_child(_make_chip("+%d" % int(ach["reward"]), ThemeManager.palette()["accent_warm"]))

		var d := ThemeManager.make_bold_label("%d / %d — %s" % [cur_v, tgt, String(ach["desc"])], 16, ThemeManager.palette()["text_secondary"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)

		var pb := ProgressBar.new()
		pb.max_value = float(tgt)
		pb.value = float(cur_v)
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 12)
		v.add_child(pb)


# ==================== 10. SETTINGS & ABOUT (STANDAR F7 DEVELOPER) ====================
func open_settings_and_about() -> void:
	var root := _begin_modal("settings", "Settings & About", "gear", 668, 960)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)

	v.add_child(ThemeManager.make_bold_label("Nature Ambience (No Music)", 20))
	var amb_s := HSlider.new()
	amb_s.min_value = 0.0
	amb_s.max_value = 1.0
	amb_s.step = 0.05
	amb_s.value = float(SaveManager.get_setting("ambience_volume", 0.78))
	amb_s.value_changed.connect(func(val: float): SaveManager.set_setting("ambience_volume", val); AudioManager.apply_volumes())
	v.add_child(amb_s)

	v.add_child(ThemeManager.make_bold_label("Sound Effects (SFX)", 20))
	var sfx_s := HSlider.new()
	sfx_s.min_value = 0.0
	sfx_s.max_value = 1.0
	sfx_s.step = 0.05
	sfx_s.value = float(SaveManager.get_setting("sfx_volume", 0.85))
	sfx_s.value_changed.connect(func(val: float): SaveManager.set_setting("sfx_volume", val); AudioManager.apply_volumes())
	v.add_child(sfx_s)

	v.add_child(ThemeManager.make_bold_label("Theme Palette", 20))
	var th_row := HBoxContainer.new()
	th_row.add_theme_constant_override("separation", 10)
	v.add_child(th_row)
	for tid in ["light", "dark", "nature"]:
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 52)
		tb.text = "Light" if tid == "light" else ("Dark" if tid == "dark" else "Nature")
		if ThemeManager.current_theme_id == tid:
			ThemeManager.style_primary_button(tb, 16)
		var id_copy: String = tid
		tb.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); ThemeManager.set_theme_mode(id_copy))
		th_row.add_child(tb)

	var hap_cb := CheckButton.new()
	hap_cb.text = "Vibration Haptics"
	hap_cb.button_pressed = bool(SaveManager.get_setting("haptics", true))
	hap_cb.toggled.connect(func(on: bool): SaveManager.set_setting("haptics", on))
	v.add_child(hap_cb)

	var gq_row := HBoxContainer.new()
	gq_row.add_theme_constant_override("separation", 8)
	v.add_child(gq_row)
	gq_row.add_child(ThemeManager.make_bold_label("Graphics:", 19))
	var cur_q := String(SaveManager.get_setting("graphics_quality", "high"))
	for q in ["low", "medium", "high"]:
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 48)
		qb.text = q.capitalize()
		if cur_q == q:
			ThemeManager.style_primary_button(qb, 14)
		var q_copy: String = q
		qb.pressed.connect(func(): SaveManager.set_setting("graphics_quality", q_copy); open_settings_and_about())
		gq_row.add_child(qb)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 10)
	v.add_child(util_row)
	var tut_b := Button.new()
	tut_b.text = "Tutorial"
	tut_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_b.custom_minimum_size = Vector2(0, 52)
	tut_b.pressed.connect(func(): open_onboarding(0))
	util_row.add_child(tut_b)
	var mov_b := Button.new()
	mov_b.text = "Watch Intro Movie"
	mov_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mov_b.custom_minimum_size = Vector2(0, 52)
	mov_b.pressed.connect(func():
		close_modal()
		get_tree().change_scene_to_file("res://scenes/splash/DualSplash.tscn")
	)
	util_row.add_child(mov_b)

	# Remove Ads IAP Card (cleanly placed inside Settings!)
	var iap_card := PanelContainer.new()
	iap_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#FFF5E0"), ThemeManager.palette()["accent_warm"], ThemeManager.palette()["accent_warm_dark"], 18, 16))
	v.add_child(iap_card)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	iap_card.add_child(iv)
	iv.add_child(ThemeManager.make_bold_label("Remove Ads Forever — %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL, 22, Color("#8F4E0C")))
	var iap_row := HBoxContainer.new()
	iap_row.add_theme_constant_override("separation", 10)
	iv.add_child(iap_row)
	var buy_ads_btn := Button.new()
	buy_ads_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_ads_btn.custom_minimum_size = Vector2(0, 56)
	if SaveManager.is_remove_ads_owned():
		buy_ads_btn.text = "Remove Ads Active ✓"
		buy_ads_btn.disabled = true
	else:
		buy_ads_btn.text = "Buy %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL
		ThemeManager.style_warm_button(buy_ads_btn, 16)
		buy_ads_btn.pressed.connect(func(): MonetizationManager.purchase_remove_ads())
	iap_row.add_child(buy_ads_btn)
	var rest_b := Button.new()
	rest_b.text = "Restore"
	rest_b.custom_minimum_size = Vector2(140, 56)
	rest_b.pressed.connect(func(): MonetizationManager.restore_purchases())
	iap_row.add_child(rest_b)

	# About F7 Developer
	var about_card := PanelContainer.new()
	about_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], ThemeManager.palette()["border_dark"], 18, 16))
	v.add_child(about_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	about_card.add_child(rv)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 12)
	rv.add_child(brand_row)
	if ResourceLoader.exists("res://assets/brand/f7_mark.svg"):
		var f7_icon := TextureRect.new()
		f7_icon.texture = load("res://assets/brand/f7_mark.svg")
		f7_icon.custom_minimum_size = Vector2(54, 54)
		f7_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f7_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		brand_row.add_child(f7_icon)
	brand_row.add_child(ThemeManager.make_bold_label("Wild Waters v1.0\nF7 Developer", 21))

	rv.add_child(ThemeManager.make_justified_rich_text(
		"96 real-world fish species grounded in marine and freshwater biology, paired exclusively with serene natural water and wildlife audio.",
		18
	))

	var sr_row := HBoxContainer.new()
	sr_row.add_theme_constant_override("separation", 10)
	rv.add_child(sr_row)
	var rate_b := Button.new()
	rate_b.text = "★ Rate App"
	rate_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rate_b.custom_minimum_size = Vector2(0, 56)
	ThemeManager.style_primary_button(rate_b, 18)
	rate_b.pressed.connect(func(): MonetizationManager.request_rate_app())
	sr_row.add_child(rate_b)

	var share_g := Button.new()
	share_g.text = "Share"
	share_g.icon = ThemeManager.get_icon("share")
	share_g.custom_minimum_size = Vector2(160, 56)
	share_g.pressed.connect(func():
		DisplayServer.clipboard_set("Play Wild Waters: 2D Boat Fishing by F7 Developer! " + MonetizationManager.GOOGLE_PLAY_URL)
		MonetizationManager.toast_requested.emit("Link copied!")
	)
	sr_row.add_child(share_g)


func _draw_aquarium_decor() -> void:
	if not is_instance_valid(_aquarium_decor):
		return
	var sz := _aquarium_decor.size
	var t := Time.get_ticks_msec() * 0.001
	# Warm sandy gravel bottom + smooth stones
	_aquarium_decor.draw_rect(Rect2(0, sz.y - 48, sz.x, 48), Color("#9C8A68"))
	_aquarium_decor.draw_rect(Rect2(0, sz.y - 52, sz.x, 10), Color("#BDA982"))
	for sx in [75.0, 210.0, 390.0, 520.0]:
		_aquarium_decor.draw_circle(Vector2(sx, sz.y - 42), 26.0, Color("#5A6E6B"))
		_aquarium_decor.draw_circle(Vector2(sx - 6, sz.y - 48), 12.0, Color("#7F9691"))
	# Swaying aquarium plants
	for px in [50.0, 145.0, 480.0, 575.0]:
		for b in range(-1, 2):
			var pts := PackedVector2Array()
			for k in range(6):
				var frac := float(k) / 5.0
				pts.append(Vector2(px + b * 10.0 + sin(t * 2.0 + px * 0.05 + frac * 2.0) * 14.0 * frac, sz.y - 42.0 - 110.0 * frac))
			_aquarium_decor.draw_polyline(pts, Color(0.20, 0.64, 0.44, 0.85), 5.0, true)
	# Rising aerator bubble stream on left corner
	for i in range(8):
		var by := sz.y - 45.0 - fmod(t * 95.0 + i * 68.0, sz.y - 55.0)
		var bx := 38.0 + sin(t * 3.0 + i) * 9.0
		_aquarium_decor.draw_arc(Vector2(bx, by), 4.0 + (i % 3) * 2.0, 0.0, TAU, 12, Color(0.88, 0.99, 1.0, 0.65), 1.6)
	# Tap-the-glass ripple cue
	if _aquarium_tap_timer > 0.0:
		var u := 1.0 - (_aquarium_tap_timer / 2.4)
		_aquarium_decor.draw_arc(_aquarium_tap_target, 16.0 + u * 64.0, 0.0, TAU, 24, Color(0.95, 1.0, 1.0, (1.0 - u) * 0.72), 2.5)


func _on_rewarded_completed(reward_tag: String) -> void:
	if reward_tag == "double_catch" and not _pending_catch.is_empty():
		var doubled := int(_pending_catch["value"]) * 2
		SaveManager.add_coins(doubled)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("2X REWARD: +%d Coins!" % doubled)
		close_modal()
	elif reward_tag == "trap_boost":
		var res := SaveManager.collect_all_traps(true, true)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("2X HAUL: +%d Coins!" % int(res["coins"]))
		if _active_modal_name == "traps":
			open_traps(false)


func _on_purchase_completed(_sku: String, _success: bool, msg: String) -> void:
	MonetizationManager.toast_requested.emit(msg)
	if visible and _active_modal_name in ["shop", "settings"]:
		reopen_current()
