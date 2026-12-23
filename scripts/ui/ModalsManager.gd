extends Control
class_name ModalsManager
## Unified, compact, Light-Mode-first modal manager for Wild Waters:
## Onboarding, Catch Result (+ Share Card & 2x Rewarded Ad), Fishpedia (96 species + justified text),
## Live Personal Aquarium, Gear/Boat/Remove Ads Shop, Biomes, Offline Fish Traps,
## 7-Day Daily Rewards, Achievements, Settings & About (F7 Developer + Rate App).

signal modal_closed()

var _backdrop: ColorRect
var _center_host: CenterContainer
var _active_panel: Control = null
var _active_modal_name: String = ""
var _pending_catch: Dictionary = {}
var _reward_context: String = ""
var _selected_fishpedia_biome: String = "emerald_river"
var _selected_fishpedia_species: String = "rainbow_trout"
var _selected_shop_tab: int = 0
var _onboarding_step: int = 0
var _aquarium_nodes: Array[Dictionary] = []
var _aquarium_tank: Control = null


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
	# Animate swimming fish inside live Personal Aquarium modal when open
	if visible and _active_modal_name == "aquarium" and is_instance_valid(_aquarium_tank):
		var w := _aquarium_tank.size.x
		var h := _aquarium_tank.size.y
		for item in _aquarium_nodes:
			var tr: TextureRect = item["node"]
			if not is_instance_valid(tr):
				continue
			var pos: Vector2 = item["pos"]
			var dir: float = item["dir"]
			var spd: float = item["spd"]
			pos.x += dir * spd * delta
			pos.y += sin(Time.get_ticks_msec() * 0.002 + float(item["phase"])) * 10.0 * delta
			if pos.x < 16.0:
				dir = 1.0
				tr.flip_h = false
			elif pos.x > maxf(80.0, w - tr.size.x - 16.0):
				dir = -1.0
				tr.flip_h = true
			pos.y = clampf(pos.y, 24.0, maxf(60.0, h - tr.size.y - 24.0))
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
	var name_copy := _active_modal_name
	match name_copy:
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


func _begin_modal(modal_name: String, title_text: String, width_px: float = 880.0, height_px: float = 540.0, show_close: bool = true) -> VBoxContainer:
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
	root.add_theme_constant_override("separation", 10)
	card.add_child(root)

	# Header bar
	var header := HBoxContainer.new()
	root.add_child(header)

	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
	header.add_child(title)

	if show_close:
		var close_btn := Button.new()
		close_btn.text = "Close ✕"
		close_btn.pressed.connect(close_modal)
		header.add_child(close_btn)

	var sep := HSeparator.new()
	root.add_child(sep)
	return root


func _make_fish_preview(catch_or_sp: Dictionary, preview_size: Vector2, morph_mode: int = 0) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = GameDatabase.get_fish_texture(int(catch_or_sp.get("archetype", 0)))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = preview_size
	var sh := load("res://shaders/fish_swim.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("swim_speed", 3.6)
	mat.set_shader_parameter("swim_amp", 3.2)
	mat.set_shader_parameter("species_tint", Color(String(catch_or_sp.get("tint", "#FFFFFF"))))
	mat.set_shader_parameter("morph_mode", morph_mode)
	mat.set_shader_parameter("reveal_amount", 1.0)
	tr.material = mat
	return tr


# ==================== 1. INTERACTIVE FIRST-TIME ONBOARDING ====================
func open_onboarding(step: int = 0) -> void:
	_onboarding_step = clampi(step, 0, 3)
	var steps := [
		{
			"title": "Welcome to Wild Waters!",
			"body": "Sail freely across serene multi-biome waters in your boat. Above the surface, watch for circling seabirds and rising bubbles—these Dynamic Hotspots attract rare natural species and trophy catches across changing weather and times of day."
		},
		{
			"title": "Aim, Cast & Jig Your Lure",
			"body": "Hold the Cast button (or touch the open water) to charge your aiming arc toward a hotspot, then release to cast. Once your lure sinks into Shallow, Mid, or Deep water, tap Twitch / Jig to pulse your lure and draw nearby swimming fish in for a strike."
		},
		{
			"title": "Master the Reel Tension Duel",
			"body": "When a fish strikes, hold the Reel button to pull it toward your boat while watching the Tension Gauge. Keep the indicator smoothly inside the safe green zone—ease off whenever the fish surges or leaps so your line never snaps!"
		},
		{
			"title": "Fishpedia, Aquarium & Offline Traps",
			"body": "Discover 96 real-world species and rare natural morphs (Albino, Melanistic, Golden, Deep-Glow) in your interactive Fishpedia. Showcase favorite catches in your Personal Aquarium, upgrade rods and boats transparently with coins, and deploy Fish Traps to earn passive catches while offline!"
		}
	]
	var cur: Dictionary = steps[_onboarding_step]
	var root := _begin_modal("onboarding", "Angler's Field Guide (%d / 4)" % (_onboarding_step + 1), 660, 340, false)

	var h_lbl := Label.new()
	h_lbl.text = cur["title"]
	h_lbl.add_theme_font_size_override("font_size", 21)
	root.add_child(h_lbl)

	var rtl := ThemeManager.make_justified_rich_text(cur["body"], 16)
	rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(rtl)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)

	# Skippable after step 1 (Standar F7 Developer)
	if _onboarding_step >= 1:
		var skip_btn := Button.new()
		skip_btn.text = "Skip Tutorial"
		skip_btn.pressed.connect(func():
			SaveManager.set_setting("onboarding_done", true)
			close_modal()
		)
		footer.add_child(skip_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	var next_btn := Button.new()
	next_btn.text = "Start Sailing!" if _onboarding_step == 3 else "Next Step ▶"
	ThemeManager.style_primary_button(next_btn)
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		if _onboarding_step < 3:
			open_onboarding(_onboarding_step + 1)
		else:
			SaveManager.set_setting("onboarding_done", true)
			close_modal()
	)
	footer.add_child(next_btn)


