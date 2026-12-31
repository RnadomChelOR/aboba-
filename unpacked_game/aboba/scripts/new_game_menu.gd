extends Control

const UI := preload("res://scripts/ui_skin.gd")
const BACKGROUND_SCRIPT := preload("res://scripts/menu_background.gd")
const MAP_SETUP_SCENE := "res://scenes/map_setup_menu.tscn"
const EMBLEM_ROOT := "res://assets/emblems/%s.svg"

var _selected_id: String = "reich"
var _cards: Array[Button] = []
var _detail_panel: MarginContainer
var _next_button: Button

func _ready() -> void:
	UI.apply_fonts(self)
	UI.add_backdrop(self, BACKGROUND_SCRIPT, 0.55)
	add_child(UI.side_shade(0.95, 0.95))
	var saved := FactionData.find(GameState.faction_id)
	if not saved.is_empty():
		_selected_id = str(saved["id"])
	_build_screen()
	_refresh_selection()

func _build_screen() -> void:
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
	page.add_child(UI.label("Выбор державы", 44, UI.PALE, true))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 56)
	page.add_child(body)

	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(360, 0)
	list.add_theme_constant_override("separation", 6)
	body.add_child(list)
	for faction in FactionData.FACTIONS:
		var card := UI.button(str(faction["name"]))
		card.custom_minimum_size = Vector2(360, 72)
		card.icon = load(EMBLEM_ROOT % str(faction["emblem"]))
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 48)
		card.add_theme_constant_override("h_separation", 16)
		card.pressed.connect(_select_faction.bind(str(faction["id"])))
		list.add_child(card)
		_cards.append(card)

	_detail_panel = MarginContainer.new()
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_detail_panel)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	page.add_child(footer)
	var back := UI.button("Назад")
	back.custom_minimum_size = Vector2(160, 52)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	footer.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_next_button = UI.button("Дальше: карта", true)
	_next_button.custom_minimum_size = Vector2(280, 52)
	_next_button.pressed.connect(_continue_to_map_setup)
	footer.add_child(_next_button)

func _select_faction(faction_id: String) -> void:
	if FactionData.find(faction_id).is_empty():
		return
	_selected_id = faction_id
	_refresh_selection()

func _refresh_selection() -> void:
	for index in range(_cards.size()):
		var faction: Dictionary = FactionData.FACTIONS[index]
		var selected := str(faction["id"]) == _selected_id
		var fill := Color(UI.GOLD, 0.16) if selected else Color(UI.DARK, 0.0)
		_cards[index].add_theme_stylebox_override("normal", UI.flat_style(fill, 4, UI.BRIGHT if selected else Color(UI.GOLD, 0.0)))
		_cards[index].add_theme_color_override("font_color", UI.BRIGHT if selected else UI.PALE)

	var faction := FactionData.find(_selected_id)
	if faction.is_empty():
		faction = FactionData.default_faction()
		_selected_id = str(faction["id"])
	for old_child in _detail_panel.get_children():
		_detail_panel.remove_child(old_child)
		old_child.queue_free()
	_detail_panel.add_child(_make_detail_content(faction))

func _make_detail_content(faction: Dictionary) -> Control:
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 10)
	var crest := TextureRect.new()
	crest.texture = load(EMBLEM_ROOT % str(faction["emblem"]))
	crest.custom_minimum_size = Vector2(130, 130)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	details.add_child(crest)
	details.add_child(UI.label(str(faction["name"]), 40, UI.BRIGHT, true))
	var subtitle := str(faction["style"])
	if str(faction["leader"]) not in ["Правитель не указан", "Не определён"]:
		subtitle += ". Правитель: " + str(faction["leader"])
	details.add_child(_wrapped(subtitle, 18, UI.MUTED))
	details.add_child(_wrapped(str(faction["info"]), 21, UI.PALE))
	for feature in faction["features"]:
		details.add_child(_wrapped("—  " + str(feature), 18, UI.PALE))
	details.add_child(_wrapped("Свой ресурс: " + str(faction["resource"]), 18, UI.GOLD))
	return details

func _wrapped(value: String, size: int, color: Color) -> Label:
	var item := UI.label(value, size, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.custom_minimum_size.x = 620
	item.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return item

func _continue_to_map_setup() -> void:
	GameState.start_new_game(false, [_selected_id])
	get_tree().change_scene_to_file(MAP_SETUP_SCENE)
