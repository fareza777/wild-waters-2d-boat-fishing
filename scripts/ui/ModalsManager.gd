extends Control
class_name ModalsManager
## Audited Zero-Overlap Portrait Storybook Modals (720x1280):
## - Every ScrollContainer child uses MOUSE_FILTER_PASS/IGNORE so touch swipe works smoothly on Android!
## - Aquarium fish cards scroll smoothly horizontally via touch drag + optional ◀ / ▶ buttons.
## - All labels wrap/ellipsize cleanly, chips auto-flow, button icons capped to 34px -> ZERO overlapping text!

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
var _aquarium_scroll: ScrollContainer = null
var _aquarium_tap_target: Vector2 = Vector2.ZERO
var _aquarium_tap_timer: float = 0.0
var _aquarium_dragging: bool = false
var _aquarium_drag_last_x: float = 0.0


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
		"harbor": open_harbor_dock(true)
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
	_aquarium_decor = null
	_aquarium_scroll = null
	_aquarium_dragging = false
	visible = false
	AudioManager.play_sfx("ui_tap")
	modal_closed.emit()


func _make_touch_card() -> PanelContainer:
	## PanelContainer with MOUSE_FILTER_PASS so ScrollContainers ALWAYS receive Android touch swipes!
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return c


func _make_touch_vbox(sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_theme_constant_override("separation", sep)
	return v


func _make_touch_hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_theme_constant_override("separation", sep)
	return h


func _make_vscroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	return sc


func _begin_modal(modal_name: String, title_text: String, icon_key: String = "", width_px: float = 668.0, height_px: float = 940.0, show_close: bool = true) -> VBoxContainer:
	if is_instance_valid(_active_panel):
		_active_panel.queue_free()
	_aquarium_nodes.clear()
	_aquarium_tank = null
	_aquarium_decor = null
	_aquarium_scroll = null
	_aquarium_dragging = false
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
		ic.custom_minimum_size = Vector2(42, 42)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header.add_child(ic)

	var title := ThemeManager.make_bold_label(title_text, 24, ThemeManager.palette()["accent"])
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(title)

	if show_close:
		var close_btn := Button.new()
		close_btn.icon = ThemeManager.get_icon("close")
		ThemeManager.style_circle_medallion(close_btn, ThemeManager.palette()["danger"], ThemeManager.palette()["danger_dark"], 48)
		close_btn.pressed.connect(close_modal)
		header.add_child(close_btn)

	root.add_child(HSeparator.new())
	return root


func _make_chip(label_text: String, bg: Color, text_col: Color = Color.WHITE) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", ThemeManager.make_card_style(bg, bg.darkened(0.18), bg.darkened(0.25), 14, 7))
	var l := ThemeManager.make_bold_label(label_text, 16, text_col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(l)
	return pc


func _make_fish_preview(catch_or_sp: Dictionary, preview_size: Vector2, morph_mode: int = 0, revealed: bool = true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = GameDatabase.get_fish_texture(int(catch_or_sp.get("archetype", 0)))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = preview_size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


# ==================== 1. VISUAL 3-STEP ONBOARDING ====================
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
			"body": "Drag anywhere on water to aim & cast, tap to jig, then tap fast when the red (!) flashes to set the hook!"
		},
		{
			"icon": "trophy",
			"title": "Reel All the Way Up!",
			"body": "Hold anywhere to reel when the fish is TIRED, and release whenever it SURGES until it leaps right into your boat!"
		}
	]
	var cur: Dictionary = steps[_onboarding_step]
	var root := _begin_modal("onboarding", "How to Play (%d / 3)" % (_onboarding_step + 1), String(cur["icon"]), 640, 520, false)

	var ic_center := CenterContainer.new()
	root.add_child(ic_center)
	var big_ic := TextureRect.new()
	big_ic.texture = ThemeManager.get_icon(String(cur["icon"]))
	big_ic.custom_minimum_size = Vector2(116, 116)
	big_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_center.add_child(big_ic)

	var h_lbl := ThemeManager.make_bold_label(String(cur["title"]), 26)
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(h_lbl)

	var rtl := ThemeManager.make_justified_rich_text(String(cur["body"]), 20)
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
	next_btn.add_theme_font_size_override("font_size", 22)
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

	var root := _begin_modal("catch", title_str, "trophy", 652, 850, false)

	var art_card := PanelContainer.new()
	art_card.custom_minimum_size = Vector2(0, 240)
	var is_special := String(catch_item.get("size_tier", "")) in ["Trophy", "Giant"] or String(catch_item.get("morph_id", "standard")) != "standard"
	var border_c := Color("#FFD452") if is_special else Color("#2AA1A8")
	art_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#155C68"), border_c, Color("#0C353D"), 20, 10))
	root.add_child(art_card)
	art_card.add_child(_make_fish_preview(catch_item, Vector2(380, 210), int(catch_item.get("morph_shader_mode", 0)), true))

	if is_instance_valid(_active_panel):
		_active_panel.scale = Vector2(0.90, 0.90)
		_active_panel.pivot_offset = Vector2(326, 425)
		var tw := create_tween()
		tw.tween_property(_active_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var name_lbl := ThemeManager.make_bold_label(String(catch_item["name"]), 30)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(name_lbl)

	var pct_boat := clampf((float(catch_item["length_cm"]) / 280.0) * 100.0, 4.0, 100.0)
	var ruler_lbl := ThemeManager.make_bold_label("Length: %.1f cm (%.0f%% of Rowboat)" % [float(catch_item["length_cm"]), pct_boat], 16, ThemeManager.palette()["text_secondary"])
	ruler_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(ruler_lbl)

	# Auto-wrapping Flow Container so chips NEVER overlap or overflow horizontally!
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	root.add_child(chips)
	chips.add_child(_make_chip("%.2f kg" % float(catch_item["weight_kg"]), ThemeManager.palette()["accent"]))
	chips.add_child(_make_chip("%.1f cm" % float(catch_item["length_cm"]), Color("#2B6EA8")))
	chips.add_child(_make_chip(String(catch_item["size_tier"]), ThemeManager.palette()["accent_warm"]))
	if String(catch_item.get("morph_id", "standard")) != "standard":
		chips.add_child(_make_chip(String(catch_item["morph_label"]), Color("#A83B66")))

	var sp := GameDatabase.get_species(String(catch_item["species_id"]))
	if not sp.is_empty():
		var short_fact := String(sp["description"]).split(".")[0] + "."
		var fact := ThemeManager.make_justified_rich_text(short_fact, 18)
		fact.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(fact)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	root.add_child(row1)

	var sell_btn := Button.new()
	sell_btn.text = "SELL +%d" % int(catch_item["value"])
	sell_btn.icon = ThemeManager.get_icon("coin")
	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_btn.custom_minimum_size = Vector2(0, 64)
	sell_btn.add_theme_font_size_override("font_size", 21)
	ThemeManager.style_primary_button(sell_btn)
	sell_btn.pressed.connect(func():
		SaveManager.add_coins(int(_pending_catch["value"]))
		AudioManager.play_sfx("coin")
		close_modal()
		MonetizationManager.maybe_show_interstitial(false)
	)
	row1.add_child(sell_btn)

	var dbl_btn := Button.new()
	dbl_btn.text = "2X +%d" % (int(catch_item["value"]) * 2)
	dbl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dbl_btn.custom_minimum_size = Vector2(0, 64)
	dbl_btn.add_theme_font_size_override("font_size", 21)
	ThemeManager.style_warm_button(dbl_btn)
	dbl_btn.pressed.connect(func(): MonetizationManager.show_rewarded_ad("double_catch"))
	row1.add_child(dbl_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	root.add_child(row2)

	var cooler_cnt: int = (SaveManager.data.get("cooler", []) as Array).size()
	var cooler_cap: int = SaveManager.get_cooler_capacity()
	var cool_btn := Button.new()
	cool_btn.text = "Cooler (%d/%d)" % [cooler_cnt, cooler_cap]
	cool_btn.disabled = cooler_cnt >= cooler_cap
	cool_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cool_btn.custom_minimum_size = Vector2(0, 54)
	cool_btn.add_theme_font_size_override("font_size", 16)
	cool_btn.pressed.connect(func():
		if SaveManager.add_to_cooler(_pending_catch):
			AudioManager.play_sfx("plop")
			MonetizationManager.toast_requested.emit("Stored in Boat Cooler! Sell at Harbor Pier for +20%!")
			close_modal()
	)
	row2.add_child(cool_btn)

	var aq_btn := Button.new()
	var aq_full: bool = (SaveManager.data["aquarium"] as Array).size() >= SaveManager.MAX_AQUARIUM_FISH
	aq_btn.text = "Tank Full" if aq_full else "Tank"
	aq_btn.icon = ThemeManager.get_icon("tank")
	aq_btn.disabled = aq_full
	aq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aq_btn.custom_minimum_size = Vector2(0, 54)
	aq_btn.add_theme_font_size_override("font_size", 16)
	aq_btn.pressed.connect(func():
		if SaveManager.add_to_aquarium(_pending_catch):
			AudioManager.play_sfx("plop")
			MonetizationManager.toast_requested.emit("Added to Aquarium!")
			close_modal()
	)
	row2.add_child(aq_btn)

	var share_btn := Button.new()
	share_btn.text = "Share"
	share_btn.icon = ThemeManager.get_icon("share")
	share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_btn.custom_minimum_size = Vector2(0, 54)
	share_btn.add_theme_font_size_override("font_size", 16)
	share_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		MonetizationManager.generate_and_share_catch_card(_pending_catch)
	)
	row2.add_child(share_btn)


# ==================== 3. VISUAL PHOTO-CARD FISHPEDIA ====================
func open_fishpedia() -> void:
	var fp: Dictionary = SaveManager.data["fishpedia"]
	var root := _begin_modal("fishpedia", "Fishpedia (%d / 96)" % fp.size(), "book", 668, 1020)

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
		btn.custom_minimum_size = Vector2(0, 46)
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

	var spot := PanelContainer.new()
	spot.add_theme_stylebox_override("panel", ThemeManager.make_card_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], ThemeManager.palette()["border_dark"], 18, 14))
	root.add_child(spot)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	spot.add_child(sv)

	var top_s := HBoxContainer.new()
	top_s.add_theme_constant_override("separation", 12)
	sv.add_child(top_s)

	var img_box := PanelContainer.new()
	img_box.custom_minimum_size = Vector2(190, 114)
	img_box.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#144D5A"), Color("#298F96"), Color("#0B2E36"), 14, 6))
	top_s.add_child(img_box)
	img_box.add_child(_make_fish_preview(sel, Vector2(174, 98), 0, is_caught))

	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_theme_constant_override("separation", 6)
	top_s.add_child(mv)
	var sp_lbl := ThemeManager.make_bold_label(String(sel["name"]) if is_caught else "Undiscovered Fish", 20)
	sp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(sp_lbl)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	mv.add_child(chips)
	chips.add_child(_make_chip(String(sel["depth_zone"]), ThemeManager.palette()["accent"]))
	chips.add_child(_make_chip(String(sel["rarity"]), GameDatabase.RARITY_COLORS.get(String(sel["rarity"]), Color("#3B6E5C"))))

	var rec_txt := "Best: %.2f kg • Morphs %d/5" % [float(rec.get("best_kg", 0.0)), (rec.get("morphs", []) as Array).size()] if is_caught else "Best Lure: " + String(GameDatabase.get_lure(String(sel["best_lure"])).get("name", "Any"))
	var rec_lbl := ThemeManager.make_bold_label(rec_txt, 15, ThemeManager.palette()["text_secondary"])
	rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(rec_lbl)

	var bio := String(sel["description"]) if is_caught else "Cast into %s waters during %s to discover this species." % [String(sel["depth_zone"]), ", ".join(PackedStringArray(sel["active_times"]))]
	sv.add_child(ThemeManager.make_justified_rich_text(bio, 16))

	var scroll := _make_vscroll()
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for sp in biome_species:
		var sid: String = sp["id"]
		var discovered := fp.has(sid)
		var is_sel := (sid == _selected_fishpedia_species)

		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0, 114)
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		if is_sel:
			ThemeManager.style_primary_button(tile, 16)
		tile.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			_selected_fishpedia_species = sid
			open_fishpedia()
		)
		grid.add_child(tile)

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.add_theme_constant_override("margin_left", 8)
		pad.add_theme_constant_override("margin_right", 8)
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 10)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(pad)

		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(tv)

		tv.add_child(_make_fish_preview(sp, Vector2(124, 58), 0, discovered))

		var flbl := ThemeManager.make_bold_label(
			String(sp["name"]) if discovered else "???",
			14,
			Color.WHITE if is_sel else ThemeManager.palette()["text_primary"]
		)
		flbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flbl.clip_text = true
		flbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		flbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(flbl)