# ==================== 2. CATCH RESULT MODAL ====================
func open_catch_result(catch_item: Dictionary, record_info: Dictionary) -> void:
	_pending_catch = catch_item.duplicate(true)
	var title_str := "Catch Landed!"
	if bool(record_info.get("is_new_species", false)):
		title_str = "NEW SPECIES DISCOVERED!"
	elif bool(record_info.get("is_personal_record", false)):
		title_str = "NEW PERSONAL RECORD!"

	var root := _begin_modal("catch", title_str, 700, 440, false)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	root.add_child(row)

	# Left: Gouache fish preview card
	var art_card := PanelContainer.new()
	art_card.custom_minimum_size = Vector2(280, 220)
	art_card.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color("#165864"), ThemeManager.palette()["border"], 14, 12, 2))
	row.add_child(art_card)
	art_card.add_child(_make_fish_preview(catch_item, Vector2(250, 175), int(catch_item.get("morph_shader_mode", 0))))

	# Right: Catch details
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = String(catch_item["name"])
	name_lbl.add_theme_font_size_override("font_size", 24)
	info.add_child(name_lbl)

	var sci_lbl := Label.new()
	sci_lbl.text = String(catch_item["scientific_name"])
	sci_lbl.add_theme_font_size_override("font_size", 14)
	sci_lbl.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
	info.add_child(sci_lbl)

	var badges := Label.new()
	badges.text = "%s  •  %s  •  %s" % [String(catch_item["rarity"]), String(catch_item["size_tier"]), String(catch_item["morph_label"])]
	badges.add_theme_font_size_override("font_size", 15)
	badges.add_theme_color_override("font_color", ThemeManager.palette()["accent_warm"])
	info.add_child(badges)

	var metrics := Label.new()
	metrics.text = "Weight: %.2f kg   |   Length: %.1f cm\nMarket Value: %d Coins" % [
		float(catch_item["weight_kg"]), float(catch_item["length_cm"]), int(catch_item["value"])
	]
	metrics.add_theme_font_size_override("font_size", 16)
	info.add_child(metrics)

	var sp := GameDatabase.get_species(String(catch_item["species_id"]))
	if not sp.is_empty():
		var fact := ThemeManager.make_justified_rich_text(String(sp["description"]), 14)
		info.add_child(fact)

	# Action buttons
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)

	var sell_btn := Button.new()
	sell_btn.text = "Sell (+%d Coins)" % int(catch_item["value"])
	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeManager.style_primary_button(sell_btn)
	sell_btn.pressed.connect(func():
		SaveManager.add_coins(int(_pending_catch["value"]))
		AudioManager.play_sfx("coin")
		close_modal()
		MonetizationManager.maybe_show_interstitial(false)
	)
	actions.add_child(sell_btn)

	var dbl_btn := Button.new()
	dbl_btn.text = "2x Value (+%d) [Ad]" % (int(catch_item["value"]) * 2)
	ThemeManager.style_warm_button(dbl_btn)
	dbl_btn.pressed.connect(func():
		_reward_context = "double_catch"
		MonetizationManager.show_rewarded_ad("double_catch")
	)
	actions.add_child(dbl_btn)

	var aq_btn := Button.new()
	var aq_full: bool = (SaveManager.data["aquarium"] as Array).size() >= SaveManager.MAX_AQUARIUM_FISH
	aq_btn.text = "Aquarium Full" if aq_full else "Keep in Aquarium"
	aq_btn.disabled = aq_full
	aq_btn.pressed.connect(func():
		if SaveManager.add_to_aquarium(_pending_catch):
			AudioManager.play_sfx("plop")
			MonetizationManager.toast_requested.emit("Added %s to your Personal Aquarium!" % String(_pending_catch["name"]))
			close_modal()
	)
	actions.add_child(aq_btn)

	var share_btn := Button.new()
	share_btn.text = "Share Card"
	share_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_tap")
		MonetizationManager.generate_and_share_catch_card(_pending_catch)
	)
	actions.add_child(share_btn)


