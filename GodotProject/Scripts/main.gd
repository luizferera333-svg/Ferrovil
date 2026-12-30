extends Node3D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")

func _ready() -> void:
	_build_world()
	_build_player()
	_build_factory()
	_build_hud()

func _build_world() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240)
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.22, 0.27, 0.22)
	material.roughness = 1.0
	mesh.material_override = material
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(240, 0.5, 240)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)

func _build_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 2, 8)
	add_child(player)

func _build_factory() -> void:
	_add_machine(Vector3(-5, 0.9, -5), Vector3(3.0, 1.8, 2.4), Color(0.16, 0.25, 0.31), "Mineradora")
	_add_machine(Vector3(0, 1.1, -5), Vector3(3.0, 2.2, 2.4), Color(0.34, 0.25, 0.16), "Fundição")
	_add_machine(Vector3(5, 0.7, -5), Vector3(3.2, 1.4, 1.4), Color(0.18, 0.22, 0.25), "Montadora")
	_add_belt()

func _add_machine(pos: Vector3, size: Vector3, color: Color, machine_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = machine_name
	body.position = pos
	add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.65
	mat.roughness = 0.38
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _add_belt() -> void:
	var belt := MeshInstance3D.new()
	belt.name = "Esteira"
	var box := BoxMesh.new()
	box.size = Vector3(8.0, 0.18, 1.0)
	belt.mesh = box
	belt.position = Vector3(0, 0.55, -2.8)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.14, 0.15)
	mat.metallic = 0.8
	belt.material_override = mat
	add_child(belt)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "FERROVALE  |  PROTÓTIPO GODOT\nWASD: mover  •  Mouse: olhar"
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 22)
	layer.add_child(label)