# ==================== 4. INTERACTIVE PERSONAL AQUARIUM (BUTTERY SWIPE SCROLL!) ====================
func open_aquarium() -> void:
	var aq: Array = SaveManager.data["aquarium"]
	var root := _begin_modal("aquarium", "My Aquarium (%d / %d)" % [aq.size(), SaveManager.MAX_AQUARIUM_FISH], "tank", 668, 960)

	var tank_frame := PanelContainer.new()
	tank_frame.custom_minimum_size = Vector2(0, 520)
	tank_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tank_frame.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#1A6B78"), ThemeManager.palette()["accent"], ThemeManager.palette()["accent_dark"], 20, 0))
	root.add_child(tank_frame)

	_aquarium_tank = Control.new()
	_aquarium_tank.clip_contents = true
	_aquarium_tank.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tank_frame.add_child(_aquarium_tank)

	var bg_caustics := ColorRect.new()
	bg_caustics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_caustics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/underwater_caustics.gdshader")
	mat.set_shader_parameter("water_top", Color("#26A3AE"))
	mat.set_shader_parameter("water_deep", Color("#0D3E52"))
	mat.set_shader_parameter("ray_intensity", 0.58)
	bg_caustics.material = mat
	_aquarium_tank.add_child(bg_caustics)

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
		var empty_lbl := ThemeManager.make_bold_label("Catch fish and tap 'Keep in Tank'\nto build your live aquarium!", 21, Color.WHITE)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_aquarium_tank.add_child(empty_lbl)
	else:
		for i in range(aq.size()):
			var fdata: Dictionary = aq[i]
			var tr := _make_fish_preview(fdata, Vector2(146, 82), int(fdata.get("morph_shader_mode", 0)), true)
			var dir := 1.0 if (i % 2 == 0) else -1.0
			tr.flip_h = (dir < 0.0)
			var start_p := Vector2(randf_range(28.0, 420.0), randf_range(35.0, 380.0))
			tr.position = start_p
			_aquarium_tank.add_child(tr)
			_aquarium_nodes.append({
				"node": tr, "pos": start_p, "dir": dir, "spd": randf_range(34.0, 66.0), "phase": randf() * TAU
			})

	# Explicit Swipe Controls Header + Silky Horizontal Touch Scroll for Fish Cards!
	var nav_bar := HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 8)
	root.add_child(nav_bar)

	var left_sc := Button.new()
	left_sc.text = "◀"
	left_sc.custom_minimum_size = Vector2(48, 38)
	left_sc.visible = aq.size() > 2
	left_sc.pressed.connect(func():
		if is_instance_valid(_aquarium_scroll):
			_aquarium_scroll.scroll_horizontal = maxi(0, _aquarium_scroll.scroll_horizontal - 246)
	)
	nav_bar.add_child(left_sc)

	var hint_l := ThemeManager.make_bold_label(
		"Swipe fish cards left / right (%d kept)" % aq.size() if aq.size() > 2 else "Tap aquarium glass to attract your fish!",
		15, ThemeManager.palette()["text_secondary"]
	)
	hint_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_bar.add_child(hint_l)

	var right_sc := Button.new()
	right_sc.text = "▶"
	right_sc.custom_minimum_size = Vector2(48, 38)
	right_sc.visible = aq.size() > 2
	right_sc.pressed.connect(func():
		if is_instance_valid(_aquarium_scroll):
			_aquarium_scroll.scroll_horizontal += 246
	)
	nav_bar.add_child(right_sc)

	_aquarium_scroll = ScrollContainer.new()
	_aquarium_scroll.custom_minimum_size = Vector2(0, 162)
	_aquarium_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_aquarium_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_aquarium_scroll.gui_input.connect(_on_aquarium_roster_swipe)
	root.add_child(_aquarium_scroll)

	var hbox := _make_touch_hbox(10)
	_aquarium_scroll.add_child(hbox)

	for i in range(aq.size()):
		var fdata: Dictionary = aq[i]
		var card := _make_touch_card()
		card.custom_minimum_size = Vector2(232, 134)
		card.gui_input.connect(_on_aquarium_roster_swipe)
		hbox.add_child(card)
		var v := _make_touch_vbox(5)
		card.add_child(v)

		var nl := ThemeManager.make_bold_label(String(fdata["name"]), 17)
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nl)

		var ml := ThemeManager.make_bold_label("%.2f kg • %s" % [float(fdata["weight_kg"]), String(fdata["morph_label"])], 14, ThemeManager.palette()["text_secondary"])
		ml.clip_text = true
		ml.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ml)

		var idx := i
		var sell_b := Button.new()
		sell_b.text = "Sell +%d" % int(fdata["value"])
		sell_b.custom_minimum_size = Vector2(0, 44)
		sell_b.add_theme_font_size_override("font_size", 17)
		sell_b.mouse_filter = Control.MOUSE_FILTER_PASS
		ThemeManager.style_primary_button(sell_b, 14)
		sell_b.pressed.connect(func():
			SaveManager.remove_from_aquarium(idx)
			AudioManager.play_sfx("coin")
			open_aquarium()
		)
		v.add_child(sell_b)


