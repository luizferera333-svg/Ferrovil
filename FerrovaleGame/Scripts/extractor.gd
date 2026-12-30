extends Node3D

var deposit: StaticBody3D
var resource_name := "Ferro"
var output_buffer := 0
var power_required := 10.0
var extraction_interval := 3.0
var extraction_clock := 0.0
var active := false
var status_label: Label3D
var lamp_material: StandardMaterial3D

func _ready() -> void:
	_box("Base", Vector3(0, 0.22, 0), Vector3(3.6, 0.44, 3.6), Color(0.07, 0.09, 0.11), 0.7)
	_box("Estrutura", Vector3(0, 1.55, 0), Vector3(2.8, 2.4, 2.8), Color(0.24, 0.30, 0.34), 0.75)
	_box("Painel amarelo", Vector3(0, 1.55, -1.43), Vector3(1.7, 1.0, 0.07), Color(0.95, 0.55, 0.06), 0.45)
	var drill := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.42
	mesh.bottom_radius = 0.72
	mesh.height = 1.2
	drill.mesh = mesh
	drill.position = Vector3(0, 3.05, 0)
	drill.material_override = _material(Color(0.72, 0.76, 0.79), 0.85)
	add_child(drill)
	var lamp := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	lamp.mesh = sphere
	lamp.position = Vector3(1.05, 2.8, -1.48)
	lamp_material = _material(Color(1.0, 0.25, 0.04), 0.2)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(1.0, 0.18, 0.02)
	lamp.material_override = lamp_material
	add_child(lamp)
	status_label = Label3D.new()
	status_label.text = "MINERADORA DE " + resource_name.to_upper()
	status_label.position = Vector3(0, 4.0, 0)
	status_label.font_size = 22
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(status_label)

func process_extractor(delta: float, game) -> void:
	if not is_instance_valid(deposit) or int(deposit.get_meta("remaining", 0)) <= 0:
		active = false
		status_label.text = "JAZIDA ESGOTADA"
		return
	var effective_power: float = power_required * float(game.extraction_power_multiplier)
	if game.power_used + effective_power > game.power_capacity:
		active = false
		status_label.text = "SEM ENERGIA"
		return
	game.power_used += effective_power
	active = true
	extraction_clock += delta
	status_label.text = "EXTRAINDO " + resource_name.to_upper() + " | ESTOQUE %d" % output_buffer
	lamp_material.albedo_color = Color(0.1, 1.0, 0.2)
	lamp_material.emission = Color(0.05, 0.9, 0.1)
	if extraction_clock >= extraction_interval * float(game.extraction_interval_multiplier):
		extraction_clock = 0.0
		deposit.set_meta("remaining", int(deposit.get_meta("remaining", 0)) - 1)
		output_buffer += 1

func _box(part_name: String, pos: Vector3, size: Vector3, color: Color, metal: float) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = pos
	part.material_override = _material(color, metal)
	add_child(part)

func _material(color: Color, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.38
	return mat