# ==================== 3. INTERACTIVE FISHPEDIA (96 SPECIES) ====================
func open_fishpedia() -> void:
	var fp: Dictionary = SaveManager.data["fishpedia"]
	var morph_total := 0
	for sid in fp.keys():
		morph_total += (fp[sid].get("morphs", []) as Array).size()

	var root := _begin_modal("fishpedia", "Fishpedia — %d / 96 Species  •  %d / 480 Morphs" % [fp.size(), morph_total], 980, 560)

	# Biome filter tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	for b in GameDatabase.biomes:
		var bid: String = b["id"]
		var btn := Button.new()
		btn.text = String(b["name"])
		if bid == _selected_fishpedia_biome:
			ThemeManager.style_primary_button(btn)
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			_selected_fishpedia_biome = bid
			var list: Array = GameDatabase.species_by_biome.get(bid, [])
			if list.size() > 0:
				_selected_fishpedia_species = String(list[0]["id"])
			open_fishpedia()
		)
		tabs.add_child(btn)

	# Compact 2-column split (Left: 3-column species grid, Right: Detailed Card with Justified narrative)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(510, 410)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var biome_species: Array = GameDatabase.species_by_biome.get(_selected_fishpedia_biome, [])
	for sp in biome_species:
		var sid: String = sp["id"]
		var discovered := fp.has(sid)
		var b_item := Button.new()
		b_item.custom_minimum_size = Vector2(158, 52)
		b_item.text = String(sp["name"]) if discovered else "??? (%s)" % String(sp["rarity"])
		b_item.clip_text = true
		if sid == _selected_fishpedia_species:
			ThemeManager.style_primary_button(b_item)
		b_item.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			_selected_fishpedia_species = sid
			open_fishpedia()
		)
		grid.add_child(b_item)

	# Right detail card
	var detail_card := PanelContainer.new()
	detail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_card.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], 12, 14, 1))
	split.add_child(detail_card)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail_card.add_child(dv)

	var sel := GameDatabase.get_species(_selected_fishpedia_species)
	if sel.is_empty() and biome_species.size() > 0:
		sel = biome_species[0]

	var is_caught := fp.has(String(sel["id"]))
	var rec: Dictionary = fp.get(String(sel["id"]), {})

	var img_box := PanelContainer.new()
	img_box.custom_minimum_size = Vector2(0, 128)
	img_box.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color("#154A59"), ThemeManager.palette()["border"], 10, 8, 1))
	dv.add_child(img_box)
	var f_prev := _make_fish_preview(sel, Vector2(220, 110), 0)
	if not is_caught:
		(f_prev.material as ShaderMaterial).set_shader_parameter("reveal_amount", 0.05)
	img_box.add_child(f_prev)

	var sp_title := Label.new()
	sp_title.text = String(sel["name"]) if is_caught else "Undiscovered Species"
	sp_title.add_theme_font_size_override("font_size", 20)
	dv.add_child(sp_title)

	var sp_meta := Label.new()
	var lure_name := String(GameDatabase.get_lure(String(sel["best_lure"])).get("name", "Any"))
	sp_meta.text = "%s • %s • Depth: %s\nBest Lure: %s\nActive: %s | Weather: %s" % [
		String(sel["scientific_name"]) if is_caught else "Species pending catch",
		String(sel["rarity"]),
		String(sel["depth_zone"]),
		lure_name,
		", ".join(PackedStringArray(sel["active_times"])),
		", ".join(PackedStringArray(sel["active_weathers"]))
	]
	sp_meta.add_theme_font_size_override("font_size", 13)
	sp_meta.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
	dv.add_child(sp_meta)

	var rec_lbl := Label.new()
	if is_caught:
		var morphs_arr: Array = rec.get("morphs", [])
		rec_lbl.text = "Caught: %d  |  Best: %.2f kg (%.1f cm)  |  Morphs: %d / 5" % [
			int(rec.get("count", 0)), float(rec.get("best_kg", 0.0)), float(rec.get("best_cm", 0.0)), morphs_arr.size()
		]
	else:
		rec_lbl.text = "Not yet caught — explore %s water with %s." % [String(sel["depth_zone"]), lure_name]
	rec_lbl.add_theme_font_size_override("font_size", 14)
	rec_lbl.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
	dv.add_child(rec_lbl)

	var bio_text := String(sel["description"]) if is_caught else "Catch this species in its preferred depth and weather window to unlock its complete natural biology notes and personal records."
	dv.add_child(ThemeManager.make_justified_rich_text(bio_text, 14))


