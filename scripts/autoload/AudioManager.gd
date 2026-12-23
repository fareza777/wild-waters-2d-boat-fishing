extends Node
## AudioManager — Strictly ZERO musical instruments.
## Adaptive natural soundscape (biome water + rain layer + nocturnal crickets layer)
## + pitch-reactive mechanical reel drag clicker + tactile SFX + haptics.

var _amb_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _night_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _current_amb_path: String = ""
var _is_raining: bool = false
var _is_night: bool = false

const SFX_PATHS := {
	"cast": "res://assets/audio/sfx/sfx_cast.wav",
	"plop": "res://assets/audio/sfx/sfx_plop.wav",
	"splash": "res://assets/audio/sfx/sfx_splash.wav",
	"reel_click": "res://assets/audio/sfx/sfx_reel_click.wav",
	"bite": "res://assets/audio/sfx/sfx_bite.wav",
	"catch": "res://assets/audio/sfx/sfx_catch.wav",
	"snap": "res://assets/audio/sfx/sfx_snap.wav",
	"ui_tap": "res://assets/audio/sfx/sfx_ui_tap.wav",
	"sonar": "res://assets/audio/sfx/sfx_sonar.wav",
	"coin": "res://assets/audio/sfx/sfx_coin.wav",
	"wake": "res://assets/audio/sfx/sfx_boat_wake.wav",
	"counter": "res://assets/audio/sfx/sfx_counter.wav",
	"bottle": "res://assets/audio/sfx/sfx_bottle.wav",
}


func _ready() -> void:
	_amb_player = AudioStreamPlayer.new()
	add_child(_amb_player)
	_amb_player.finished.connect(func():
		if _amb_player.stream != null:
			_amb_player.play()
	)

	_rain_player = AudioStreamPlayer.new()
	add_child(_rain_player)
	if ResourceLoader.exists("res://assets/audio/ambience/amb_rain.wav"):
		_rain_player.stream = load("res://assets/audio/ambience/amb_rain.wav")
	_rain_player.finished.connect(func():
		if _is_raining and _rain_player.stream != null:
			_rain_player.play()
	)

	_night_player = AudioStreamPlayer.new()
	add_child(_night_player)
	if ResourceLoader.exists("res://assets/audio/ambience/amb_night.wav"):
		_night_player.stream = load("res://assets/audio/ambience/amb_night.wav")
	_night_player.finished.connect(func():
		if _is_night and _night_player.stream != null:
			_night_player.play()
	)

	for _i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_cache[key] = load(path)

	apply_volumes()


func apply_volumes() -> void:
	var amb_vol := float(SaveManager.get_setting("ambience_volume", 0.78))
	var sfx_vol := float(SaveManager.get_setting("sfx_volume", 0.85))
	_amb_player.volume_db = linear_to_db(maxf(0.0001, amb_vol * 0.75)) if amb_vol > 0.01 else -80.0
	_rain_player.volume_db = linear_to_db(maxf(0.0001, amb_vol * 0.55)) if (_is_raining and amb_vol > 0.01) else -80.0
	_night_player.volume_db = linear_to_db(maxf(0.0001, amb_vol * 0.48)) if (_is_night and amb_vol > 0.01) else -80.0
	for p in _sfx_pool:
		p.volume_db = linear_to_db(maxf(0.0001, sfx_vol)) if sfx_vol > 0.01 else -80.0


func set_biome_ambience(amb_path: String) -> void:
	if amb_path == _current_amb_path and _amb_player.playing:
		return
	_current_amb_path = amb_path
	if ResourceLoader.exists(amb_path):
		_amb_player.stream = load(amb_path)
		apply_volumes()
		_amb_player.play()


func set_rain_active(active: bool) -> void:
	_is_raining = active
	apply_volumes()
	if active and _rain_player.stream != null and not _rain_player.playing:
		_rain_player.play()
	elif not active and _rain_player.playing:
		_rain_player.stop()


func set_night_active(active: bool) -> void:
	_is_night = active
	apply_volumes()
	if active and _night_player.stream != null and not _night_player.playing:
		_night_player.play()
	elif not active and _night_player.playing:
		_night_player.stop()


func play_sfx(name_key: String, pitch_jitter: float = 0.06, base_pitch: float = 1.0) -> void:
	var sfx_vol := float(SaveManager.get_setting("sfx_volume", 0.85))
	if sfx_vol <= 0.01:
		return
	var stream: AudioStream = _sfx_cache.get(name_key, null)
	if stream == null:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = maxf(0.5, base_pitch + randf_range(-pitch_jitter, pitch_jitter))
			p.volume_db = linear_to_db(maxf(0.0001, sfx_vol))
			p.play()
			return
	_sfx_pool[0].stream = stream
	_sfx_pool[0].pitch_scale = maxf(0.5, base_pitch + randf_range(-pitch_jitter, pitch_jitter))
	_sfx_pool[0].play()


func play_reel_drag(tension_norm: float) -> void:
	## Pitch-reactive mechanical drag clicker: climbs crisply as line tension approaches red!
	var pitch := lerpf(0.86, 1.52, clampf(tension_norm, 0.0, 1.0))
	play_sfx("reel_click", 0.04, pitch)


func haptic(ms: int = 28) -> void:
	if not bool(SaveManager.get_setting("haptics", true)):
		return
	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		Input.vibrate_handheld(ms)
