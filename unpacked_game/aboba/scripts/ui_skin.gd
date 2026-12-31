extends RefCounted
class_name UISkin

const ROOT := "res://Classic Dark Fantasy RPG UI Kit/"
const GOLD := Color("deba6a")
const BRIGHT := Color("fae096")
const PALE := Color("ece4d4")
const MUTED := Color("a89f8e")
const DARK := Color("121014")
const BODY_FONT := "res://fonts/Alegreya-Variable.ttf"
const TITLE_FONT := "res://fonts/AlegreyaSC-Bold.ttf"

static var _theme: Theme

static func body_font() -> Font:
	return load(BODY_FONT)

static func title_font() -> Font:
	return load(TITLE_FONT)

# Тема кита, в которой все шрифты заменены на Alegreya: в ней есть русские буквы.
static func _game_theme() -> Theme:
	if _theme == null:
		_theme = (load(ROOT + "godot_theme/classic_rpg_theme.tres") as Theme).duplicate()
		_theme.default_font = body_font()
		for type in _theme.get_font_type_list():
			for item in _theme.get_font_list(type):
				_theme.set_font(item, type, body_font())
	return _theme

static func apply_fonts(control: Control) -> void:
	control.theme = _game_theme()

static func label(value: String, size: int = 18, color: Color = PALE, heading: bool = false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_font_override("font", title_font() if heading else body_font())
	return item

static func textured_style(path: String, margin: float = 20.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(path)
	style.texture_margin_left = margin
	style.texture_margin_right = margin
	style.texture_margin_top = margin
	style.texture_margin_bottom = margin
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

## Ровная заливка без рамки; bar рисует цветную полосу слева.
static func flat_style(fill: Color, bar: int = 0, bar_color: Color = GOLD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_width_left = bar
	style.border_color = bar_color
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

static func panel(alpha: float = 0.86) -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", flat_style(Color(DARK, alpha)))
	return result

## Обычная кнопка это строка списка, primary залита латунью.
static func button(value: String, primary: bool = false) -> Button:
	var result := Button.new()
	result.text = value
	result.alignment = HORIZONTAL_ALIGNMENT_CENTER if primary else HORIZONTAL_ALIGNMENT_LEFT
	result.custom_minimum_size = Vector2(220, 46)
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_override("font", title_font())
	result.add_theme_font_size_override("font_size", 22)
	var text_color := DARK if primary else PALE
	var active_color := DARK if primary else BRIGHT
	result.add_theme_color_override("font_color", text_color)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, active_color)
	result.add_theme_color_override("font_disabled_color", Color(MUTED, 0.45))
	var normal := flat_style(GOLD if primary else Color(DARK, 0.0), 0 if primary else 4, Color(GOLD, 0.0))
	var active := flat_style(BRIGHT if primary else Color(GOLD, 0.14), 0 if primary else 4, BRIGHT)
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("disabled", normal)
	result.add_theme_stylebox_override("hover", active)
	result.add_theme_stylebox_override("pressed", active)
	var focus := flat_style(Color(0, 0, 0, 0), 4, BRIGHT)
	focus.draw_center = false
	result.add_theme_stylebox_override("focus", focus)
	return result

## Затемнение у левого края под текст: вместо рамки.
static func side_shade(strength: float = 0.96, reach: float = 0.62) -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, reach * 0.55, reach])
	gradient.colors = PackedColorArray([Color(DARK, strength), Color(DARK, strength * 0.75), Color(DARK, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static func add_full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func add_backdrop(parent: Control, background_script: Script, dim_alpha: float = 0.52) -> SubViewport:
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	var scene_root := Node3D.new()
	scene_root.set_script(background_script)
	viewport.add_child(scene_root)
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.018, 0.026, dim_alpha)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(shade)
	return viewport