# ==================== 4. LIVE PERSONAL AQUARIUM ====================
func open_aquarium() -> void:
	var aq: Array = SaveManager.data["aquarium"]
	var root := _begin_modal("aquarium", "Personal Aquarium Showcase (%d / %d)" % [aq.size(), SaveManager.MAX_AQUARIUM_FISH], 900, 520)

	# Sunlit live swimming glass tank
	var tank_frame := PanelContainer.new()
	tank_frame.custom_minimum_size = Vector2(0, 290)
	tank_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tank_frame.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color("#1A6B78"), ThemeManager.palette()["accent"], 14, 0, 3))
	root.add_child(tank_frame)

	_aquarium_tank = Control.new()
	_aquarium_tank.clip_contents = true
	_aquarium_tank.set_anchors_preset(Control.PRESET_FULL_RECT)
	tank_frame.add_child(_aquarium_tank)

	var bg_caustics := ColorRect.new()
	bg_caustics.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/underwater_caustics.gdshader")
	mat.set_shader_parameter("water_top", Color("#2BA6B0"))
	mat.set_shader_parameter("water_deep", Color("#104457"))
	mat.set_shader_parameter("ray_intensity", 0.65)
	bg_caustics.material = mat
	_aquarium_tank.add_child(bg_caustics)

	if aq.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Your Aquarium is crystal clear and ready!\nChoose 'Keep in Aquarium' after landing any fish to showcase it here."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		empty_lbl.add_theme_color_override("font_color", Color.WHITE)
		_aquarium_tank.add_child(empty_lbl)
	else:
		for i in range(aq.size()):
			var fdata: Dictionary = aq[i]
			var tr := _make_fish_preview(fdata, Vector2(126, 70), int(fdata.get("morph_shader_mode", 0)))
			var dir := 1.0 if (i % 2 == 0) else -1.0
			tr.flip_h = (dir < 0.0)
			var start_p := Vector2(randf_range(40.0, 620.0), randf_range(35.0, 210.0))
			tr.position = start_p
			_aquarium_tank.add_child(tr)
			_aquarium_nodes.append({
				"node": tr, "pos": start_p, "dir": dir, "spd": randf_range(34.0, 68.0), "phase": randf() * TAU
			})

	# Compact bottom roster to sell/release fish
	var roster_scroll := ScrollContainer.new()
	roster_scroll.custom_minimum_size = Vector2(0, 108)
	root.add_child(roster_scroll)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	roster_scroll.add_child(hbox)

	for i in range(aq.size()):
		var fdata: Dictionary = aq[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(185, 92)
		hbox.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)
		var l := Label.new()
		l.text = "%s\n%.2f kg (%s)" % [String(fdata["name"]), float(fdata["weight_kg"]), String(fdata["morph_label"])]
		l.add_theme_font_size_override("font_size", 12)
		v.add_child(l)
		var idx := i
		var sell_b := Button.new()
		sell_b.text = "Sell (+%d)" % int(fdata["value"])
		sell_b.pressed.connect(func():
			SaveManager.remove_from_aquarium(idx)
			AudioManager.play_sfx("coin")
			open_aquarium()
		)
		v.add_child(sell_b)


