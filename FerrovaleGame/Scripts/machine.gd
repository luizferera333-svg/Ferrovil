extends Node3D

var machine_name := "Máquina"
var output_resource := "Lingote"
var input_resources: Dictionary = {"Ferro": 3}
var cycle_seconds := 5.0
var progress := 0.0
var active := false
var indicator: MeshInstance3D
var status_label: Label3D

func build(color: Color) -> void:
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(3.2, 3.4, 3.0)
	body.mesh = mesh
	body.position.y = 1.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.72
	mat.roughness = 0.3
	body.material_override = mat
	add_child(body)
	var top := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.65
	cylinder.bottom_radius = 0.8
	cylinder.height = 1.0
	top.mesh = cylinder
	top.position = Vector3(0, 3.9, 0)
	top.material_override = mat
	add_child(top)
	indicator = MeshInstance3D.new()
	var lamp := SphereMesh.new()
	lamp.radius = 0.22
	indicator.mesh = lamp
	indicator.position = Vector3(0, 3.0, -1.55)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.35, 0.08)
	lm.emission_enabled = true
	lm.emission = Color(0.8, 0.12, 0.02)
	indicator.material_override = lm
	add_child(indicator)
	var label := Label3D.new()
	label.text = machine_name
	label.position.y = 4.7
	label.font_size = 36
	label.modulate = Color.WHITE
	add_child(label)
	status_label = Label3D.new()
	status_label.position = Vector3(0, 4.25, 0)
	status_label.font_size = 22
	status_label.modulate = Color(0.8, 0.9, 1.0)
	add_child(status_label)

func process_machine(delta: float, game) -> void:
	var has_inputs := true
	for resource in input_resources:
		if int(game.inventory.get(resource, 0)) < int(input_resources[resource]):
			has_inputs = false
	active = has_inputs
	if not active:
		progress = 0.0
		status_label.text = "AGUARDANDO INSUMOS"
		indicator.material_override.albedo_color = Color(1.0, 0.35, 0.08)
		return
	for resource in input_resources:
		game.inventory[resource] -= int(input_resources[resource]) if progress == 0.0 else 0
	progress += delta
	status_label.text = "PRODUZINDO %d%%" % int(progress / cycle_seconds * 100.0)
	indicator.material_override.albedo_color = Color(0.1, 1.0, 0.25)
	if progress >= cycle_seconds:
		progress = 0.0
		game.inventory[output_resource] = int(game.inventory.get(output_resource, 0)) + 1
