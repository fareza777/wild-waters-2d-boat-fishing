extends Control
## DualSplash — Standar F7 Developer Sequential Dual Movie Intro (Portrait 720x1280):
## 1) Real 10s Animated Opening Cinematic Movie ("Wild Waters: 2D Boat Fishing", assets/movies/wild_waters_intro.ogv)
##    with zero-instrument natural soundscape + crisp "Skip ▶" pill button.
## 2) Official "F7 Developer" Portrait Brand Movie (assets/brand/f7_splash_portrait.ogv) on #07060C.

const INTRO_SAFETY_TIMEOUT := 11.2
const F7_SAFETY_TIMEOUT := 5.0

var _stage: int = 0 # 0 = Opening Cinematic Movie, 1 = F7 Brand Movie, 2 = Done
var _intro_player: VideoStreamPlayer
var _intro_fallback: TextureRect
var _f7_player: VideoStreamPlayer
var _f7_fallback: TextureRect
var _skip_btn: Button
var _fade_rect: ColorRect
var _stage_timer: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_start_intro_movie()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#07060C")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# === MOVIE 1: Wild Waters 10s Portrait Cinematic Intro ===
	_intro_fallback = TextureRect.new()
	_intro_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_fallback.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/art/ui/title_splash_bg.png"):
		_intro_fallback.texture = load("res://assets/art/ui/title_splash_bg.png")
	add_child(_intro_fallback)

	_intro_player = VideoStreamPlayer.new()
	_intro_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_player.expand = true
	var amb_vol := float(SaveManager.get_setting("ambience_volume", 0.78))
	_intro_player.volume_db = linear_to_db(maxf(0.0001, amb_vol * 0.85)) if amb_vol > 0.02 else -80.0
	if ResourceLoader.exists("res://assets/movies/wild_waters_intro.ogv"):
		var s := load("res://assets/movies/wild_waters_intro.ogv")
		if s is VideoStream:
			_intro_player.stream = s
	_intro_player.finished.connect(_start_f7_movie)
	add_child(_intro_player)

	# === MOVIE 2: Official F7 Developer Portrait Brand Movie ===
	_f7_fallback = TextureRect.new()
	_f7_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f7_fallback.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_f7_fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_f7_fallback.visible = false
	if ResourceLoader.exists("res://assets/brand/f7_splash_final_frame_portrait.png"):
		_f7_fallback.texture = load("res://assets/brand/f7_splash_final_frame_portrait.png")
	add_child(_f7_fallback)

	_f7_player = VideoStreamPlayer.new()
	_f7_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f7_player.expand = true
	_f7_player.visible = false
	_f7_player.volume_db = -80.0 # Strictly silent per zero-musical-instruments preference
	if ResourceLoader.exists("res://assets/brand/f7_splash_portrait.ogv"):
		var s2 := load("res://assets/brand/f7_splash_portrait.ogv")
		if s2 is VideoStream:
			_f7_player.stream = s2
	_f7_player.finished.connect(_go_to_main_game)
	add_child(_f7_player)

	# Crisp floating Skip Pill Button (top-right inside SafeArea)
	_skip_btn = Button.new()
	_skip_btn.text = "Skip ▶"
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.offset_left = -152
	_skip_btn.offset_right = -24
	_skip_btn.offset_top = 48
	_skip_btn.offset_bottom = 98
	_skip_btn.add_theme_font_size_override("font_size", 19)
	_skip_btn.add_theme_stylebox_override("normal", ThemeManager.make_bevel_button(Color(0.08, 0.14, 0.17, 0.72), Color(0.92, 0.96, 0.94, 0.55), 22, 16, 8))
	_skip_btn.add_theme_color_override("font_color", Color("#FFFBF0"))
	_skip_btn.pressed.connect(_advance_stage)
	add_child(_skip_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color("#07060C")
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	_stage_timer = Timer.new()
	_stage_timer.one_shot = true
	add_child(_stage_timer)


func _start_intro_movie() -> void:
	_stage = 0
	_fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.35)

	if _intro_player.stream != null and DisplayServer.get_name() != "headless":
		_intro_fallback.visible = false
		_intro_player.visible = true
		_intro_player.play()
		_stage_timer.timeout.connect(_start_f7_movie, CONNECT_ONE_SHOT)
		_stage_timer.start(INTRO_SAFETY_TIMEOUT)
	else:
		_intro_fallback.visible = true
		_intro_player.visible = false
		_stage_timer.timeout.connect(_start_f7_movie, CONNECT_ONE_SHOT)
		_stage_timer.start(2.2)


func _start_f7_movie() -> void:
	if _stage >= 1:
		return
	_stage = 1
	_stage_timer.stop()
	if _intro_player.is_playing():
		_intro_player.stop()

	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.22)
	tw.tween_callback(func():
		_intro_player.visible = false
		_intro_fallback.visible = false
		if _f7_player.stream != null and DisplayServer.get_name() != "headless":
			_f7_fallback.visible = false
			_f7_player.visible = true
			_f7_player.play()
			_stage_timer.timeout.connect(_go_to_main_game, CONNECT_ONE_SHOT)
			_stage_timer.start(F7_SAFETY_TIMEOUT)
		else:
			_f7_fallback.visible = true
			_f7_player.visible = false
			_stage_timer.timeout.connect(_go_to_main_game, CONNECT_ONE_SHOT)
			_stage_timer.start(2.0)
	)
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.20)


func _advance_stage() -> void:
	if _stage == 0:
		_start_f7_movie()
	elif _stage == 1:
		_go_to_main_game()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_advance_stage()


func _go_to_main_game() -> void:
	if _stage == 2:
		return
	_stage = 2
	_stage_timer.stop()
	if _intro_player.is_playing():
		_intro_player.stop()
	if _f7_player.is_playing():
		_f7_player.stop()
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.24)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/game/MainGame.tscn")
	)