func _on_aquarium_roster_swipe(ev: InputEvent) -> void:
	## Explicit direct horizontal drag handler so Android touch swipes ALWAYS glide smoothly!
	if not is_instance_valid(_aquarium_scroll):
		return
	if ev is InputEventScreenTouch:
		_aquarium_dragging = ev.pressed
		_aquarium_drag_last_x = (ev as InputEventScreenTouch).position.x
	elif ev is InputEventScreenDrag and _aquarium_dragging:
		var ev_d := ev as InputEventScreenDrag
		var dx: float = _aquarium_drag_last_x - ev_d.position.x
		_aquarium_drag_last_x = ev_d.position.x
		_aquarium_scroll.scroll_horizontal = maxi(0, _aquarium_scroll.scroll_horizontal + int(dx * 1.4))
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var ev_m := ev as InputEventMouseButton
		_aquarium_dragging = ev_m.pressed
		_aquarium_drag_last_x = ev_m.position.x
	elif ev is InputEventMouseMotion and _aquarium_dragging:
		var ev_mm := ev as InputEventMouseMotion
		var dx: float = _aquarium_drag_last_x - ev_mm.position.x
		_aquarium_drag_last_x = ev_mm.position.x
		_aquarium_scroll.scroll_horizontal = maxi(0, _aquarium_scroll.scroll_horizontal + int(dx * 1.4))