# ==================== 5. FAIR PROGRESSION SHOP & REMOVE ADS IAP ====================
func open_shop(tab_idx: int = 0) -> void:
	_selected_shop_tab = tab_idx
	var root := _begin_modal("shop", "Angler's Outfitter & Boats — %d Coins" % SaveManager.get_coins(), 920, 540)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	var tab_names := ["Rods & Reels", "Lines & Sonar", "Lures & Bait", "Boats", "Remove Ads (USD 4.99)"]
	for i in range(tab_names.size()):
		var b := Button.new()
		b.text = tab_names[i]
		if i == _selected_shop_tab:
			ThemeManager.style_primary_button(b)
		var tid := i
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			open_shop(tid)
		)
		tabs.add_child(b)

	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	match _selected_shop_tab:
		0:
			_add_gear_upgrade_card(body, "rods", "Fishing Rod (Cast Distance & Max Depth)")
			_add_gear_upgrade_card(body, "reels", "Fishing Reel (Retrieve Speed & Drag Smoothness)")
		1:
			_add_gear_upgrade_card(body, "lines", "Fishing Line (Strength & Wider Safe Zone)")
			_add_gear_upgrade_card(body, "sonars", "Fish Finder Sonar (Depth Reveal & Rare Echoes)")
		2:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 8)
			body.add_child(grid)
			for lure in GameDatabase.gear.get("lures", []):
				var lid: String = lure["id"]
				var owned := SaveManager.is_lure_owned(lid)
				var equipped := String(SaveManager.data.get("equipped_lure", "")) == lid
				var card := PanelContainer.new()
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(card)
				var row := HBoxContainer.new()
				card.add_child(row)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info)
				var t := Label.new()
				t.text = "%s (%s)" % [String(lure["name"]), String(lure["preferred_depth"])]
				t.add_theme_font_size_override("font_size", 15)
				info.add_child(t)
				var d := Label.new()
				d.text = String(lure["desc"])
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				d.add_theme_font_size_override("font_size", 12)
				d.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
				info.add_child(d)
				var btn := Button.new()
				if equipped:
					btn.text = "Equipped"
					btn.disabled = true
				elif owned:
					btn.text = "Equip"
					ThemeManager.style_primary_button(btn)
				else:
					btn.text = "%d Coins" % int(lure["cost"])
					btn.disabled = SaveManager.get_coins() < int(lure["cost"])
				btn.pressed.connect(func():
					if SaveManager.buy_or_equip_lure(lid):
						AudioManager.play_sfx("coin")
						open_shop(2)
				)
				row.add_child(btn)
		3:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 10)
			body.add_child(grid)
			var cur_boat := SaveManager.get_gear_level("boats")
			for b_item in GameDatabase.gear.get("boats", []):
				var tier := int(b_item["tier"])
				var card := PanelContainer.new()
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(card)
				var v := VBoxContainer.new()
				card.add_child(v)
				var top := HBoxContainer.new()
				v.add_child(top)
				var btex := TextureRect.new()
				btex.texture = GameDatabase.get_boat_texture(tier)
				btex.custom_minimum_size = Vector2(128, 72)
				btex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				btex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				top.add_child(btex)
				var bl := Label.new()
				bl.text = "%s\nSpeed: %d  •  Trap Slots: %d" % [String(b_item["name"]), int(b_item["speed"]), int(b_item["trap_slots"])]
				bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				top.add_child(bl)
				var desc := Label.new()
				desc.text = String(b_item["desc"])
				desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				desc.add_theme_font_size_override("font_size", 12)
				desc.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
				v.add_child(desc)
				var btn := Button.new()
				if tier <= cur_boat:
					btn.text = "Active Boat" if tier == cur_boat else "Owned"
					btn.disabled = true
				elif tier == cur_boat + 1:
					btn.text = "Upgrade Boat (%d Coins)" % int(b_item["cost"])
					btn.disabled = SaveManager.get_coins() < int(b_item["cost"])
					ThemeManager.style_primary_button(btn)
					btn.pressed.connect(func():
						if SaveManager.upgrade_gear("boats"):
							AudioManager.play_sfx("coin")
							open_shop(3)
					)
				else:
					btn.text = "Unlock Previous Boat First"
					btn.disabled = true
				v.add_child(btn)
		4:
			var card := PanelContainer.new()
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(card)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 12)
			card.add_child(v)
			var h := Label.new()
			h.text = "Remove Ads Forever — %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL
			h.add_theme_font_size_override("font_size", 22)
			v.add_child(h)
			v.add_child(ThemeManager.make_justified_rich_text(
				"Support F7 Developer with a single transparent one-time purchase. Permanently removes all Banner and Interstitial ads across every biome while keeping optional Rewarded bonuses available whenever you choose. No subscriptions, no gacha, and no paywalls—every rod, boat, and biome in Wild Waters can be earned through relaxed gameplay.",
				15
			))
			var brow := HBoxContainer.new()
			brow.add_theme_constant_override("separation", 12)
			v.add_child(brow)
			var buy_btn := Button.new()
			if SaveManager.is_remove_ads_owned():
				buy_btn.text = "Remove Ads Active ✓"
				buy_btn.disabled = true
			else:
				buy_btn.text = "Remove Ads — %s" % MonetizationManager.REMOVE_ADS_PRICE_LABEL
				ThemeManager.style_warm_button(buy_btn)
				buy_btn.pressed.connect(func(): MonetizationManager.purchase_remove_ads())
			brow.add_child(buy_btn)
			var rest_btn := Button.new()
			rest_btn.text = "Restore Purchase"
			rest_btn.pressed.connect(func(): MonetizationManager.restore_purchases())
			brow.add_child(rest_btn)


