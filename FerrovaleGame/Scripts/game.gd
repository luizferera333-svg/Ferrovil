extends Node3D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")
const MACHINE_SCRIPT = preload("res://Scripts/machine.gd")
const UI_SCRIPT = preload("res://Scripts/game_ui.gd")

var player: CharacterBody3D
var ui
var inventory := {"Ferro": 0, "Cobre": 0, "Pedra": 0}
var machines: Array[Node3D] = []
var world_time := 0.0

func _ready() -> void:
	_build_world()
	_build_player()
	_build_factory()
	_build_ui()

func _process(delta: float) -> void:
	world_time += delta
	for machine in machines:
		if is_instance_valid(machine):
			machine.process_machine(delta, self)

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.48, 0.55, 0.62)
	e.ambient_light_energy = 0.65
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	var ground := _box("Terreno", Vector3(0, -0.6, 0), Vector3(180, 1, 180), Color(0.20, 0.25, 0.18))
	ground.set_meta("ground", true)
	for i in range(42):
		var x := randf_range(-75, 75)
		var z := randf_range(-75, 75)
		if Vector2(x, z).length() > 18:
			_tree(Vector3(x, 0, z))
	for i in range(18):
		var p := Vector3(randf_range(-65, 65), 0, randf_range(-65, 65))
		_rock(p, randf_range(1.2, 2.8))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 2, 8)
	add_child(player)

func _build_factory() -> void:
	_machine("Extratora de minério", Vector3(0, 0, -10), Color(0.82, 0.42, 0.12), "Ferro")
	_machine("Fundição industrial", Vector3(9, 0, -10), Color(0.34, 0.42, 0.49), "Lingote")
	_machine("Montadora", Vector3(18, 0, -10), Color(0.16, 0.48, 0.62), "Peça")
	_conveyor(Vector3(4.5, 0.65, -10), 9.0)
	_conveyor(Vector3(13.5, 0.65, -10), 9.0)
	_box("Plataforma industrial", Vector3(9, -0.05, -10), Vector3(30, 0.2, 12), Color(0.16, 0.18, 0.20))

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.set_script(UI_SCRIPT)
	add_child(ui)
	ui.setup(self, player)

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	add_child(body)
	return mesh

func _tree(pos: Vector3) -> void:
	var trunk := _box("Tronco", pos + Vector3(0, 1.3, 0), Vector3(0.65, 2.6, 0.65), Color(0.25, 0.14, 0.08))
	var crown := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 2.0
	m.height = 4.0
	crown.mesh = m
	crown.position = pos + Vector3(0, 4, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.28, 0.13)
	crown.material_override = mat
	add_child(crown)

func _rock(pos: Vector3, radius: float) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.5
	rock.mesh = mesh
	rock.position = pos + Vector3(0, radius * 0.45, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.30, 0.29)
	rock.material_override = mat
	add_child(rock)

func _machine(label: String, pos: Vector3, color: Color, output: String) -> void:
	var m := Node3D.new()
	m.set_script(MACHINE_SCRIPT)
	m.machine_name = label
	m.output_resource = output
	m.position = pos
	add_child(m)
	m.build(color)
	machines.append(m)

func _conveyor(pos: Vector3, length: float) -> void:
	var belt := _box("Esteira transportadora", pos, Vector3(length, 0.35, 1.8), Color(0.08, 0.09, 0.10))
	for i in range(9):
		var roller := _box("Rolo", pos + Vector3(-length * 0.45 + i * length / 8.0, 0.23, 0), Vector3(0.22, 0.18, 2.0), Color(0.42, 0.44, 0.45))
		roller.rotation_degrees.z = 0
