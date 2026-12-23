extends Control
## DualSplash — Standar F7 Developer Sequential Dual Splash Screen (Portrait 720x1280):
## 1) "Wild Waters: 2D Boat Fishing" hand-painted gouache title splash with Rubik-Bold emblem
## 2) Official "F7 Developer" portrait brand ident (silent Ogg Theora + crisp PNG fallback).

const GAME_SPLASH_DURATION := 2.6
const F7_SAFETY_TIMEOUT := 5.0

var _stage: int = 0
var _game_layer: Control
var _game_art: TextureRect
var _f7_layer: Control
var _video_player: VideoStreamPlayer
var _f7_fallback: TextureRect
var _fade_rect: ColorRect
var _stage_timer: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_start_game_splash()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#07060C")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# === SPLASH 1: Wild Waters ===
	_game_layer = Control.new()
	_game_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_game_layer)

	_game_art = TextureRect.new()
	_game_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/art/ui/title_splash_bg.png"):
		_game_art.texture = load("res://assets/art/ui/title_splash_bg.png")
	_game_layer.add_child(_game_art)

	# Handcrafted floating title emblem (no clunky white rectangle — crisp shaded storybook typography!)
	var title_wrap := VBoxContainer.new()
	title_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	title_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_wrap.offset_left = -310
	title_wrap.offset_right = 310
	title_wrap.offset_top = 120
	title_wrap.offset_bottom = 300
	_game_layer.add_child(title_wrap)

	var main_lbl := ThemeManager.make_bold_label("WILD WATERS", 64, Color("#FFFBF0"))
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.add_theme_color_override("font_outline_color", Color("#124743"))
	main_lbl.add_theme_constant_override("outline_size", 14)
	main_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.16, 0.18, 0.45))
	main_lbl.add_theme_constant_override("shadow_offset_y", 6)
	title_wrap.add_child(main_lbl)

	var pill_center := CenterContainer.new()
	title_wrap.add_child(pill_center)
	var sub_pill := PanelContainer.new()
	sub_pill.add_theme_stylebox_override("panel", ThemeManager.make_card_style(Color(0.09, 0.44, 0.41, 0.90), Color("#E8D8B5"), Color("#0A2E2B"), 24, 10))
	pill_center.add_child(sub_pill)
	var sub_lbl := ThemeManager.make_bold_label("  2D BOAT FISHING  ", 22, Color("#FFF9E8"))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_pill.add_child(sub_lbl)

	var skip_hint := ThemeManager.make_bold_label("Tap anywhere to play", 22, Color("#FFFDF5"))
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_hint.add_theme_color_override("font_outline_color", Color("#0E2D33"))
	skip_hint.add_theme_constant_override("outline_size", 6)
	skip_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	skip_hint.offset_top = -84
	skip_hint.offset_bottom = -36
	_game_layer.add_child(skip_hint)

	# === SPLASH 2: Official F7 Developer Portrait Brand Ident ===
	_f7_layer = Control.new()
	_f7_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f7_layer.visible = false
	add_child(_f7_layer)

	var f7_bg := ColorRect.new()
	f7_bg.color = Color("#07060C")
	f7_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f7_layer.add_child(f7_bg)

	_f7_fallback = TextureRect.new()
	_f7_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f7_fallback.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_f7_fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/brand/f7_splash_final_frame_portrait.png"):
		_f7_fallback.texture = load("res://assets/brand/f7_splash_final_frame_portrait.png")
	_f7_layer.add_child(_f7_fallback)

	_video_player = VideoStreamPlayer.new()
	_video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_player.expand = true
	_video_player.volume_db = -80.0
	if ResourceLoader.exists("res://assets/brand/f7_splash_portrait.ogv"):
		var stream := load("res://assets/brand/f7_splash_portrait.ogv")
		if stream is VideoStream:
			_video_player.stream = stream
	_video_player.finished.connect(_go_to_main_game)
	_f7_layer.add_child(_video_player)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color("#07060C")
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	_stage_timer = Timer.new()
	_stage_timer.one_shot = true
	add_child(_stage_timer)


func _start_game_splash() -> void:
	_stage = 0
	_game_layer.visible = true
	_f7_layer.visible = false
	_fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.50)
	_stage_timer.timeout.connect(_on_game_splash_timeout, CONNECT_ONE_SHOT)
	_stage_timer.start(GAME_SPLASH_DURATION)


func _on_game_splash_timeout() -> void:
	if _stage == 0:
		_start_f7_splash()


func _start_f7_splash() -> void:
	if _stage >= 1:
		return
	_stage = 1
	_stage_timer.stop()
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.25)
	tw.tween_callback(func():
		_game_layer.visible = false
		_f7_layer.visible = true
		if _video_player.stream != null and DisplayServer.get_name() != "headless":
			_f7_fallback.visible = false
			_video_player.play()
		else:
			_f7_fallback.visible = true
		_stage_timer.timeout.connect(_go_to_main_game, CONNECT_ONE_SHOT)
		_stage_timer.start(F7_SAFETY_TIMEOUT if _video_player.is_playing() else 2.0)
	)
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.22)


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		if _stage == 0:
			_start_f7_splash()
		elif _stage == 1:
			_go_to_main_game()


func _go_to_main_game() -> void:
	if _stage == 2:
		return
	_stage = 2
	_stage_timer.stop()
	if _video_player.is_playing():
		_video_player.stop()
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.24)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/game/MainGame.tscn")
	)