func _add_gear_upgrade_card(parent: Control, category: String, label_title: String) -> void:
	var list: Array = GameDatabase.gear.get(category, [])
	var lvl := SaveManager.get_gear_level(category)
	var cur: Dictionary = list[lvl]
	var has_next := lvl + 1 < list.size()

	var card := PanelContainer.new()
	parent.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)

	var title := Label.new()
	title.text = "%s — Tier %d / %d: %s" % [label_title, lvl + 1, list.size(), String(cur["name"])]
	title.add_theme_font_size_override("font_size", 17)
	v.add_child(title)

	var desc := Label.new()
	desc.text = String(cur["desc"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
	v.add_child(desc)

	if has_next:
		var nxt: Dictionary = list[lvl + 1]
		var nxt_lbl := Label.new()
		nxt_lbl.text = "Next Upgrade: %s — %s" % [String(nxt["name"]), String(nxt["desc"])]
		nxt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nxt_lbl.add_theme_font_size_override("font_size", 14)
		nxt_lbl.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
		v.add_child(nxt_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(180, 54)
	if has_next:
		var cost := int(list[lvl + 1]["cost"])
		btn.text = "Upgrade\n%d Coins" % cost
		btn.disabled = SaveManager.get_coins() < cost
		ThemeManager.style_primary_button(btn)
		btn.pressed.connect(func():
			if SaveManager.upgrade_gear(category):
				AudioManager.play_sfx("coin")
				open_shop(_selected_shop_tab)
		)
	else:
		btn.text = "MAX TIER ✓"
		btn.disabled = true
	row.add_child(btn)


# ==================== 6. BIOMES MAP MODAL ====================
func open_biomes() -> void:
	var root := _begin_modal("biomes", "World Waters & Biomes — %d Coins" % SaveManager.get_coins(), 920, 530)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(grid)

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
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)

		var preview := TextureRect.new()
		preview.texture = GameDatabase.biome_textures.get(bid, null)
		preview.custom_minimum_size = Vector2(0, 74)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		v.add_child(preview)

		var name_l := Label.new()
		name_l.text = "%s  (%d / %d species)" % [String(b["name"]), found, sp_list.size()]
		name_l.add_theme_font_size_override("font_size", 16)
		v.add_child(name_l)

		var desc := Label.new()
		desc.text = "%s • Max Depth %.0fm" % [String(b["subtitle"]), float(b["max_depth_m"])]
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
		v.add_child(desc)

		var btn := Button.new()
		if bid == cur_bid:
			btn.text = "Currently Sailing Here"
			btn.disabled = true
		elif unlocked:
			btn.text = "Sail to %s" % String(b["name"])
			ThemeManager.style_primary_button(btn)
			btn.pressed.connect(func():
				SaveManager.unlock_or_select_biome(bid)
				AudioManager.play_sfx("wake")
				close_modal()
			)
		else:
			var cost := int(b["unlock_cost"])
			btn.text = "Unlock Biome (%d Coins)" % cost
			btn.disabled = SaveManager.get_coins() < cost
			ThemeManager.style_warm_button(btn)
			btn.pressed.connect(func():
				if SaveManager.unlock_or_select_biome(bid):
					AudioManager.play_sfx("coin")
					close_modal()
			)
		v.add_child(btn)


# ==================== 7. OFFLINE FISH TRAPS / CRAB POTS ====================
func open_traps(welcome_back: bool = false) -> void:
	var traps: Array = SaveManager.data["traps"]
	var max_slots := SaveManager.get_max_traps()
	var pending := SaveManager.get_pending_trap_catches(false)
	var title := "Welcome Back! Offline Fish Traps" if welcome_back else "Fish Traps & Offline Catches (%d / %d Slots)" % [traps.size(), max_slots]
	var root := _begin_modal("traps", title, 760, 440)

	root.add_child(ThemeManager.make_justified_rich_text(
		"Deploy wooden Fish Traps in your unlocked waters to collect natural passive catches while you are away (up to 8 hours per expedition). Upgrade your boat tier to carry up to 4 traps simultaneously.",
		15
	))

	var info_card := PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(info_card)
	var iv := VBoxContainer.new()
	info_card.add_child(iv)

	var now := int(Time.get_unix_time_from_system())
	if traps.is_empty():
		var none_l := Label.new()
		none_l.text = "No Fish Traps deployed yet! Deploy your first trap in %s below." % String(GameDatabase.get_biome(String(SaveManager.data["current_biome"])).get("name", "current water"))
		none_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(none_l)
	else:
		for i in range(traps.size()):
			var tr_d: Dictionary = traps[i]
			var mins := int((now - int(tr_d.get("deployed_at", now))) / 60)
			var bname := String(GameDatabase.get_biome(String(tr_d.get("biome_id", "emerald_river"))).get("name", "Water"))
			var l := Label.new()
			l.text = "Trap #%d — %s  •  Active for %d min" % [i + 1, bname, mins]
			iv.add_child(l)

	var pend_l := Label.new()
	pend_l.text = "Ready to Claim: %d passive catches waiting!" % pending.size()
	pend_l.add_theme_font_size_override("font_size", 17)
	pend_l.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
	iv.add_child(pend_l)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	root.add_child(brow)

	var deploy_btn := Button.new()
	deploy_btn.text = "Deploy Trap Here (%d/%d)" % [traps.size(), max_slots]
	deploy_btn.disabled = traps.size() >= max_slots
	deploy_btn.pressed.connect(func():
		if SaveManager.deploy_trap(String(SaveManager.data["current_biome"])):
			AudioManager.play_sfx("plop")
			open_traps(false)
	)
	brow.add_child(deploy_btn)

	var claim_btn := Button.new()
	claim_btn.text = "Claim Catches (%d)" % pending.size()
	claim_btn.disabled = pending.is_empty()
	ThemeManager.style_primary_button(claim_btn)
	claim_btn.pressed.connect(func():
		var res := SaveManager.collect_all_traps(false, false)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("Claimed %d trap catches for +%d Coins!" % [(res["catches"] as Array).size(), int(res["coins"])])
		open_traps(false)
	)
	brow.add_child(claim_btn)

	var boost_btn := Button.new()
	boost_btn.text = "Instant Refill / 2x Haul [Ad]"
	boost_btn.disabled = traps.is_empty()
	ThemeManager.style_warm_button(boost_btn)
	boost_btn.pressed.connect(func():
		_reward_context = "trap_boost"
		MonetizationManager.show_rewarded_ad("trap_boost")
	)
	brow.add_child(boost_btn)


# ==================== 8. 7-DAY DAILY REWARDS ====================
func open_daily_rewards() -> void:
	var root := _begin_modal("daily", "7-Day Angler's Daily Rewards", 860, 380)
	var streak := int(SaveManager.data["daily"].get("streak_day", 0))
	var can_claim := SaveManager.can_claim_daily_reward()

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(grid)

	for i in range(GameDatabase.daily_rewards.size()):
		var r: Dictionary = GameDatabase.daily_rewards[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_today := (i == streak and can_claim)
		var claimed := i < streak
		if is_today:
			card.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["accent_warm"], 12, 10, 3))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var dl := Label.new()
		dl.text = String(r["label"])
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_size_override("font_size", 15)
		v.add_child(dl)
		var amt := Label.new()
		amt.text = "+%d\nCoins" % int(r["amount"])
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amt.add_theme_font_size_override("font_size", 17)
		amt.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
		v.add_child(amt)
		var st := Label.new()
		st.text = "Claimed ✓" if claimed else ("TODAY" if is_today else "Upcoming")
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.add_theme_font_size_override("font_size", 12)
		v.add_child(st)

	var claim_btn := Button.new()
	claim_btn.text = "Claim Today's Reward!" if can_claim else "Today's Reward Claimed — Return Tomorrow!"
	claim_btn.disabled = not can_claim
	ThemeManager.style_primary_button(claim_btn)
	claim_btn.pressed.connect(func():
		var rew := SaveManager.claim_daily_reward()
		if not rew.is_empty():
			AudioManager.play_sfx("coin")
			MonetizationManager.toast_requested.emit("Daily Reward Claimed: +%d Coins!" % int(rew["amount"]))
			open_daily_rewards()
	)
	root.add_child(claim_btn)


# ==================== 9. ACHIEVEMENTS MODAL ====================
func open_achievements() -> void:
	var claimed: Array = SaveManager.data["achievements_claimed"]
	var root := _begin_modal("achievements", "Achievements (%d / %d Unlocked)" % [claimed.size(), GameDatabase.achievements.size()], 900, 520)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for ach in GameDatabase.achievements:
		var aid: String = ach["id"]
		var done := aid in claimed
		var cur_v := mini(SaveManager.get_metric_value(String(ach["metric"])), int(ach["target"]))
		var tgt := int(ach["target"])

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)
		var t := Label.new()
		t.text = ("✓ " if done else "") + String(ach["title"])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", 15)
		if done:
			t.add_theme_color_override("font_color", ThemeManager.palette()["accent"])
		top.add_child(t)
		var rw := Label.new()
		rw.text = "+%d Coins" % int(ach["reward"])
		rw.add_theme_font_size_override("font_size", 13)
		rw.add_theme_color_override("font_color", ThemeManager.palette()["accent_warm"])
		top.add_child(rw)

		var d := Label.new()
		d.text = "%s (%d / %d)" % [String(ach["desc"]), cur_v, tgt]
		d.add_theme_font_size_override("font_size", 12)
		d.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
		v.add_child(d)

		var pb := ProgressBar.new()
		pb.max_value = float(tgt)
		pb.value = float(cur_v)
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 8)
		v.add_child(pb)


