extends Node
## ThemeManager — Cozy Hand-Crafted Storybook Mobile Theme (Light Mode Default)
## Powered by Rubik-Regular / Rubik-Bold typography, chunky tactile 3D-bevel buttons,
## big mobile-legible font sizes, and bespoke high-DPI UI icons.

signal theme_changed(theme_id: String)

const PALETTES := {
	"light": {
		"name": "Storybook Daylight",
		"bg_card": Color("#FFFBF2"),
		"bg_card_alt": Color("#F2EBD9"),
		"bg_overlay": Color(0.05, 0.14, 0.17, 0.56),
		"border": Color("#D1C1A3"),
		"border_dark": Color("#9E8B6B"),
		"accent": Color("#178579"),
		"accent_dark": Color("#0F5C54"),
		"accent_warm": Color("#E08A24"),
		"accent_warm_dark": Color("#A86011"),
		"danger": Color("#D64541"),
		"danger_dark": Color("#942926"),
		"text_primary": Color("#183036"),
		"text_secondary": Color("#536C70"),
		"text_on_accent": Color("#FFFFFF"),
		"hud_pill": Color(1.0, 0.985, 0.945, 0.94),
	},
	"dark": {
		"name": "Twilight Harbor",
		"bg_card": Color("#162630"),
		"bg_card_alt": Color("#1F3542"),
		"bg_overlay": Color(0.02, 0.05, 0.08, 0.72),
		"border": Color("#345466"),
		"border_dark": Color("#1F3745"),
		"accent": Color("#2CB8A8"),
		"accent_dark": Color("#1A8276"),
		"accent_warm": Color("#F09D38"),
		"accent_warm_dark": Color("#B36B16"),
		"danger": Color("#E65C55"),
		"danger_dark": Color("#A3322D"),
		"text_primary": Color("#F2F9FA"),
		"text_secondary": Color("#A8C5CE"),
		"text_on_accent": Color("#0B1C20"),
		"hud_pill": Color(0.09, 0.16, 0.21, 0.92),
	},
	"nature": {
		"name": "High-Contrast Field Guide",
		"bg_card": Color("#FFFDF6"),
		"bg_card_alt": Color("#EDE4CE"),
		"bg_overlay": Color(0.04, 0.08, 0.06, 0.65),
		"border": Color("#5D6B53"),
		"border_dark": Color("#3A4533"),
		"accent": Color("#16633B"),
		"accent_dark": Color("#0C3D24"),
		"accent_warm": Color("#B85F0B"),
		"accent_warm_dark": Color("#7D3E04"),
		"danger": Color("#B02222"),
		"danger_dark": Color("#751212"),
		"text_primary": Color("#111C15"),
		"text_secondary": Color("#34473A"),
		"text_on_accent": Color("#FFFFFF"),
		"hud_pill": Color(1.0, 0.99, 0.95, 0.97),
	}
}

var current_theme_id: String = "light"
var active_theme: Theme
var font_regular: Font
var font_bold: Font
var _icon_cache: Dictionary = {}


func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/Rubik-Regular.ttf"):
		font_regular = load("res://assets/fonts/Rubik-Regular.ttf")
	if ResourceLoader.exists("res://assets/fonts/Rubik-Bold.ttf"):
		font_bold = load("res://assets/fonts/Rubik-Bold.ttf")

	current_theme_id = String(SaveManager.get_setting("theme", "light"))
	if not PALETTES.has(current_theme_id):
		current_theme_id = "light"
	active_theme = _build_theme(current_theme_id)


func get_icon(icon_name: String) -> Texture2D:
	if _icon_cache.has(icon_name):
		return _icon_cache[icon_name]
	var path := "res://assets/art/ui/icons/icon_%s.png" % icon_name
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		_icon_cache[icon_name] = tex
		return tex
	return null


func set_theme_mode(theme_id: String) -> void:
	if not PALETTES.has(theme_id):
		return
	current_theme_id = theme_id
	SaveManager.set_setting("theme", theme_id)
	active_theme = _build_theme(theme_id)
	theme_changed.emit(theme_id)


func palette() -> Dictionary:
	return PALETTES.get(current_theme_id, PALETTES["light"])


func make_card_style(bg_color: Color, border_color: Color, bottom_bevel: Color, radius: int = 22, pad: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0.05, 0.12, 0.14, 0.22)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 5)
	return sb