# ==================== 5. SHOP & BOATS (ZERO OVERLAP) ====================
func open_shop(tab_idx: int = 0) -> void:
	_selected_shop_tab = clampi(tab_idx, 0, 3)
	var root := _begin_modal("shop", "Shop • %d Coins" % SaveManager.get_coins(), "shop", 668, 960)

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
		b.add_theme_font_size_override("font_size", 18)
		if i == _selected_shop_tab:
			ThemeManager.style_primary_button(b, 16)
		var tid := i
		b.pressed.connect(func(): AudioManager.play_sfx("ui_tap"); open_shop(tid))
		tabs.add_child(b)

	var scroll := _make_vscroll()
	root.add_child(scroll)
	var body := _make_touch_vbox(12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	match _selected_shop_tab:
		0:
			_add_gear_upgrade_card(body, "rods", "Rod", "Cast & Depth")
			_add_gear_upgrade_card(body, "reels", "Reel", "Speed & Drag")
		1:
			_add_gear_upgrade_card(body, "lines", "Line", "Safe Zone")
			_add_gear_upgrade_card(body, "sonars", "Sonar", "Depth Reveal")
		2:
			for lure in GameDatabase.gear.get("lures", []):
				var lid: String = lure["id"]
				var owned := SaveManager.is_lure_owned(lid)
				var equipped := String(SaveManager.data.get("equipped_lure", "")) == lid
				var card := _make_touch_card()
				body.add_child(card)
				var row := _make_touch_hbox(10)
				card.add_child(row)
				var info := _make_touch_vbox(4)
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info)
				var nl := ThemeManager.make_bold_label(String(lure["name"]), 19)
				nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				info.add_child(nl)
				var sl := ThemeManager.make_bold_label("%s • Bite +%.0f%%" % [String(lure["preferred_depth"]), (float(lure["bite_bonus"]) - 1.0) * 100.0], 15, ThemeManager.palette()["text_secondary"])
				sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				info.add_child(sl)
				var btn := Button.new()
				btn.custom_minimum_size = Vector2(148, 52)
				btn.add_theme_font_size_override("font_size", 17)
				btn.mouse_filter = Control.MOUSE_FILTER_PASS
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
				var card := _make_touch_card()
				body.add_child(card)
				var row := _make_touch_hbox(12)
				card.add_child(row)
				var btex := TextureRect.new()
				btex.texture = GameDatabase.get_boat_texture(tier)
				btex.custom_minimum_size = Vector2(156, 90)
				btex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				btex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				btex.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(btex)
				var info := _make_touch_vbox(6)
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info)
				var bn := ThemeManager.make_bold_label(String(b_item["name"]), 19)
				bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				bn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				info.add_child(bn)
				var bs := ThemeManager.make_bold_label("Speed %d • %d Traps" % [int(b_item["speed"]), int(b_item["trap_slots"])], 15, ThemeManager.palette()["text_secondary"])
				bs.mouse_filter = Control.MOUSE_FILTER_IGNORE
				info.add_child(bs)
				var btn := Button.new()
				btn.custom_minimum_size = Vector2(0, 48)
				btn.add_theme_font_size_override("font_size", 18)
				btn.mouse_filter = Control.MOUSE_FILTER_PASS
				if tier <= cur_boat:
					btn.text = "ACTIVE BOAT" if tier == cur_boat else "OWNED"
					btn.disabled = true
				elif tier == cur_boat + 1:
					btn.text = "BUY %d" % int(b_item["cost"])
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


