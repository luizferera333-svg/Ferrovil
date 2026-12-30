extends Node3D

@export var belt_length := 9.0
@export var item_count := 5
@export var belt_speed := 1.35
@export var transfer_interval := 2.0

var source_machine: Node3D
var destination_machine: Node3D
var resource_name := "Lingote"
var transfer_clock := 0.0
var transferred_items := 0

var items: Array[MeshInstance3D] = []
var rollers: Array[MeshInstance3D] = []
var elapsed := 0.0

const BELT_DARK := Color(0.055, 0.065, 0.075)
const STEEL := Color(0.34, 0.39, 0.43)
const ORANGE := Color(0.95, 0.32, 0.055)

func _ready() -> void:
	_build_belt()

func _process(delta: float) -> void:
	elapsed += delta
	transfer_clock += delta
	var interval_multiplier: float = 1.0
	var game_root := get_parent()
	if game_root != null:
		var multiplier_value: Variant = game_root.get("conveyor_interval_multiplier")
		if multiplier_value is float or multiplier_value is int:
			interval_multiplier = maxf(float(multiplier_value), 0.05)
	if transfer_clock >= transfer_interval * interval_multiplier:
		transfer_clock = 0.0
		_transfer_one_item()
	for i in range(items.size()):
		var item := items[i]
		var travel := fposmod(elapsed * belt_speed + float(i) * belt_length / float(item_count), belt_length)
		item.position.x = -belt_length * 0.5 + travel
		item.rotation.y += delta * 0.8
	for roller in rollers:
		roller.rotate_object_local(Vector3.RIGHT, delta * belt_speed * 1.8)

func _transfer_one_item() -> void:
	if not is_instance_valid(source_machine) or not is_instance_valid(destination_machine):
		return
	if int(source_machine.output_buffer) <= 0:
		return
	source_machine.output_buffer -= 1
	destination_machine.input_buffer[resource_name] = int(destination_machine.input_buffer.get(resource_name, 0)) + 1
	transferred_items += 1

func _build_belt() -> void:
	_add_box("Estrutura da esteira", Vector3.ZERO, Vector3(belt_length, 0.34, 1.8), BELT_DARK, 0.72)
	_add_box("Superfície de transporte", Vector3(0, 0.19, 0), Vector3(belt_length - 0.12, 0.06, 1.42), Color(0.12, 0.14, 0.15), 0.25)

	for side in [-1.0, 1.0]:
		_add_box("Guia lateral", Vector3(0, 0.43, side * 0.79), Vector3(belt_length, 0.18, 0.12), STEEL, 0.8)
		_add_box("Faixa de segurança", Vector3(0, 0.53, side * 0.79), Vector3(belt_length, 0.035, 0.13), ORANGE, 0.25)

	for i in range(11):
		var x := -belt_length * 0.46 + float(i) * belt_length * 0.092
		var roller := _add_cylinder("Rolo motorizado", Vector3(x, -0.015, 0), 0.105, 1.62, STEEL)
		roller.rotation_degrees.z = 90
		rollers.append(roller)

	for i in range(item_count):
		var cargo := MeshInstance3D.new()
		cargo.name = "Carga móvel %d" % (i + 1)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.48, 0.24, 0.42)
		cargo.mesh = mesh
		cargo.position = Vector3(-belt_length * 0.5 + float(i) * belt_length / float(item_count), 0.37, 0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.58, 0.39, 0.22) if i % 2 == 0 else Color(0.66, 0.70, 0.73)
		material.metallic = 0.72
		material.roughness = 0.3
		cargo.material_override = material
		add_child(cargo)
		items.append(cargo)

func _add_box(part_name: String, pos: Vector3, size: Vector3, color: Color, metal: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = 0.42
	part.material_override = material
	add_child(part)
	return part

func _add_cylinder(part_name: String, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.82
	material.roughness = 0.3
	part.material_override = material
	add_child(part)
	return part
