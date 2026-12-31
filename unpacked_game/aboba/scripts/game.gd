extends Control

const UI := preload("res://scripts/ui_skin.gd")
const RULES := preload("res://scripts/world_rules.gd")
const ART := preload("res://scripts/map_art.gd")
const MODEL_PATH := "res://assets/kaykit/%s.gltf"

func _faction_data() -> Dictionary:
	var faction := FactionData.find(GameState.faction_id)
	return faction if not faction.is_empty() else FactionData.default_faction()

func _faction_emblem_path() -> String:
	return "res://assets/emblems/%s.svg" % str(_faction_data().get("emblem", "reich"))

var _world_root: Node3D
var _camera: Camera3D
var _camera_distance: float = 32.0
var _camera_target: Vector3 = Vector3.ZERO
var _dragging: bool = false
var _last_mouse := Vector2.ZERO

func _ready() -> void:
	UI.apply_fonts(self)
	_build_viewport()
	_build_world()
	_build_hud()

func _build_viewport() -> void:
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_world_root = Node3D.new()
	viewport.add_child(_world_root)

func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("0f1a22")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a5ad9b")
	environment.ambient_light_energy = 0.34
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 0.92
	environment.fog_enabled = true
	environment.fog_light_color = Color("a4aa9c")
	environment.fog_density = 0.0015
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_world_root.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_world_root.add_child(sun)

	ART.add_sea(_world_root)

	var radius := GameState.map_radius()
	var water_cutoff := RULES.water_cutoff(radius, GameState.map_seed, GameState.water_index)
	var kinds: Dictionary = {}
	var land: Dictionary = {}
	var water: Array[Vector2i] = []
	for q in range(-radius, radius + 1):
		for r in range(-radius, radius + 1):
			if RULES.hex_distance(q, r) > radius:
				continue
			var cell := Vector2i(q, r)
			var kind := RULES.tile_kind(q, r, GameState.map_seed, water_cutoff)
			if kind == "water":
				water.append(cell)
			else:
				kinds[cell] = kind
				land[cell] = true
	ART.add_water_grid(_world_root, water)
	var capital_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1)]
	for cell: Vector2i in land:
		ART.spawn_ground(_world_root, cell, land)
		if cell not in capital_cells:
			ART.decorate(_world_root, cell, kinds[cell], GameState.map_seed)

	_build_capital()
	_add_camera(radius)

func _hex_position(q: int, r: int) -> Vector3:
	return Vector3(2.0 * (float(q) + float(r) * 0.5), 0.0, 1.732 * float(r))

func _spawn_model(model_name: String, position: Vector3, scale_value: float = 1.0) -> Node3D:
	var packed := load(MODEL_PATH % model_name) as PackedScene
	if packed == null:
		push_warning("Не удалось загрузить модель: " + model_name)
		return null
	var instance := packed.instantiate() as Node3D
	if instance == null:
		push_warning("Файл модели не содержит Node3D: " + model_name)
		return null
	instance.position = position
	instance.scale = Vector3.ONE * scale_value
	_world_root.add_child(instance)
	return instance

