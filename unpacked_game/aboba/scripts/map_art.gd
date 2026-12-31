extends RefCounted
## Общее оформление карты: берега, украшения клеток, море. Только внешний вид.

const PATH := "res://assets/kaykit/%s.gltf"
const SEA_LEVEL := -0.22
# Соседи по кругу против часовой стрелки: В, СВ, СЗ, З, ЮЗ, ЮВ.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]
# Модель берега по числу водных сторон: имя и сторона, с которой вода начинается в самой модели.
const COASTS: Array = [["A", 5], ["B", 4], ["C", 4], ["D", 4]]


static func position(q: int, r: int) -> Vector3:
	return Vector3(2.0 * (float(q) + float(r) * 0.5), 0.0, sqrt(3.0) * float(r))


static func spawn(parent: Node3D, model: String, spot: Vector3, turns: int = 0, size: float = 1.0) -> Node3D:
	var scene := load(PATH % model) as PackedScene
	if scene == null:
		push_warning("Не удалось загрузить модель: " + model)
		return null
	var node := scene.instantiate() as Node3D
	node.position = spot
	node.rotation.y = turns * PI / 3.0
	node.scale = Vector3.ONE * size
	parent.add_child(node)
	return node


## land: словарь всех клеток суши (ключ Vector2i). Всё остальное считается морем.
static func spawn_ground(parent: Node3D, cell: Vector2i, land: Dictionary) -> void:
	var best_start := 0
	var best_length := 0
	for start in 6:
		var length := 0
		while length < 6 and not land.has(cell + DIRECTIONS[(start + length) % 6]):
			length += 1
		if length > best_length:
			best_length = length
			best_start = start
	var spot := position(cell.x, cell.y)
	if best_length == 0:
		spawn(parent, "hex_grass", spot)
		return
	var coast: Array = COASTS[mini(best_length, 4) - 1]
	spawn(parent, "hex_coast_%s_waterless" % coast[0], spot, posmod(best_start - int(coast[1]), 6))


## Украшение клетки. Вариант зависит только от клетки и сида, поэтому карта повторяема.
static func decorate(parent: Node3D, cell: Vector2i, kind: String, seed_value: int) -> void:
	var variant := absi(hash(Vector3i(cell.x, cell.y, seed_value)))
	var spot := position(cell.x, cell.y)
	var names: Array[String] = []
	match kind:
		"mountain":
			names = ["mountain_A_grass_trees", "mountain_B_grass_trees", "mountain_C_grass_trees", "mountain_A_grass", "mountain_B_grass", "mountain_C_grass"]
		"hill":
			names = ["hills_A_trees", "hills_B_trees", "hills_C_trees", "hills_A", "hills_B"]
		"forest":
			names = ["trees_A_large", "trees_B_large", "trees_A_medium", "trees_B_medium"]
		"plain":
			# Большинство равнин пустые, чтобы на карте было где отдохнуть глазу.
			if variant % 6 != 0:
				return
			names = ["rock_single_A", "rock_single_C", "tree_single_A", "tree_single_B", "trees_A_small", "trees_B_small"]
	if names.is_empty():
		return
	spawn(parent, names[variant % names.size()], spot, (variant >> 4) % 6)


static func add_sea(parent: Node3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float wave = (sin(dot(world.xz, vec2(0.9, 0.4)) + TIME * 0.8)
		+ sin(dot(world.xz, vec2(-0.5, 1.3)) - TIME * 0.6)
		+ sin(dot(world.xz, vec2(1.7, -1.1)) + TIME * 1.1)) / 3.0;
	float far = smoothstep(18.0, 46.0, length(world.xz));
	vec3 water = mix(vec3(0.03, 0.13, 0.19), vec3(0.06, 0.22, 0.29), wave * 0.5 + 0.5);
	ALBEDO = mix(water + smoothstep(0.6, 0.95, wave) * 0.035, vec3(0.012, 0.03, 0.05), far);
	ROUGHNESS = 0.7;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(220.0, 220.0)
	var sea := MeshInstance3D.new()
	sea.mesh = mesh
	sea.material_override = material
	sea.position.y = SEA_LEVEL
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sea)


## Тонкие контуры морских клеток, чтобы сетка читалась и на воде.
static func add_water_grid(parent: Node3D, cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		return
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for cell in cells:
		var center := position(cell.x, cell.y) + Vector3(0.0, SEA_LEVEL + 0.015, 0.0)
		for i in 6:
			for corner in [i, i + 1]:
				var angle := deg_to_rad(30.0 + 60.0 * corner)
				mesh.surface_add_vertex(center + Vector3(cos(angle), 0.0, sin(angle)) * (2.0 / sqrt(3.0)) * 0.97)
	mesh.surface_end()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.88, 0.95, 0.13)
	var lines := MeshInstance3D.new()
	lines.mesh = mesh
	lines.material_override = material
	parent.add_child(lines)
