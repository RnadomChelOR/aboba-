extends Control

const UI := preload("res://scripts/ui_skin.gd")
const BACKGROUND_SCRIPT := preload("res://scripts/menu_background.gd")
const PREVIEW_SCRIPT := preload("res://scripts/map_preview.gd")

var _size_option: OptionButton
var _water_option: OptionButton
var _seed_input: LineEdit
var _preview: Control
var _count_label: Label

func _ready() -> void:
	UI.apply_fonts(self)
	UI.add_backdrop(self, BACKGROUND_SCRIPT, 0.72)
	_build_screen()
	_update_preview()

func _build_screen() -> void:
	add_child(UI.side_shade(0.96, 0.75))
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 64)
	outer.add_theme_constant_override("margin_right", 64)
	outer.add_theme_constant_override("margin_top", 36)
	outer.add_theme_constant_override("margin_bottom", 36)
	add_child(outer)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	outer.add_child(page)
	page.add_child(UI.label("Новый мир", 44, UI.PALE, true))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 40)
	page.add_child(body)

	var options := VBoxContainer.new()
	options.custom_minimum_size = Vector2(380, 0)
	options.add_theme_constant_override("separation", 10)
	body.add_child(options)
	options.add_child(_field_label("Размер"))
	_size_option = _option(["Маленький · 37 гексов", "Стандартный · 91 гекс", "Большой · 169 гексов"], GameState.map_size_index)
	options.add_child(_size_option)
	_size_option.item_selected.connect(_on_options_changed)
	options.add_child(_field_label("Море"))
	_water_option = _option(["Мало · 20%", "Обычно · 30%", "Много · 40%"], GameState.water_index)
	options.add_child(_water_option)
	_water_option.item_selected.connect(_on_options_changed)
	options.add_child(_field_label("Сид"))
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	_seed_input = LineEdit.new()
	_seed_input.text = str(GameState.map_seed)
	_seed_input.placeholder_text = "Например: 48271"
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_input.add_theme_stylebox_override("normal", UI.flat_style(Color(UI.PALE, 0.07)))
	_seed_input.add_theme_stylebox_override("focus", UI.flat_style(Color(UI.PALE, 0.12), 4))
	seed_row.add_child(_seed_input)
	var random_button := UI.button("Другой")
	random_button.custom_minimum_size = Vector2(120, 44)
	random_button.pressed.connect(_randomize_seed)
	seed_row.add_child(random_button)
	options.add_child(seed_row)
	_seed_input.text_changed.connect(_on_seed_changed)
	_count_label = UI.label("", 17, UI.MUTED)
	options.add_child(_count_label)

	_preview = Control.new()
	_preview.set_script(PREVIEW_SCRIPT)
	_preview.custom_minimum_size = Vector2(450, 330)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_preview)

	var footer := HBoxContainer.new()
	page.add_child(footer)
	var back := UI.button("Назад")
	back.custom_minimum_size = Vector2(160, 52)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/new_game_menu.tscn"))
	footer.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var start := UI.button("Создать мир", true)
	start.custom_minimum_size = Vector2(280, 52)
	start.pressed.connect(_create_world)
	footer.add_child(start)

func _on_options_changed(_index: int) -> void:
	_update_preview()

func _on_seed_changed(_value: String) -> void:
	_update_preview()

func _randomize_seed() -> void:
	_seed_input.text = str(randi_range(10000, 9999999))
	_update_preview()

func _update_preview() -> void:
	if _preview == null or _size_option == null:
		return
	var seed_value := _parse_seed()
	_preview.call("set_config", GameState.MAP_RADII[_size_option.selected], _water_option.selected, seed_value)
	_count_label.text = "Столица отмечена золотой точкой."

func _parse_seed() -> int:
	var value := _seed_input.text.strip_edges()
	if value.is_valid_int():
		return int(value)
	return 48271

func _create_world() -> void:
	GameState.configure_map(_size_option.selected, _water_option.selected, _parse_seed())
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _option(items: Array[String], selected: int) -> OptionButton:
	var result := OptionButton.new()
	for item in items:
		result.add_item(item)
	result.select(clampi(selected, 0, items.size() - 1))
	result.custom_minimum_size.y = 44
	result.add_theme_font_size_override("font_size", 20)
	result.add_theme_font_override("font", UI.body_font())
	result.add_theme_stylebox_override("normal", UI.flat_style(Color(UI.PALE, 0.07)))
	result.add_theme_stylebox_override("hover", UI.flat_style(Color(UI.GOLD, 0.16), 4))
	result.add_theme_stylebox_override("pressed", UI.flat_style(Color(UI.GOLD, 0.16), 4))
	return result

func _field_label(value: String) -> Label:
	return UI.label(value, 22, UI.GOLD, true)