func _build_capital() -> void:
	# One faction and one capital only. There are deliberately no units on the map.
	_spawn_model("building_castle_blue", Vector3(0.0, 0.02, 0.0), 1.0)
	_spawn_model("building_church_blue", _hex_position(1, 0) + Vector3(0.0, 0.02, 0.0), 0.93)
	_spawn_model("building_tower_A_blue", _hex_position(0, 1) + Vector3(0.0, 0.02, 0.0), 1.0)
	_spawn_model("building_windmill_blue", _hex_position(-1, 1) + Vector3(0.0, 0.02, 0.0), 1.0)

	# Warm settlement lights add depth without introducing extra combat units or assets.
	for light_position in [Vector3(0.0, 2.2, 0.0), _hex_position(1, 0) + Vector3(0.0, 1.8, 0.0), _hex_position(0, 1) + Vector3(0.0, 1.6, 0.0)]:
		var lantern_glow := OmniLight3D.new()
		lantern_glow.position = light_position
		lantern_glow.light_color = Color("ffd29a")
		lantern_glow.light_energy = 0.65
		lantern_glow.omni_range = 5.5
		lantern_glow.shadow_enabled = false
		_world_root.add_child(lantern_glow)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.06
	ring_mesh.outer_radius = 1.12
	ring_mesh.rings = 4
	ring_mesh.ring_segments = 48
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(str(_faction_data().get("accent", "c59a52")))
	ring_material.metallic = 0.45
	ring_material.roughness = 0.3
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_material
	ring.position = Vector3(0.0, 0.045, 0.0)
	_world_root.add_child(ring)

	var city_label := Label3D.new()
	city_label.text = str(_faction_data().get("capital", "Столица"))
	city_label.font = UI.title_font()
	city_label.position = Vector3(0.0, 5.4, 0.0)
	city_label.font_size = 64
	city_label.pixel_size = 0.009
	city_label.modulate = Color("f0d398")
	city_label.outline_size = 14
	city_label.outline_modulate = Color("181611")
	city_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	city_label.no_depth_test = true
	_world_root.add_child(city_label)

func _add_camera(radius: int) -> void:
	_camera = Camera3D.new()
	_camera.fov = 39.0
	_camera_distance = 9.0 + float(radius) * 3.15
	_world_root.add_child(_camera)
	_update_camera()
	_camera.current = true

func _update_camera() -> void:
	if _camera == null:
		return
	_camera.position = _camera_target + Vector3(0.0, _camera_distance * 0.61, _camera_distance * 0.83)
	_camera.look_at(_camera_target, Vector3.UP)

func _build_hud() -> void:
	var top := UI.panel(0.9)
	top.anchor_right = 1.0
	add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 30)
	top.add_child(top_row)
	var emblem := TextureRect.new()
	emblem.texture = load(_faction_emblem_path())
	emblem.custom_minimum_size = Vector2(40, 44)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_row.add_child(emblem)
	var faction_name := UI.label(str(_faction_data().get("name", "Фракция")), 24, UI.BRIGHT, true)
	top_row.add_child(faction_name)
	for caption in ["Золото", "Наука", "Производство", "Влияние"]:
		top_row.add_child(_resource_block(caption, "—"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	top_row.add_child(_resource_block("Ход", "1"))
	var menu_button := UI.button("Меню")
	menu_button.custom_minimum_size = Vector2(100, 40)
	menu_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	top_row.add_child(menu_button)

	var mini_panel := UI.panel(0.82)
	mini_panel.anchor_left = 0.8
	mini_panel.anchor_top = 0.72
	mini_panel.anchor_right = 0.99
	mini_panel.anchor_bottom = 0.98
	add_child(mini_panel)
	var mini_map := Control.new()
	mini_map.set_script(preload("res://scripts/map_preview.gd"))
	mini_map.call("set_config", GameState.map_radius(), GameState.water_index, GameState.map_seed)
	mini_panel.add_child(mini_map)

	var hint := UI.label("Колесо: масштаб. Зажатая левая кнопка: сдвиг.", 16, Color(UI.PALE, 0.7))
	hint.anchor_left = 0.015
	hint.anchor_top = 0.95
	hint.anchor_right = 0.6
	hint.anchor_bottom = 0.99
	add_child(hint)

func _resource_block(caption: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := UI.label(caption, 18, UI.MUTED)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	var value_label := UI.label(value, 22, UI.PALE, true)
	value_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value_label)
	return row

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_button.pressed:
			_camera_distance = maxf(15.0, _camera_distance - 2.0)
			_update_camera()
		elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_button.pressed:
			_camera_distance = minf(75.0, _camera_distance + 2.0)
			_update_camera()
		elif mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse_button.pressed
			_last_mouse = mouse_button.position
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		var scale_value := _camera_distance * 0.0018
		_camera_target.x -= motion.relative.x * scale_value
		_camera_target.z -= motion.relative.y * scale_value
		_update_camera()