func _add_gear_upgrade_card(parent: Control, category: String, label_title: String, stat_name: String) -> void:
	var list: Array = GameDatabase.gear.get(category, [])
	var lvl := SaveManager.get_gear_level(category)
	var cur: Dictionary = list[lvl]
	var has_next := lvl + 1 < list.size()

	var card := _make_touch_card()
	parent.add_child(card)
	var v := _make_touch_vbox(10)
	card.add_child(v)

	var top := _make_touch_hbox(8)
	v.add_child(top)
	var t := ThemeManager.make_bold_label("%s: %s" % [label_title, String(cur["name"])], 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(t)
	top.add_child(_make_chip("Lv %d/%d" % [lvl + 1, list.size()], ThemeManager.palette()["accent"]))

	var pb := ProgressBar.new()
	pb.max_value = float(list.size())
	pb.value = float(lvl + 1)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 14)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pb)

	var st_lbl := ThemeManager.make_bold_label(
		"%s • Next: %s" % [stat_name, String(list[lvl + 1]["name"])] if has_next else "%s MAXED!" % stat_name,
		16, ThemeManager.palette()["text_secondary"]
	)
	st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(st_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 56)
	btn.add_theme_font_size_override("font_size", 20)
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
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
	var root := _begin_modal("biomes", "World Waters", "map", 668, 960)
	var scroll := _make_vscroll()
	root.add_child(scroll)
	var list_v := _make_touch_vbox(12)
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

		var card := _make_touch_card()
		list_v.add_child(card)
		var v := _make_touch_vbox(8)
		card.add_child(v)

		var preview := TextureRect.new()
		preview.texture = GameDatabase.biome_textures.get(bid, null)
		preview.custom_minimum_size = Vector2(0, 96)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(preview)

		var row := _make_touch_hbox(8)
		v.add_child(row)
		var nl := ThemeManager.make_bold_label(String(b["name"]), 19)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(nl)
		row.add_child(_make_chip("%d / %d" % [found, sp_list.size()], ThemeManager.palette()["accent"]))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 52)
		btn.add_theme_font_size_override("font_size", 19)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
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
	var root := _begin_modal("traps", title, "trap", 652, 680)

	root.add_child(ThemeManager.make_justified_rich_text(
		"Deploy Fish Traps to earn passive catches while offline (up to 8 hours). Upgrade boats to carry up to 4 traps!",
		19
	))

	var info_card := PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(info_card)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 8)
	info_card.add_child(iv)

	var now := int(Time.get_unix_time_from_system())
	if traps.is_empty():
		iv.add_child(ThemeManager.make_bold_label("No traps deployed yet.", 19, ThemeManager.palette()["text_secondary"]))
	else:
		for i in range(traps.size()):
			var tr_d: Dictionary = traps[i]
			var mins := int((now - int(tr_d.get("deployed_at", now))) / 60)
			var bname := String(GameDatabase.get_biome(String(tr_d.get("biome_id", "emerald_river"))).get("name", "Water"))
			var tl := ThemeManager.make_bold_label("Trap #%d • %s (%dm)" % [i + 1, bname, mins], 18)
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			iv.add_child(tl)

	iv.add_child(ThemeManager.make_bold_label("Ready to Claim: %d catches" % pending.size(), 21, ThemeManager.palette()["accent"]))

	var deploy_btn := Button.new()
	deploy_btn.text = "DEPLOY TRAP (%d/%d)" % [traps.size(), max_slots]
	deploy_btn.custom_minimum_size = Vector2(0, 56)
	deploy_btn.disabled = traps.size() >= max_slots
	deploy_btn.pressed.connect(func():
		if SaveManager.deploy_trap(String(SaveManager.data["current_biome"])):
			AudioManager.play_sfx("plop")
			open_traps(false)
	)
	root.add_child(deploy_btn)

	var claim_btn := Button.new()
	claim_btn.text = "CLAIM ALL (%d)" % pending.size()
	claim_btn.custom_minimum_size = Vector2(0, 58)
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
	boost_btn.custom_minimum_size = Vector2(0, 58)
	boost_btn.disabled = traps.is_empty()
	ThemeManager.style_warm_button(boost_btn, 18)
	boost_btn.pressed.connect(func(): MonetizationManager.show_rewarded_ad("trap_boost"))
	root.add_child(boost_btn)