func make_bevel_button(bg: Color, bevel: Color, radius: int = 18, pad_h: int = 18, pad_v: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bevel
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v + 2
	sb.shadow_color = Color(0.04, 0.10, 0.12, 0.20)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


func make_bevel_button_pressed(bg: Color, bevel: Color, radius: int = 18, pad_h: int = 18, pad_v: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg.darkened(0.08)
	sb.border_color = bevel
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 4
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v + 2
	sb.content_margin_bottom = pad_v
	return sb


func _build_theme(theme_id: String) -> Theme:
	var p: Dictionary = PALETTES[theme_id]
	var t := Theme.new()
	t.default_font_size = 20
	if font_regular != null:
		t.default_font = font_regular

	# PanelContainer & Panel (Storybook parchment cards)
	t.set_stylebox("panel", "PanelContainer", make_card_style(p["bg_card"], p["border"], p["border_dark"], 22, 16))
	t.set_stylebox("panel", "Panel", make_card_style(p["bg_card"], p["border"], p["border_dark"], 22, 14))

	# Labels & RichTextLabel
	t.set_color("font_color", "Label", p["text_primary"])
	t.set_color("default_color", "RichTextLabel", p["text_primary"])

	# Default Tactile Button (Warm Cream Parchment with crisp 3D wood bevel + clean icon cap)
	if font_bold != null:
		t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 19)
	t.set_constant("icon_max_width", "Button", 34)
	t.set_constant("h_separation", "Button", 10)
	t.set_stylebox("normal", "Button", make_bevel_button(p["bg_card"], p["border_dark"], 18, 14, 10))
	t.set_stylebox("hover", "Button", make_bevel_button(p["bg_card_alt"], p["accent"], 18, 16, 10))
	t.set_stylebox("pressed", "Button", make_bevel_button_pressed(p["bg_card_alt"], p["accent"], 18, 16, 10))
	t.set_stylebox("disabled", "Button", make_bevel_button(p["bg_card_alt"].darkened(0.05), p["border"], 18, 16, 10))
	t.set_color("font_color", "Button", p["text_primary"])
	t.set_color("font_hover_color", "Button", p["text_primary"])
	t.set_color("font_pressed_color", "Button", p["text_primary"])
	t.set_color("font_disabled_color", "Button", p["text_secondary"])

	# ProgressBar
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = p["bg_card_alt"]
	pb_bg.border_color = p["border"]
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(10)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = p["accent"]
	pb_fill.set_corner_radius_all(8)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	t.set_color("font_color", "CheckButton", p["text_primary"])
	t.set_font_size("font_size", "CheckButton", 20)
	return t


func make_bold_label(text_str: String, size_px: int = 24, color_override: Color = Color(-1, -1, -1)) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	if font_bold != null:
		lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", size_px)
	if color_override.r >= 0.0:
		lbl.add_theme_color_override("font_color", color_override)
	return lbl


func style_primary_button(btn: Button, radius: int = 20) -> void:
	var p := palette()
	if font_bold != null:
		btn.add_theme_font_override("font", font_bold)
	btn.add_theme_stylebox_override("normal", make_bevel_button(p["accent"], p["accent_dark"], radius, 18, 12))
	btn.add_theme_stylebox_override("hover", make_bevel_button(p["accent"].lightened(0.06), p["accent_dark"], radius, 18, 12))
	btn.add_theme_stylebox_override("pressed", make_bevel_button_pressed(p["accent"], p["accent_dark"], radius, 18, 12))
	btn.add_theme_color_override("font_color", p["text_on_accent"])
	btn.add_theme_color_override("font_hover_color", p["text_on_accent"])
	btn.add_theme_color_override("font_pressed_color", p["text_on_accent"])


func style_warm_button(btn: Button, radius: int = 20) -> void:
	var p := palette()
	if font_bold != null:
		btn.add_theme_font_override("font", font_bold)
	btn.add_theme_stylebox_override("normal", make_bevel_button(p["accent_warm"], p["accent_warm_dark"], radius, 18, 12))
	btn.add_theme_stylebox_override("hover", make_bevel_button(p["accent_warm"].lightened(0.06), p["accent_warm_dark"], radius, 18, 12))
	btn.add_theme_stylebox_override("pressed", make_bevel_button_pressed(p["accent_warm"], p["accent_warm_dark"], radius, 18, 12))
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)


func style_danger_button(btn: Button, radius: int = 20) -> void:
	var p := palette()
	if font_bold != null:
		btn.add_theme_font_override("font", font_bold)
	btn.add_theme_stylebox_override("normal", make_bevel_button(p["danger"], p["danger_dark"], radius, 14, 10))
	btn.add_theme_stylebox_override("hover", make_bevel_button(p["danger"].lightened(0.06), p["danger_dark"], radius, 14, 10))
	btn.add_theme_stylebox_override("pressed", make_bevel_button_pressed(p["danger"], p["danger_dark"], radius, 14, 10))
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)


func style_circle_medallion(btn: Button, bg: Color, bevel: Color, diameter: int = 64) -> void:
	btn.custom_minimum_size = Vector2(diameter, diameter)
	var r := diameter / 2
	btn.add_theme_constant_override("icon_max_width", diameter - 22)
	btn.add_theme_stylebox_override("normal", make_bevel_button(bg, bevel, r, 10, 10))
	btn.add_theme_stylebox_override("hover", make_bevel_button(bg.lightened(0.06), bevel, r, 10, 10))
	btn.add_theme_stylebox_override("pressed", make_bevel_button_pressed(bg, bevel, r, 10, 10))
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true


func make_justified_rich_text(text_content: String, font_size: int = 19) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_regular != null:
		rtl.add_theme_font_override("normal_font", font_regular)
	if font_bold != null:
		rtl.add_theme_font_override("bold_font", font_bold)
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_color_override("default_color", palette()["text_primary"])
	rtl.text = "[p align=fill]%s[/p]" % text_content
	return rtl
