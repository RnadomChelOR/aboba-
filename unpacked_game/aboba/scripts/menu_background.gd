extends Node3D
## Живой фон меню: маленький остров из гексов KayKit, камера медленно кружит.

const PATH := "res://assets/kaykit/%s.gltf"
const ART := preload("res://scripts/map_art.gd")
const RADIUS: int = 4
const ROTATION_SPEED: float = 0.04
# Что стоит на клетке (q, r).
const DECORATIONS: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "building_castle_blue",
	Vector2i(2, -1): "building_windmill_blue",
	Vector2i(-1, 2): "building_church_blue",
	Vector2i(1, 1): "building_tower_A_blue",
	Vector2i(-2, 0): "mountain_A_grass_trees",
	Vector2i(-1, -2): "mountain_B_grass",
	Vector2i(-2, 1): "trees_A_large",
	Vector2i(1, -2): "trees_B_medium",
	Vector2i(3, -1): "trees_A_large",
	Vector2i(-3, 2): "hills_A_trees",
	Vector2i(0, -2): "hills_A_trees",
	Vector2i(2, 0): "trees_B_medium",
	Vector2i(4, -3): "mountain_B_grass",
	Vector2i(4, -2): "mountain_A_grass_trees",
	Vector2i(-4, 1): "trees_A_large",
	Vector2i(-3, -1): "trees_B_medium",
	Vector2i(1, 3): "hills_A_trees",
	Vector2i(-2, 4): "trees_A_large",
	Vector2i(3, 1): "trees_B_medium",
	Vector2i(1, -4): "mountain_A_grass_trees",
}

var _pivot: Node3D
var _clouds: Array[Node3D] = []


func _ready() -> void:
	_build_island()
	_add_camera()
	_add_light()
	_add_clouds()
	_add_sea()
	_add_neighbours()


func _process(delta: float) -> void:
	_pivot.rotate_y(ROTATION_SPEED * delta)
	for cloud in _clouds:
		cloud.position.x = wrapf(cloud.position.x + 0.25 * delta, -14.0, 14.0)


func _build_island() -> void:
	var land: Dictionary = {}
	for q in range(-RADIUS, RADIUS + 1):
		for r in range(-RADIUS, RADIUS + 1):
			if maxi(absi(q), maxi(absi(r), absi(q + r))) <= RADIUS:
				land[Vector2i(q, r)] = true
	for cell: Vector2i in land:
		ART.spawn_ground(self, cell, land)
		if DECORATIONS.has(cell):
			_spawn(DECORATIONS[cell], ART.position(cell.x, cell.y))


func _spawn(model: String, spot: Vector3) -> Node3D:
	var scene: PackedScene = load(PATH % model)
	var node: Node3D = scene.instantiate()
	node.position = spot
	add_child(node)
	return node


func _add_camera() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 15.0, 18.0)
	camera.rotation_degrees = Vector3(-39.0, 0.0, 0.0)
	camera.fov = 40.0
	# Сдвигаем остров вправо, чтобы его не закрывало меню.
	camera.h_offset = -4.0
	_pivot.add_child(camera)
	camera.current = true


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_color = Color("f3d9b2")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	add_child(sun)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("17232b")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("87938e")
	environment.ambient_light_energy = 0.30
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 0.78
	environment.fog_enabled = true
	environment.fog_light_color = Color("89948e")
	environment.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_clouds() -> void:
	for spot: Vector3 in [Vector3(-9.0, 4.5, -5.0), Vector3(3.0, 5.0, -8.0), Vector3(10.0, 4.0, 3.0)]:
		_clouds.append(_spawn("cloud_big", spot))


func _add_sea() -> void:
	ART.add_sea(self)


# Соседние островки: намёк на другие фракции.
func _add_neighbours() -> void:
	var islands: Array[Array] = [
		[Vector3(-15.0, 0.0, -10.4), "mountain_A_grass_trees", "trees_A_large"],
		[Vector3(14.0, 0.0, -13.9), "building_tower_A_blue", "trees_B_medium"],
		[Vector3(17.0, 0.0, 6.9), "mountain_B_grass", "hills_A_trees"],
		[Vector3(-13.0, 0.0, 12.1), "building_windmill_blue", "trees_A_large"],
	]
	for island in islands:
		var center: Vector3 = island[0]
		var spots: Array[Vector3] = [center, center + Vector3(2.0, 0.0, 0.0), center + Vector3(1.0, 0.0, sqrt(3.0))]
		var cells: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]
		var land: Dictionary = {Vector2i.ZERO: true, Vector2i(1, 0): true, Vector2i(0, 1): true}
		var root := Node3D.new()
		root.position = center
		add_child(root)
		for cell in cells:
			ART.spawn_ground(root, cell, land)
		_spawn(island[1], spots[0])
		_spawn(island[2], spots[1])