# ==================== 8. 7-DAY DAILY REWARDS + 3 DAILY EXPEDITIONS ====================
func open_daily_rewards() -> void:
	var root := _begin_modal("daily", "Daily Rewards & Missions", "daily", 668, 960)
	var streak := int(SaveManager.data["daily"].get("streak_day", 0))
	var can_claim := SaveManager.can_claim_daily_reward()

	var scroll := _make_vscroll()
	root.add_child(scroll)
	var main_v := _make_touch_vbox(12)
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(main_v)

	var mh := ThemeManager.make_bold_label("Today's Missions", 21, ThemeManager.palette()["accent"])
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_v.add_child(mh)

	var missions := SaveManager.get_daily_missions()
	for i in range(missions.size()):
		var m: Dictionary = missions[i]
		var mc := _make_touch_card()
		main_v.add_child(mc)
		var mr := _make_touch_hbox(10)
		mc.add_child(mr)
		var mv := _make_touch_vbox(4)
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mr.add_child(mv)

		var mt := ThemeManager.make_bold_label("%s (%d/%d)" % [String(m["title"]), int(m["progress"]), int(m["target"])], 18)
		mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_child(mt)

		var md := ThemeManager.make_bold_label(String(m["desc"]), 14, ThemeManager.palette()["text_secondary"])
		md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		md.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_child(md)

		var pb := ProgressBar.new()
		pb.max_value = float(m["target"])
		pb.value = float(m["progress"])
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 10)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_child(pb)

		var idx := i
		var mb := Button.new()
		mb.custom_minimum_size = Vector2(124, 50)
		mb.add_theme_font_size_override("font_size", 17)
		mb.mouse_filter = Control.MOUSE_FILTER_PASS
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

	var lh := ThemeManager.make_bold_label("7-Day Login Streak", 21, ThemeManager.palette()["accent"])
	lh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_v.add_child(lh)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	main_v.add_child(grid)

	for i in range(GameDatabase.daily_rewards.size()):
		var r: Dictionary = GameDatabase.daily_rewards[i]
		var card := _make_touch_card()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 104)
		var is_today := (i == streak and can_claim)
		var claimed := i < streak
		if is_today:
			card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#FFF2D6"), ThemeManager.palette()["accent_warm"], ThemeManager.palette()["accent_warm_dark"], 14, 8))
		grid.add_child(card)
		var v := _make_touch_vbox(2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var dl := ThemeManager.make_bold_label(String(r["label"]), 15)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(dl)
		var amt := ThemeManager.make_bold_label("+%d" % int(r["amount"]), 20, ThemeManager.palette()["accent"])
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(amt)
		var st := ThemeManager.make_bold_label("DONE" if claimed else ("TODAY" if is_today else "SOON"), 12, ThemeManager.palette()["text_secondary"])
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(st)

	var claim_btn := Button.new()
	claim_btn.custom_minimum_size = Vector2(0, 60)
	claim_btn.add_theme_font_size_override("font_size", 20)
	claim_btn.text = "CLAIM TODAY'S LOGIN GIFT!" if can_claim else "CLAIMED — COME BACK TOMORROW"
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

	var scroll := _make_vscroll()
	root.add_child(scroll)
	var list_v := _make_touch_vbox(10)
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_v)

	for ach in GameDatabase.achievements:
		var aid: String = ach["id"]
		var done := aid in claimed
		var cur_v := mini(SaveManager.get_metric_value(String(ach["metric"])), int(ach["target"]))
		var tgt := int(ach["target"])

		var card := _make_touch_card()
		list_v.add_child(card)
		var v := _make_touch_vbox(6)
		card.add_child(v)

		var top := _make_touch_hbox(8)
		v.add_child(top)
		var t := ThemeManager.make_bold_label(("✓ " if done else "") + String(ach["title"]), 19, ThemeManager.palette()["accent"] if done else ThemeManager.palette()["text_primary"])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(t)
		top.add_child(_make_chip("+%d" % int(ach["reward"]), ThemeManager.palette()["accent_warm"]))

		var d := ThemeManager.make_bold_label("%d / %d — %s" % [cur_v, tgt, String(ach["desc"])], 15, ThemeManager.palette()["text_secondary"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(d)

		var pb := ProgressBar.new()
		pb.max_value = float(tgt)
		pb.value = float(cur_v)
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 12)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pb)


