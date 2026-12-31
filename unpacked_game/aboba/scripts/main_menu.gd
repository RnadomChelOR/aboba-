extends Control

const UI := preload("res://scripts/ui_skin.gd")
const BACKGROUND_SCRIPT := preload("res://scripts/menu_background.gd")
const SETTINGS_MENU := preload("res://scenes/settings_menu.tscn")
const NEW_GAME_MENU := "res://scenes/new_game_menu.tscn"

var _menu_panel: Control
var _new_game_button: Button
var _settings_button: Button

func _ready() -> void:
	UI.apply_fonts(self)
	var viewport := UI.add_backdrop(self, BACKGROUND_SCRIPT, 0.0)
	var camera := viewport.get_camera_3d()
	camera.h_offset = -4.5
	add_child(UI.side_shade())
	_build_menu()
	_new_game_button.grab_focus()

func _build_menu() -> void:
	_menu_panel = MarginContainer.new()
	_menu_panel.anchor_left = 0.06
	_menu_panel.anchor_top = 0.08
	_menu_panel.anchor_right = 0.44
	_menu_panel.anchor_bottom = 0.92
	add_child(_menu_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_menu_panel.add_child(column)

	var title := UI.label("Vibe Coding\nSimulator 4X", 68, UI.PALE, true)
	title.add_theme_font_override("font", load("res://fonts/AlegreyaSC-ExtraBold.ttf"))
	title.add_theme_constant_override("line_spacing", -16)
	column.add_child(title)
	column.add_child(UI.label("feat. Aboba", 26, UI.GOLD))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	_new_game_button = _item(column, "Новая партия")
	_new_game_button.pressed.connect(_start_new_game)
	for caption in ["Продолжить", "Загрузить игру"]:
		var locked := _item(column, caption)
		locked.disabled = true
		locked.focus_mode = Control.FOCUS_NONE
		locked.tooltip_text = "Сохранений пока нет"
	_settings_button = _item(column, "Настройки")
	_settings_button.pressed.connect(_open_settings)
	_item(column, "Выход").pressed.connect(get_tree().quit)

func _item(column: VBoxContainer, caption: String) -> Button:
	var item := UI.button(caption)
	item.add_theme_font_size_override("font_size", 28)
	item.custom_minimum_size = Vector2(320, 52)
	item.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(item)
	return item

func _start_new_game() -> void:
	get_tree().change_scene_to_file(NEW_GAME_MENU)

func _open_settings() -> void:
	_menu_panel.hide()
	var submenu: Control = SETTINGS_MENU.instantiate()
	add_child(submenu)
	submenu.closed.connect(_on_settings_closed)

func _on_settings_closed() -> void:
	_menu_panel.show()
	_settings_button.grab_focus()
