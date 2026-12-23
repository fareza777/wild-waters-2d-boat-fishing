extends Control
## DualSplash — Standar F7 Developer Sequential Dual Splash Screen:
## 1) "Wild Waters: 2D Boat Fishing" custom hand-painted gouache title splash
## 2) Official "F7 Developer" brand splash from G:\My Drive\F7 Developer - Content\F7 Brand
##    (played via Ogg Theora silent video per zero-musical-instrument preference, with crisp PNG fallback).

const GAME_SPLASH_DURATION := 2.6
const F7_SAFETY_TIMEOUT := 5.0

var _stage: int = 0 # 0 = Game Title Splash, 1 = F7 Developer Brand Splash, 2 = Done
var _game_layer: Control
var _game_art: TextureRect
var _f7_layer: Control
var _video_player: VideoStreamPlayer
var _f7_fallback: TextureRect
var _fade_rect: ColorRect
var _stage_timer: Timer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_start_game_splash()


func _build_ui() -> void:
	# Base #07060C background for seamless F7 splash hand-off
	var bg := ColorRect.new()
	bg.color = Color("#07060C")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# === SPLASH 1: Wild Waters: 2D Boat Fishing ===
	_game_layer = Control.new()
	_game_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_game_layer)

	_game_art = TextureRect.new()
	_game_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/art/ui/title_splash_bg.png"):
		_game_art.texture = load("res://assets/art/ui/title_splash_bg.png")
	_game_layer.add_child(_game_art)

	# Soft airy daylight title plaque in the clean upper-center sky
	var title_box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.99, 0.96, 0.88)
	sb.border_color = Color("#1C7C72")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 14
	title_box.add_theme_stylebox_override("panel", sb)
	title_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_box.offset_left = -280
	title_box.offset_right = 280
	title_box.offset_top = 128
	title_box.offset_bottom = 264
	_game_layer.add_child(title_box)

	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_child(tv)

	var main_lbl := Label.new()
	main_lbl.text = "WILD WATERS"
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.add_theme_font_size_override("font_size", 46)
	main_lbl.add_theme_color_override("font_color", Color("#164E49"))
	tv.add_child(main_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "2D Boat Fishing & Natural Fishpedia"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 19)
	sub_lbl.add_theme_color_override("font_color", Color("#3E6866"))
	tv.add_child(sub_lbl)

	var skip_hint := Label.new()
	skip_hint.text = "Tap anywhere to continue"
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	skip_hint.offset_top = -42
	skip_hint.offset_bottom = -14
	skip_hint.add_theme_font_size_override("font_size", 14)
	skip_hint.add_theme_color_override("font_color", Color(0.96, 0.99, 0.98, 0.85))
	_game_layer.add_child(skip_hint)

	# === SPLASH 2: Official F7 Developer Brand Splash ===
	_f7_layer = Control.new()
	_f7_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_f7_layer.visible = false
	add_child(_f7_layer)

	var f7_bg := ColorRect.new()
	f7_bg.color = Color("#07060C")
	f7_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_f7_layer.add_child(f7_bg)

	_f7_fallback = TextureRect.new()
	_f7_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	_f7_fallback.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_f7_fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/brand/f7_splash_final_frame_portrait.png"):
		_f7_fallback.texture = load("res://assets/brand/f7_splash_final_frame_portrait.png")
	_f7_layer.add_child(_f7_fallback)

	_video_player = VideoStreamPlayer.new()
	_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video_player.expand = true
	_video_player.volume_db = -80.0 # Strictly silent per zero-musical-instruments rule
	if ResourceLoader.exists("res://assets/brand/f7_splash_portrait.ogv"):
		var stream := load("res://assets/brand/f7_splash_portrait.ogv")
		if stream is VideoStream:
			_video_player.stream = stream
	_video_player.finished.connect(_go_to_main_game)
	_f7_layer.add_child(_video_player)

	# Fade curtain
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color("#07060C")
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.55)
	_stage_timer.timeout.connect(_on_game_splash_timeout, CONNECT_ONE_SHOT)
	_stage_timer.start(GAME_SPLASH_DURATION)


func _on_game_splash_timeout() -> void:
	if _stage != 0:
		return
	_start_f7_splash()


func _start_f7_splash() -> void:
	if _stage >= 1:
		return
	_stage = 1
	_stage_timer.stop()

	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.28)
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
	if event is InputEventScreenTouch and event.pressed:
		_advance_on_tap()
	elif event is InputEventMouseButton and event.pressed:
		_advance_on_tap()
	elif event is InputEventKey and event.pressed:
		_advance_on_tap()


func _advance_on_tap() -> void:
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
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.25)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/game/MainGame.tscn")
	)