# ==================== 10. SETTINGS & ABOUT ====================
func open_settings_and_about() -> void:
	var root := _begin_modal("settings", "Settings & About", "gear", 668, 960)
	var scroll := _make_vscroll()
	root.add_child(scroll)
	var v := _make_touch_vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	v.add_child(ThemeManager.make_bold_label("Nature Ambience (No Music)", 19))
	var amb_s := HSlider.new()
	amb_s.min_value = 0.0
	amb_s.max_value = 1.0
	amb_s.step = 0.05
	amb_s.value = float(SaveManager.get_setting("ambience_volume", 0.78))
	amb_s.value_changed.connect(func(val: float): SaveManager.set_setting("ambience_volume", val); AudioManager.apply_volumes())
	v.add_child(amb_s)

	v.add_child(ThemeManager.make_bold_label("Sound Effects (SFX)", 19))
	var sfx_s := HSlider.new()
	sfx_s.min_value = 0.0
	sfx_s.max_value = 1.0
	sfx_s.step = 0.05
	sfx_s.value = float(SaveManager.get_setting("sfx_volume", 0.85))
	sfx_s.value_changed.connect(func(val: float): SaveManager.set_setting("sfx_volume", val); AudioManager.apply_volumes())
	v.add_child(sfx_s)

	v.add_child(ThemeManager.make_bold_label("Theme Palette", 19))
	var th_row := _make_touch_hbox(8)
	v.add_child(th_row)
	for tid in ["light", "dark", "nature"]:
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 48)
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

	var gq_row := _make_touch_hbox(8)
	v.add_child(gq_row)
	gq_row.add_child(ThemeManager.make_bold_label("Graphics:", 18))
	var cur_q := String(SaveManager.get_setting("graphics_quality", "high"))
	for q in ["low", "medium", "high"]:
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 46)
		qb.text = q.capitalize()
		if cur_q == q:
			ThemeManager.style_primary_button(qb, 14)
		var q_copy: String = q
		qb.pressed.connect(func(): SaveManager.set_setting("graphics_quality", q_copy); open_settings_and_about())
		gq_row.add_child(qb)

	var util_row := _make_touch_hbox(10)
	v.add_child(util_row)
	var tut_b := Button.new()
	tut_b.text = "Tutorial"
	tut_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_b.custom_minimum_size = Vector2(0, 48)
	tut_b.pressed.connect(func(): open_onboarding(0))
	util_row.add_child(tut_b)
	var mov_b := Button.new()
	mov_b.text = "Intro Movie"
	mov_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mov_b.custom_minimum_size = Vector2(0, 48)
	mov_b.pressed.connect(func():
		close_modal()
		get_tree().change_scene_to_file("res://scenes/splash/DualSplash.tscn")
	)
	util_row.add_child(mov_b)

	# Remove Ads Forever (USD 4.99) — Cleanly inside Settings!
	var iap_card := _make_touch_card()
	iap_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#FFF5E0"), ThemeManager.palette()["accent_warm"], ThemeManager.palette()["accent_warm_dark"], 18, 14))
	v.add_child(iap_card)
	var iv := _make_touch_vbox(8)
	iap_card.add_child(iv)
	iv.add_child(ThemeManager.make_bold_label("Remove Ads Forever — %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL, 20, Color("#8F4E0C")))
	var iap_row := _make_touch_hbox(10)
	iv.add_child(iap_row)
	var buy_ads_btn := Button.new()
	buy_ads_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_ads_btn.custom_minimum_size = Vector2(0, 52)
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
	rest_b.custom_minimum_size = Vector2(130, 52)
	rest_b.pressed.connect(func(): MonetizationManager.restore_purchases())
	iap_row.add_child(rest_b)

	# About F7 Developer (official dark brand badge behind F7 mark so white+gold SVG pops crisply!)
	var about_card := _make_touch_card()
	about_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], ThemeManager.palette()["border_dark"], 18, 14))
	v.add_child(about_card)
	var rv := _make_touch_vbox(10)
	about_card.add_child(rv)

	var brand_row := _make_touch_hbox(12)
	rv.add_child(brand_row)
	if ResourceLoader.exists("res://assets/brand/f7_mark.svg"):
		var f7_badge := PanelContainer.new()
		f7_badge.custom_minimum_size = Vector2(60, 60)
		f7_badge.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#07060C"), Color("#D4A745"), Color("#07060C"), 14, 6))
		brand_row.add_child(f7_badge)
		var f7_icon := TextureRect.new()
		f7_icon.texture = load("res://assets/brand/f7_mark.svg")
		f7_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f7_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f7_badge.add_child(f7_icon)
	brand_row.add_child(ThemeManager.make_bold_label("Wild Waters v1.0\nF7 Developer", 20))

	rv.add_child(ThemeManager.make_justified_rich_text(
		"96 real-world fish species grounded in marine and freshwater biology, paired exclusively with serene natural water and wildlife audio.",
		17
	))

	var sr_row := _make_touch_hbox(10)
	rv.add_child(sr_row)
	var rate_b := Button.new()
	rate_b.text = "★ Rate App"
	rate_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rate_b.custom_minimum_size = Vector2(0, 52)
	ThemeManager.style_primary_button(rate_b, 18)
	rate_b.pressed.connect(func(): MonetizationManager.request_rate_app())
	sr_row.add_child(rate_b)

	var share_g := Button.new()
	share_g.text = "Share"
	share_g.icon = ThemeManager.get_icon("share")
	share_g.custom_minimum_size = Vector2(150, 52)
	share_g.pressed.connect(func():
		DisplayServer.clipboard_set("Play Wild Waters: 2D Boat Fishing by F7 Developer! " + MonetizationManager.GOOGLE_PLAY_URL)
		MonetizationManager.toast_requested.emit("Link copied!")
	)
	sr_row.add_child(share_g)


