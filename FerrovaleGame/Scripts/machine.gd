extends Node3D

var machine_name := "Máquina"
var output_resource := "Ferro"
var progress := 0.0
var production_rate := 1.0
var active := true
var indicator: MeshInstance3D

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
	lm.albedo_color = Color(0.1, 1.0, 0.25)
	lm.emission_enabled = true
	lm.emission = Color(0.05, 0.8, 0.12)
	indicator.material_override = lm
	add_child(indicator)
	var label := Label3D.new()
	label.text = machine_name
	label.position.y = 4.7
	label.font_size = 36
	label.modulate = Color.WHITE
	add_child(label)

func process_machine(delta: float, game) -> void:
	if not active:
		return
	progress += delta * production_rate
	if progress >= 5.0:
		progress = 0.0
		game.inventory[output_resource] = int(game.inventory.get(output_resource, 0)) + 1
