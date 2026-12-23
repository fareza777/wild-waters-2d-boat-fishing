extends Node
## ThemeManager — Standar F7 Developer Light Mode default with persisted
## Light / Dark / High-Contrast Nature palettes and clean readable typography.

signal theme_changed(theme_id: String)

const PALETTES := {
	"light": {
		"name": "Daylight Paper (Default)",
		"bg_card": Color("#F8FBF8"),
		"bg_card_alt": Color("#EDF4F0"),
		"bg_overlay": Color(0.08, 0.14, 0.16, 0.42),
		"border": Color("#C5D9D1"),
		"accent": Color("#1C7C72"),
		"accent_hover": Color("#16645C"),
		"accent_warm": Color("#C97B2B"),
		"danger": Color("#C2403C"),
		"text_primary": Color("#1B2A2F"),
		"text_secondary": Color("#4A6168"),
		"text_on_accent": Color("#FFFFFF"),
		"hud_pill": Color(0.97, 0.99, 0.97, 0.92),
	},
	"dark": {
		"name": "Twilight Harbor (Dark)",
		"bg_card": Color("#16232B"),
		"bg_card_alt": Color("#1E303B"),
		"bg_overlay": Color(0.02, 0.05, 0.08, 0.65),
		"border": Color("#304B59"),
		"accent": Color("#32B3A4"),
		"accent_hover": Color("#3EC9B9"),
		"accent_warm": Color("#E89F46"),
		"danger": Color("#E05A55"),
		"text_primary": Color("#EDF6F8"),
		"text_secondary": Color("#A6C0C9"),
		"text_on_accent": Color("#0B1A1E"),
		"hud_pill": Color(0.09, 0.15, 0.19, 0.90),
	},
	"nature": {
		"name": "High-Contrast Field Guide",
		"bg_card": Color("#FFFDF5"),
		"bg_card_alt": Color("#F2EBD9"),
		"bg_overlay": Color(0.05, 0.08, 0.05, 0.55),
		"border": Color("#5C6B54"),
		"accent": Color("#1A5E3A"),
		"accent_hover": Color("#13472B"),
		"accent_warm": Color("#9E530B"),
		"danger": Color("#A61C1C"),
		"text_primary": Color("#121A14"),
		"text_secondary": Color("#2E3D32"),
		"text_on_accent": Color("#FFFFFF"),
		"hud_pill": Color(1.0, 0.99, 0.95, 0.96),
	}
}

var current_theme_id: String = "light"
var active_theme: Theme


func _ready() -> void:
	current_theme_id = String(SaveManager.get_setting("theme", "light"))
	if not PALETTES.has(current_theme_id):
		current_theme_id = "light"
	active_theme = _build_theme(current_theme_id)


func set_theme_mode(theme_id: String) -> void:
	if not PALETTES.has(theme_id):
		return
	current_theme_id = theme_id
	SaveManager.set_setting("theme", theme_id)
	active_theme = _build_theme(theme_id)
	theme_changed.emit(theme_id)


func palette() -> Dictionary:
	return PALETTES.get(current_theme_id, PALETTES["light"])


func make_panel_style(bg_color: Color, border_color: Color, radius: int = 14, pad: int = 14, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.12)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


func make_button_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_theme(theme_id: String) -> Theme:
	var p: Dictionary = PALETTES[theme_id]
	var t := Theme.new()
	t.default_font_size = 16

	# PanelContainer
	t.set_stylebox("panel", "PanelContainer", make_panel_style(p["bg_card"], p["border"], 14, 14, 2))
	t.set_stylebox("panel", "Panel", make_panel_style(p["bg_card"], p["border"], 14, 12, 2))

	# Labels & RichTextLabel
	t.set_color("font_color", "Label", p["text_primary"])
	t.set_color("default_color", "RichTextLabel", p["text_primary"])

	# Buttons (Primary / Default clean card button)
	t.set_stylebox("normal", "Button", make_button_style(p["bg_card_alt"], p["border"], 10))
	t.set_stylebox("hover", "Button", make_button_style(p["bg_card_alt"].lerp(p["accent"], 0.14), p["accent"], 10))
	t.set_stylebox("pressed", "Button", make_button_style(p["accent"], p["accent"], 10))
	t.set_stylebox("disabled", "Button", make_button_style(p["bg_card_alt"].darkened(0.08), p["border"], 10))
	t.set_color("font_color", "Button", p["text_primary"])
	t.set_color("font_hover_color", "Button", p["text_primary"])
	t.set_color("font_pressed_color", "Button", p["text_on_accent"])
	t.set_color("font_disabled_color", "Button", p["text_secondary"])

	# ProgressBar
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = p["bg_card_alt"]
	pb_bg.border_color = p["border"]
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(8)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = p["accent"]
	pb_fill.set_corner_radius_all(7)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	# TabContainer / CheckButton / HSlider
	t.set_color("font_color", "CheckButton", p["text_primary"])
	t.set_color("font_color", "CheckBox", p["text_primary"])

	return t


func style_primary_button(btn: Button) -> void:
	var p := palette()
	btn.add_theme_stylebox_override("normal", make_button_style(p["accent"], p["accent"], 11))
	btn.add_theme_stylebox_override("hover", make_button_style(p["accent_hover"], p["accent_hover"], 11))
	btn.add_theme_stylebox_override("pressed", make_button_style(p["accent_hover"].darkened(0.1), p["accent_hover"], 11))
	btn.add_theme_color_override("font_color", p["text_on_accent"])
	btn.add_theme_color_override("font_hover_color", p["text_on_accent"])
	btn.add_theme_color_override("font_pressed_color", p["text_on_accent"])


func style_warm_button(btn: Button) -> void:
	var p := palette()
	btn.add_theme_stylebox_override("normal", make_button_style(p["accent_warm"], p["accent_warm"], 11))
	btn.add_theme_stylebox_override("hover", make_button_style(p["accent_warm"].darkened(0.1), p["accent_warm"], 11))
	btn.add_theme_stylebox_override("pressed", make_button_style(p["accent_warm"].darkened(0.2), p["accent_warm"], 11))
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)


func make_justified_rich_text(text_content: String, font_size: int = 15) -> RichTextLabel:
	## Standar F7 Developer: Justified narrative paragraphs for comfortable readability.
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_color_override("default_color", palette()["text_primary"])
	rtl.text = "[p align=fill]%s[/p]" % text_content
	return rtl