# ==================== 11. HARBOR PIER, BOAT COOLER, SPECIMEN BOUNTY & BOAT PAINT ====================
func open_harbor_dock(at_pier: bool = true) -> void:
	var root := _begin_modal("harbor", "Harbor Pier & Market" if at_pier else "Boat Cooler & Outfitting", "map", 668, 960)
	var scroll := _make_vscroll()
	root.add_child(scroll)
	var v := _make_touch_vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	# 1. Boat Cooler Bulk Fish Sale Card
	var summary := SaveManager.get_cooler_total_value(at_pier)
	var cap := SaveManager.get_cooler_capacity()
	var cool_card := _make_touch_card()
	v.add_child(cool_card)
	var cv := _make_touch_vbox(8)
	cool_card.add_child(cv)
	cv.add_child(ThemeManager.make_bold_label("Boat Cooler (%d / %d Fish)" % [int(summary["count"]), cap], 21, ThemeManager.palette()["accent"]))
	var c_sub := "Harbor Bulk Bonus: +%d%% (+%d extra Coins)!" % [int(summary["bonus_pct"]), int(summary["bonus"])] if at_pier else "Sail to the Wooden Harbor Pier on the left for +20% Bulk Bonus!"
	var c_sl := ThemeManager.make_bold_label(c_sub, 15, ThemeManager.palette()["text_secondary"])
	c_sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(c_sl)

	var sell_all := Button.new()
	sell_all.custom_minimum_size = Vector2(0, 58)
	sell_all.add_theme_font_size_override("font_size", 20)
	sell_all.disabled = int(summary["count"]) == 0
	sell_all.text = "SELL ALL COOLER • +%d" % int(summary["total"]) if int(summary["count"]) > 0 else "Cooler Empty — Store Catches!"
	if int(summary["count"]) > 0:
		sell_all.icon = ThemeManager.get_icon("coin")
		ThemeManager.style_primary_button(sell_all, 18)
	sell_all.pressed.connect(func():
		var res := SaveManager.sell_all_cooler(at_pier)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("Sold %d fish for +%d Coins!" % [int(res["count"]), int(res["total"])])
		open_harbor_dock(at_pier)
	)
	cv.add_child(sell_all)

	# 2. Harbor Naturalist Specimen Bounty Card
	var bounty := SaveManager.get_specimen_bounty()
	var b_card := _make_touch_card()
	b_card.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color("#FFF5E0"), ThemeManager.palette()["accent_warm"], ThemeManager.palette()["accent_warm_dark"], 18, 14))
	v.add_child(b_card)
	var bv := _make_touch_vbox(8)
	b_card.add_child(bv)
	var b_top := _make_touch_hbox(8)
	bv.add_child(b_top)
	var bt := ThemeManager.make_bold_label("Field Bounty: " + String(bounty["title"]), 19, Color("#7A420A"))
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_top.add_child(bt)
	b_top.add_child(_make_chip("+%d" % int(bounty["reward"]), ThemeManager.palette()["accent_warm"]))
	var bd := ThemeManager.make_bold_label(String(bounty["desc"]), 16, ThemeManager.palette()["text_secondary"])
	bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(bd)
	var b_btn := Button.new()
	b_btn.custom_minimum_size = Vector2(0, 50)
	if bool(bounty.get("claimed", false)):
		b_btn.text = "BOUNTY CLAIMED ✓"
		b_btn.disabled = true
	elif bool(bounty.get("done", false)):
		b_btn.text = "CLAIM BOUNTY (+%d)" % int(bounty["reward"])
		b_btn.icon = ThemeManager.get_icon("coin")
		ThemeManager.style_warm_button(b_btn, 16)
		b_btn.pressed.connect(func():
			SaveManager.claim_specimen_bounty()
			AudioManager.play_sfx("coin")
			open_harbor_dock(at_pier)
		)
	else:
		b_btn.text = "In Progress — Catch Matching Specimen"
		b_btn.disabled = true
	bv.add_child(b_btn)

	# 3. Boat Hull Paint & Brass Lantern Workshop (Direct Coin Purchase — Zero Gacha!)
	var w_card := _make_touch_card()
	v.add_child(w_card)
	var wv := _make_touch_vbox(10)
	w_card.add_child(wv)
	wv.add_child(ThemeManager.make_bold_label("Boat Paint & Brass Lantern", 20, ThemeManager.palette()["accent"]))

	var paint_grid := GridContainer.new()
	paint_grid.columns = 2
	paint_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	paint_grid.add_theme_constant_override("h_separation", 8)
	paint_grid.add_theme_constant_override("v_separation", 8)
	wv.add_child(paint_grid)

	var owned_p: Array = SaveManager.data["boat_cosmetics"].get("owned_paints", ["classic"])
	var eq_p := String(SaveManager.data["boat_cosmetics"].get("equipped_paint", "classic"))
	for p_item in SaveManager.BOAT_PAINTS:
		var pid: String = p_item["id"]
		var pb := Button.new()
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 50)
		pb.add_theme_font_size_override("font_size", 16)
		if pid == eq_p:
			pb.text = String(p_item["name"]) + " ✓"
			ThemeManager.style_primary_button(pb, 14)
		elif pid in owned_p:
			pb.text = String(p_item["name"])
		else:
			pb.text = "%s (%d)" % [String(p_item["name"]), int(p_item["cost"])]
			pb.disabled = SaveManager.get_coins() < int(p_item["cost"])
		pb.pressed.connect(func():
			if SaveManager.buy_or_equip_boat_paint(pid):
				AudioManager.play_sfx("coin")
				open_harbor_dock(at_pier)
		)
		paint_grid.add_child(pb)

	var lant_btn := Button.new()
	lant_btn.custom_minimum_size = Vector2(0, 54)
	if SaveManager.has_brass_lantern():
		lant_btn.text = "Brass Expedition Lantern Active ✓ (+15% Night Bite)"
		lant_btn.disabled = true
	else:
		lant_btn.text = "Brass Night Lantern (450 Coins • +15% Night Bite)"
		lant_btn.icon = ThemeManager.get_icon("coin")
		lant_btn.disabled = SaveManager.get_coins() < 450
		ThemeManager.style_warm_button(lant_btn, 16)
		lant_btn.pressed.connect(func():
			if SaveManager.buy_brass_lantern():
				AudioManager.play_sfx("coin")
				open_harbor_dock(at_pier)
		)
	wv.add_child(lant_btn)


func _draw_aquarium_decor() -> void:
	if not is_instance_valid(_aquarium_decor):
		return
	var sz := _aquarium_decor.size
	var t := Time.get_ticks_msec() * 0.001
	_aquarium_decor.draw_rect(Rect2(0, sz.y - 48, sz.x, 48), Color("#9C8A68"))
	_aquarium_decor.draw_rect(Rect2(0, sz.y - 52, sz.x, 10), Color("#BDA982"))
	for sx in [75.0, 210.0, 390.0, 520.0]:
		_aquarium_decor.draw_circle(Vector2(sx, sz.y - 42), 26.0, Color("#5A6E6B"))
		_aquarium_decor.draw_circle(Vector2(sx - 6, sz.y - 48), 12.0, Color("#7F9691"))
	for px in [50.0, 145.0, 480.0, 575.0]:
		for b in range(-1, 2):
			var pts := PackedVector2Array()
			for k in range(6):
				var frac := float(k) / 5.0
				pts.append(Vector2(px + b * 10.0 + sin(t * 2.0 + px * 0.05 + frac * 2.0) * 14.0 * frac, sz.y - 42.0 - 110.0 * frac))
			_aquarium_decor.draw_polyline(pts, Color(0.20, 0.64, 0.44, 0.85), 5.0, true)
	for i in range(8):
		var by := sz.y - 45.0 - fmod(t * 95.0 + i * 68.0, sz.y - 55.0)
		var bx := 38.0 + sin(t * 3.0 + i) * 9.0
		_aquarium_decor.draw_arc(Vector2(bx, by), 4.0 + (i % 3) * 2.0, 0.0, TAU, 12, Color(0.88, 0.99, 1.0, 0.65), 1.6)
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