# ==================== 10. SETTINGS & ABOUT (STANDAR F7 DEVELOPER) ====================
func open_settings_and_about() -> void:
	var root := _begin_modal("settings", "Settings & About — Wild Waters", 900, 520)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)

	# Left Column: Audio, Theme, Haptics, Graphics, Restore Purchase
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)

	var s_head := Label.new()
	s_head.text = "Preferences & Display"
	s_head.add_theme_font_size_override("font_size", 18)
	left.add_child(s_head)

	# Nature Ambience Volume
	var amb_l := Label.new()
	amb_l.text = "Nature Ambience Volume (Zero-Instrument Soundscape)"
	amb_l.add_theme_font_size_override("font_size", 14)
	left.add_child(amb_l)
	var amb_s := HSlider.new()
	amb_s.min_value = 0.0
	amb_s.max_value = 1.0
	amb_s.step = 0.05
	amb_s.value = float(SaveManager.get_setting("ambience_volume", 0.78))
	amb_s.value_changed.connect(func(v: float):
		SaveManager.set_setting("ambience_volume", v)
		AudioManager.apply_volumes()
	)
	left.add_child(amb_s)

	# SFX Volume
	var sfx_l := Label.new()
	sfx_l.text = "Tactile SFX Volume (Cast, Plop, Reel Clicker)"
	sfx_l.add_theme_font_size_override("font_size", 14)
	left.add_child(sfx_l)
	var sfx_s := HSlider.new()
	sfx_s.min_value = 0.0
	sfx_s.max_value = 1.0
	sfx_s.step = 0.05
	sfx_s.value = float(SaveManager.get_setting("sfx_volume", 0.85))
	sfx_s.value_changed.connect(func(v: float):
		SaveManager.set_setting("sfx_volume", v)
		AudioManager.apply_volumes()
	)
	left.add_child(sfx_s)

	# Theme Mode Selector (Default Light Mode + Dark + High Contrast Nature)
	var th_l := Label.new()
	th_l.text = "UI Theme Palette"
	th_l.add_theme_font_size_override("font_size", 14)
	left.add_child(th_l)
	var th_row := HBoxContainer.new()
	th_row.add_theme_constant_override("separation", 6)
	left.add_child(th_row)
	for tid in ["light", "dark", "nature"]:
		var tb := Button.new()
		tb.text = "Light" if tid == "light" else ("Dark" if tid == "dark" else "Nature HC")
		if ThemeManager.current_theme_id == tid:
			ThemeManager.style_primary_button(tb)
		var id_copy: String = tid
		tb.pressed.connect(func():
			AudioManager.play_sfx("ui_tap")
			ThemeManager.set_theme_mode(id_copy)
		)
		th_row.add_child(tb)

	# Haptics & Graphics Quality
	var hap_cb := CheckButton.new()
	hap_cb.text = "Tactile Haptics on Strike & Cast"
	hap_cb.button_pressed = bool(SaveManager.get_setting("haptics", true))
	hap_cb.toggled.connect(func(on: bool): SaveManager.set_setting("haptics", on))
	left.add_child(hap_cb)

	var gq_row := HBoxContainer.new()
	gq_row.add_theme_constant_override("separation", 6)
	left.add_child(gq_row)
	var gq_l := Label.new()
	gq_l.text = "Water Shaders:"
	gq_row.add_child(gq_l)
	var cur_q := String(SaveManager.get_setting("graphics_quality", "high"))
	for q in ["low", "medium", "high"]:
		var qb := Button.new()
		qb.text = q.capitalize()
		if cur_q == q:
			ThemeManager.style_primary_button(qb)
		var q_copy: String = q
		qb.pressed.connect(func():
			SaveManager.set_setting("graphics_quality", q_copy)
			open_settings_and_about()
		)
		gq_row.add_child(qb)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	left.add_child(util_row)
	var rest_b := Button.new()
	rest_b.text = "Restore Purchase"
	rest_b.pressed.connect(func(): MonetizationManager.restore_purchases())
	util_row.add_child(rest_b)
	var tut_b := Button.new()
	tut_b.text = "Replay Tutorial"
	tut_b.pressed.connect(func(): open_onboarding(0))
	util_row.add_child(tut_b)

	# Right Column: About Wild Waters & F7 Developer + Rate & Share
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(ThemeManager.palette()["bg_card_alt"], ThemeManager.palette()["border"], 12, 14, 1))
	cols.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 12)
	rv.add_child(brand_row)
	if ResourceLoader.exists("res://assets/brand/f7_mark.svg"):
		var f7_icon := TextureRect.new()
		f7_icon.texture = load("res://assets/brand/f7_mark.svg")
		f7_icon.custom_minimum_size = Vector2(46, 46)
		f7_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f7_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		brand_row.add_child(f7_icon)
	var ab_title := Label.new()
	ab_title.text = "Wild Waters: 2D Boat Fishing\nVersion 1.0.0  •  F7 Developer"
	ab_title.add_theme_font_size_override("font_size", 16)
	brand_row.add_child(ab_title)

	rv.add_child(ThemeManager.make_justified_rich_text(
		"Crafted by F7 Developer as a serene, nature-grounded 2D fishing adventure. Every one of our 96 species is rooted in real freshwater and marine biology, accompanied exclusively by pure natural water, wind, and wildlife soundscapes without musical instruments.",
		14
	))

	var share_rate_row := HBoxContainer.new()
	share_rate_row.add_theme_constant_override("separation", 10)
	rv.add_child(share_rate_row)

	var rate_b := Button.new()
	rate_b.text = "★ Rate on Google Play"
	rate_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeManager.style_primary_button(rate_b)
	rate_b.pressed.connect(func(): MonetizationManager.request_rate_app())
	share_rate_row.add_child(rate_b)

	var share_g := Button.new()
	share_g.text = "Share Game"
	share_g.pressed.connect(func():
		DisplayServer.clipboard_set("Relax and explore 96 real-world fish species in Wild Waters: 2D Boat Fishing by F7 Developer! " + MonetizationManager.GOOGLE_PLAY_URL)
		MonetizationManager.toast_requested.emit("Game link copied to clipboard!")
	)
	share_rate_row.add_child(share_g)

	var ads_status := Label.new()
	ads_status.text = "License: Remove Ads Active ✓" if SaveManager.is_remove_ads_owned() else "Ad-Supported • Remove Ads available in Shop (USD 4.99)"
	ads_status.add_theme_font_size_override("font_size", 13)
	ads_status.add_theme_color_override("font_color", ThemeManager.palette()["text_secondary"])
	rv.add_child(ads_status)


func _on_rewarded_completed(reward_tag: String) -> void:
	if reward_tag == "double_catch" and not _pending_catch.is_empty():
		var doubled := int(_pending_catch["value"]) * 2
		SaveManager.add_coins(doubled)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("2x Reward Claimed: +%d Coins!" % doubled)
		close_modal()
	elif reward_tag == "trap_boost":
		var res := SaveManager.collect_all_traps(true, true)
		AudioManager.play_sfx("coin")
		MonetizationManager.toast_requested.emit("2x Trap Haul Collected: %d catches (+%d Coins)!" % [(res["catches"] as Array).size(), int(res["coins"])])
		if _active_modal_name == "traps":
			open_traps(false)


func _on_purchase_completed(_sku: String, _success: bool, msg: String) -> void:
	MonetizationManager.toast_requested.emit(msg)
	if visible and _active_modal_name in ["shop", "settings"]:
		reopen_current()
