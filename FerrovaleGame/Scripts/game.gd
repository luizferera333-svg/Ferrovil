extends Node3D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")
const MACHINE_SCRIPT = preload("res://Scripts/machine.gd")
const UI_SCRIPT = preload("res://Scripts/game_ui.gd")
const CONVEYOR_SCRIPT = preload("res://Scripts/conveyor.gd")
const EXTRACTOR_SCRIPT = preload("res://Scripts/extractor.gd")

var player: CharacterBody3D
var ui
var inventory := {"Ferro": 0, "Cobre": 0, "Pedra": 0, "Biomassa": 0, "Lingote": 0, "Placa": 0, "Haste": 0, "Fio": 0, "Placa reforçada": 0, "Engrenagem": 0}
var machines: Array[Node3D] = []
var extractors: Array[Node3D] = []
var world_time := 0.0
var power_capacity := 50.0
var power_used := 0.0
var ore_nodes: Array[StaticBody3D] = []
var startup_label: Label
var build_preview: Node3D
var conveyors: Array[Node3D] = []
var free_conveyors: Array[Node3D] = []
var generator: Node3D
var generator_fuel_clock := 0.0
var generator_fuel_interval := 30.0
var generator_output := 50.0
var researched: Dictionary = {}
var machine_cycle_multiplier := 1.0
var machine_power_multiplier := 1.0
var extraction_interval_multiplier := 1.0
var extraction_power_multiplier := 1.0
var conveyor_interval_multiplier := 1.0
var tree_trunk_transforms: Array[Transform3D] = []
var tree_canopy_transforms: Array[Transform3D] = []
var rock_transforms: Array[Transform3D] = []

func _ready() -> void:
	_create_build_preview()
	_show_startup_status("FERROVALE\nIniciando...")
	_show_startup_status("FERROVALE\nCarregando mundo...")
	_build_world()
	_show_startup_status("FERROVALE\nCriando jogador...")
	_build_player()
	_show_startup_status("FERROVALE\nMontando fábrica...")
	_build_factory()
	load_game()
	_ensure_player_inside_world(true)
	_show_startup_status("FERROVALE\nCriando controles...")
	_build_ui()
	_show_startup_status("FERROVALE\nInicializado.")
	if is_instance_valid(startup_label):
		startup_label.visible = false

func _create_build_preview() -> void:
	build_preview = Node3D.new()
	build_preview.name = "Previa fantasma da maquina"
	build_preview.set_script(MACHINE_SCRIPT)
	build_preview.machine_name = "PRÉVIA"
	build_preview.build(Color(0.1, 0.9, 0.35))
	_make_preview_transparent(build_preview)
	build_preview.visible = false
	add_child(build_preview)

func _make_preview_transparent(parent: Node) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D:
			var mesh_part := child as MeshInstance3D
			if mesh_part.material_override is StandardMaterial3D:
				var ghost_material := (mesh_part.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
				ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				var base_color := ghost_material.albedo_color
				ghost_material.albedo_color = Color(base_color.r, base_color.g, base_color.b, 0.32)
				ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mesh_part.material_override = ghost_material
		elif child is Label3D:
			var ghost_label := child as Label3D
			ghost_label.modulate = Color(0.3, 1.0, 0.55, 0.55)
		_make_preview_transparent(child)

func set_build_preview(pos: Vector3, angle: float, visible: bool) -> void:
	build_preview.global_position = pos
	build_preview.rotation.y = angle
	build_preview.visible = visible

func _show_startup_status(value: String) -> void:
	if startup_label == null:
		var diagnostic_layer := CanvasLayer.new()
		diagnostic_layer.layer = 100
		add_child(diagnostic_layer)
		startup_label = Label.new()
		startup_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		startup_label.position = Vector2(-230, -55)
		startup_label.size = Vector2(460, 110)
		startup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		startup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		startup_label.add_theme_font_size_override("font_size", 28)
		startup_label.add_theme_color_override("font_color", Color.WHITE)
		diagnostic_layer.add_child(startup_label)
	startup_label.text = value

func _process(delta: float) -> void:
	world_time += delta
	_ensure_player_inside_world(false)
	power_capacity = 0.0
	if generator != null and int(inventory.get("Biomassa", 0)) > 0:
		generator_fuel_clock += delta
		if generator_fuel_clock >= generator_fuel_interval:
			generator_fuel_clock = 0.0
			inventory["Biomassa"] = int(inventory["Biomassa"]) - 1
		power_capacity = generator_output
		generator.set_meta("running", true)
	else:
		generator_fuel_clock = 0.0
		if generator != null:
			generator.set_meta("running", false)
	power_used = 0.0
	for extractor in extractors:
		if is_instance_valid(extractor):
			extractor.process_extractor(delta, self)
	for machine in machines:
		if is_instance_valid(machine):
			machine.process_machine(delta, self)


func _ensure_player_inside_world(force_safe_spawn: bool) -> void:
	if not is_instance_valid(player):
		return
	var pos := player.global_position
	var outside := absf(pos.x) > 202.0 or absf(pos.z) > 202.0 or pos.y < -8.0 or pos.y > 100.0
	if force_safe_spawn and (outside or Vector2(pos.x, pos.z).length() > 195.0):
		outside = true
	if outside:
		player.global_position = Vector3(0.0, 3.0, 8.0)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()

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

	# Mundo ampliado: 420 x 420 metros, com um planalto inicial para a fábrica.
	tree_trunk_transforms.clear()
	tree_canopy_transforms.clear()
	rock_transforms.clear()
	_build_terrain()
	for i in range(260):
		var p := Vector3(randf_range(-195.0, 195.0), 0.0, randf_range(-195.0, 195.0))
		if Vector2(p.x, p.z).length() > 34.0:
			p.y = _terrain_height(p.x, p.z)
			_tree(p)
	for i in range(105):
		var p := Vector3(randf_range(-195.0, 195.0), 0.0, randf_range(-195.0, 195.0))
		if Vector2(p.x, p.z).length() > 30.0:
			p.y = _terrain_height(p.x, p.z)
			_rock(p, randf_range(1.0, 3.2))
	_finalize_environment_instances()
	_add_ore_node("Ferro", Vector3(-12, 0, -5), Color(0.55, 0.25, 0.12))
	_add_ore_node("Ferro", Vector3(-16, 0, -8), Color(0.55, 0.25, 0.12))
	_add_ore_node("Cobre", Vector3(13, 0, 8), Color(0.78, 0.38, 0.16))
	_add_ore_node("Cobre", Vector3(17, 0, 11), Color(0.78, 0.38, 0.16))
	_add_ore_node("Pedra", Vector3(4, 0, 15), Color(0.42, 0.45, 0.47))
	_add_ore_node("Biomassa", Vector3(-8, 0, 15), Color(0.20, 0.48, 0.16))
	_add_ore_node("Biomassa", Vector3(-12, 0, 18), Color(0.20, 0.48, 0.16))
	_add_ore_node("Biomassa", Vector3(-16, 0, 15), Color(0.20, 0.48, 0.16))

func _terrain_height(x: float, z: float) -> float:
	var distance := Vector2(x, z).length()
	var fade := clampf((distance - 24.0) / 42.0, 0.0, 1.0)
	var broad := sin(x * 0.026) * 5.2 + cos(z * 0.021) * 4.1
	var detail := sin((x + z) * 0.067) * 1.4 + cos((x - z) * 0.052) * 1.1
	return (broad + detail) * fade

func _build_terrain() -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var resolution := 101
	var extent := 210.0
	var step := extent * 2.0 / float(resolution - 1)
	for z in range(resolution):
		for x in range(resolution):
			var wx := -extent + float(x) * step
			var wz := -extent + float(z) * step
			vertices.append(Vector3(wx, _terrain_height(wx, wz), wz))
	for z in range(resolution - 1):
		for x in range(resolution - 1):
			var a := z * resolution + x
			var b := a + 1
			var c := a + resolution
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := StaticBody3D.new()
	terrain.name = "Terreno natural 420m"
	var visual := MeshInstance3D.new()
	visual.mesh = terrain_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.72, 0.78, 0.68)
	ground_material.albedo_texture = _make_noise_texture(Color(0.10, 0.16, 0.075), Color(0.38, 0.43, 0.27), 0.055, 5.0)
	ground_material.normal_enabled = true
	ground_material.normal_texture = _make_normal_texture(0.11, 7.0)
	ground_material.roughness = 0.92
	ground_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = ground_material
	terrain.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(terrain_mesh.get_faces())
	collision.shape = shape
	terrain.add_child(collision)
	terrain.set_meta("ground", true)
	add_child(terrain)
func _build_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 2, 8)
	add_child(player)

func _build_factory() -> void:
	_machine("Fundição industrial", Vector3(0, 0, -10), Color(0.34, 0.42, 0.49), "Lingote", {"Ferro": 3}, 4.0)
	_machine("Construtora", Vector3(9, 0, -10), Color(0.16, 0.48, 0.62), "Placa", {"Lingote": 2}, 5.0)
	_machine("Montadora", Vector3(18, 0, -10), Color(0.22, 0.38, 0.52), "Haste", {"Placa": 1, "Cobre": 1}, 6.0)
	_build_generator(Vector3(-7, 0, -10))
	var smelter := machines[0]
	var constructor := machines[1]
	var assembler := machines[2]
	var iron_extractor := _build_extractor(Vector3(-12, 0, -5), ore_nodes[0], "Ferro")
	var copper_extractor := _build_extractor(Vector3(13, 0, 8), ore_nodes[2], "Cobre")
	var mining_belt := _conveyor(Vector3(-6, 0.65, -7.5), 13.0)
	mining_belt.rotation.y = atan2(5.0, 12.0)
	mining_belt.source_machine = iron_extractor
	mining_belt.destination_machine = smelter
	mining_belt.resource_name = "Ferro"
	var belt_one := _conveyor(Vector3(4.5, 0.65, -10), 9.0)
	belt_one.source_machine = smelter
	belt_one.destination_machine = constructor
	belt_one.resource_name = "Lingote"
	var belt_two := _conveyor(Vector3(13.5, 0.65, -10), 9.0)
	belt_two.source_machine = constructor
	belt_two.destination_machine = assembler
	belt_two.resource_name = "Placa"
	var copper_belt := _conveyor(Vector3(15.5, 0.65, -1.0), 19.5)
	copper_belt.rotation.y = atan2(18.0, 5.0)
	copper_belt.source_machine = copper_extractor
	copper_belt.destination_machine = assembler
	copper_belt.resource_name = "Cobre"
	_box("Plataforma industrial", Vector3(9, -0.05, -10), Vector3(30, 0.2, 12), Color(0.16, 0.18, 0.20))

func _build_extractor(pos: Vector3, deposit: StaticBody3D, resource: String) -> Node3D:
	var extractor := Node3D.new()
	extractor.name = "Mineradora automática de " + resource.to_lower()
	extractor.set_script(EXTRACTOR_SCRIPT)
	extractor.position = pos + Vector3(0, 0.05, 0)
	extractor.deposit = deposit
	extractor.resource_name = resource
	add_child(extractor)
	extractors.append(extractor)
	return extractor

func _build_generator(pos: Vector3) -> void:
	generator = Node3D.new()
	generator.name = "Gerador a biomassa"
	generator.position = pos
	add_child(generator)
	_generator_box(generator, "Base do gerador", Vector3(0, 0.2, 0), Vector3(4.2, 0.4, 3.8), Color(0.07, 0.09, 0.11))
	_generator_box(generator, "Carcaça", Vector3(0, 1.5, 0), Vector3(3.4, 2.4, 2.8), Color(0.22, 0.29, 0.33))
	_generator_box(generator, "Painel laranja", Vector3(0, 1.6, -1.43), Vector3(2.7, 1.2, 0.08), Color(0.95, 0.31, 0.055))
	_generator_box(generator, "Grade frontal", Vector3(0, 1.6, -1.5), Vector3(1.8, 0.75, 0.05), Color(0.08, 0.11, 0.13))
	for x in [-1.1, 1.1]:
		var pipe := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.18
		cylinder.bottom_radius = 0.18
		cylinder.height = 1.8
		pipe.mesh = cylinder
		pipe.position = Vector3(x, 2.9, 0.7)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.72, 0.75, 0.78)
		mat.metallic = 0.8
		pipe.material_override = mat
		generator.add_child(pipe)
	var label := Label3D.new()
	label.text = "GERADOR | BIOMASSA"
	label.position = Vector3(0, 3.25, -1.6)
	label.font_size = 24
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	generator.add_child(label)

func _generator_box(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.65
	material.roughness = 0.4
	part.material_override = material
	parent.add_child(part)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.set_script(UI_SCRIPT)
	add_child(ui)
	ui.setup(self, player)
	if is_instance_valid(startup_label):
		startup_label.visible = false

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
	var height := randf_range(4.0, 6.5)
	var trunk_basis := Basis().scaled(Vector3(1.0, height, 1.0))
	tree_trunk_transforms.append(Transform3D(trunk_basis, pos + Vector3(0.0, height * 0.5, 0.0)))
	for crown_index in range(7):
		var radius := randf_range(1.0, 1.65)
		var local_pos := Vector3(randf_range(-1.25, 1.25), height * 0.68 + randf_range(-0.8, 1.25), randf_range(-1.15, 1.15))
		var scale := Vector3(radius * randf_range(0.85, 1.2), radius * randf_range(1.1, 1.55), radius * randf_range(0.85, 1.2))
		var basis := Basis().rotated(Vector3.UP, randf_range(0.0, TAU)).scaled(scale)
		tree_canopy_transforms.append(Transform3D(basis, pos + local_pos))

func _rock(pos: Vector3, radius: float) -> void:
	var scale := Vector3(randf_range(0.8, 1.45), randf_range(0.65, 1.0), randf_range(0.8, 1.35)) * radius
	var basis := Basis().rotated(Vector3.UP, randf_range(0.0, TAU)).scaled(scale)
	rock_transforms.append(Transform3D(basis, pos + Vector3(0.0, radius * 0.30, 0.0)))

func _finalize_environment_instances() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 1.0
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.19, 0.105, 0.055)
	bark.albedo_texture = _make_noise_texture(Color(0.12, 0.055, 0.025), Color(0.38, 0.22, 0.10), 0.09, 13.0)
	bark.normal_enabled = true
	bark.normal_texture = _make_normal_texture(0.16, 18.0)
	bark.roughness = 0.94
	_add_multimesh_batch("Árvores | troncos", trunk_mesh, bark, tree_trunk_transforms)

	var foliage_mesh := SphereMesh.new()
	foliage_mesh.radial_segments = 10
	foliage_mesh.rings = 6
	foliage_mesh.radius = 1.0
	foliage_mesh.height = 1.8
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.10, 0.28, 0.11)
	leaves.albedo_texture = _make_noise_texture(Color(0.035, 0.12, 0.045), Color(0.24, 0.39, 0.13), 0.12, 9.0)
	leaves.normal_enabled = true
	leaves.normal_texture = _make_normal_texture(0.10, 12.0)
	leaves.roughness = 0.88
	_add_multimesh_batch("Árvores | copas", foliage_mesh, leaves, tree_canopy_transforms)

	var rock_mesh := SphereMesh.new()
	rock_mesh.radial_segments = 9
	rock_mesh.rings = 5
	rock_mesh.radius = 1.0
	rock_mesh.height = 1.25
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.28, 0.30, 0.29)
	stone.albedo_texture = _make_noise_texture(Color(0.12, 0.13, 0.12), Color(0.48, 0.48, 0.44), 0.08, 21.0)
	stone.normal_enabled = true
	stone.normal_texture = _make_normal_texture(0.20, 24.0)
	stone.roughness = 0.91
	_add_multimesh_batch("Rochas naturais", rock_mesh, stone, rock_transforms)

func _add_multimesh_batch(batch_name: String, mesh: Mesh, material: StandardMaterial3D, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = batch_name
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)

func _make_noise_texture(dark_color: Color, light_color: Color, frequency: float, contrast: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var ramp := Gradient.new()
	ramp.set_color(0, dark_color)
	ramp.set_color(1, light_color)
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	texture.bump_strength = contrast
	return texture

func _make_normal_texture(strength: float, frequency: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.as_normal_map = true
	texture.bump_strength = strength
	texture.noise = noise
	return texture

func _add_ore_node(resource: String, pos: Vector3, color: Color) -> void:
	var node := StaticBody3D.new()
	node.name = "Jazida_" + resource
	node.position = pos
	node.set_meta("resource", resource)
	node.set_meta("remaining", 30)
	for i in range(6):
		var chunk := MeshInstance3D.new()
		var chunk_mesh := SphereMesh.new()
		chunk_mesh.radial_segments = 8
		chunk_mesh.rings = 5
		chunk_mesh.radius = randf_range(0.55, 1.0)
		chunk_mesh.height = chunk_mesh.radius * randf_range(1.0, 1.65)
		chunk.mesh = chunk_mesh
		chunk.position = Vector3(randf_range(-1.05, 1.05), randf_range(0.25, 0.7), randf_range(-1.05, 1.05))
		chunk.rotation = Vector3(randf_range(-0.3, 0.3), randf_range(0.0, TAU), randf_range(-0.3, 0.3))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color.lightened(randf_range(-0.12, 0.18))
		mat.metallic = 0.58 if resource == "Ferro" or resource == "Cobre" else 0.12
		mat.roughness = 0.42
		chunk.material_override = mat
		node.add_child(chunk)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.65
	collision.shape = shape
	node.add_child(collision)
	add_child(node)
	ore_nodes.append(node)
func mine_nearest_node() -> String:
	var ray_start: Vector3 = player.camera.global_position
	var ray_end: Vector3 = ray_start + (-player.camera.global_transform.basis.z * 5.0)
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "Mire em uma jazida a até 5 metros."
	var target = hit.collider
	if not target.has_meta("resource"):
		return "Nenhuma jazida nesse ponto."
	var resource: String = target.get_meta("resource")
	var remaining: int = target.get_meta("remaining")
	if remaining <= 0:
		return "Esta jazida está esgotada."
	inventory[resource] += 1
	remaining -= 1
	target.set_meta("remaining", remaining)
	if remaining == 0:
		target.queue_free()
	return "Coletado: 1 " + resource + " (" + str(remaining) + " restantes)."

func _machine(label: String, pos: Vector3, color: Color, output: String, inputs: Dictionary, cycle: float) -> void:
	var m := Node3D.new()
	m.set_script(MACHINE_SCRIPT)
	m.machine_name = label
	m.output_resource = output
	m.input_resources = inputs
	m.cycle_seconds = cycle
	m.position = pos
	add_child(m)
	m.build(color)
	machines.append(m)

func place_machine(machine_type: String, world_position: Vector3, rotation_y: float = 0.0) -> String:
	var label := ""
	var color := Color.WHITE
	var output := ""
	var inputs: Dictionary = {}
	var cycle := 5.0
	var cost: Dictionary = {}
	match machine_type:
		"Fundição":
			label = "Fundição industrial"
			color = Color(0.34, 0.42, 0.49)
			output = "Lingote"
			inputs = {"Ferro": 3}
			cycle = 4.0
			cost = {"Ferro": 5, "Pedra": 3}
		"Construtora":
			label = "Construtora"
			color = Color(0.16, 0.48, 0.62)
			output = "Placa"
			inputs = {"Lingote": 2}
			cost = {"Ferro": 8, "Cobre": 2}
		"Montadora":
			label = "Montadora"
			color = Color(0.22, 0.38, 0.52)
			output = "Haste"
			inputs = {"Placa": 1, "Cobre": 1}
			cost = {"Ferro": 10, "Cobre": 5}
		"Bobinadora":
			label = "Bobinadora de cobre"
			color = Color(0.72, 0.34, 0.13)
			output = "Fio"
			inputs = {"Cobre": 2}
			cycle = 3.5
			cost = {"Ferro": 7, "Cobre": 6}
		"Prensa":
			label = "Prensa industrial"
			color = Color(0.42, 0.48, 0.55)
			output = "Placa reforçada"
			inputs = {"Lingote": 3}
			cycle = 5.5
			cost = {"Ferro": 9, "Pedra": 4}
		"Fábrica de engrenagens":
			label = "Fábrica de engrenagens"
			color = Color(0.35, 0.48, 0.38)
			output = "Engrenagem"
			inputs = {"Placa": 1, "Haste": 1}
			cycle = 7.0
			cost = {"Ferro": 12, "Cobre": 6}
		_:
			return "Construção desconhecida."
	for resource in cost:
		if int(inventory.get(resource, 0)) < int(cost[resource]):
			return "Recursos insuficientes: precisa de %d %s e %d %s." % [int(cost.get("Ferro", 0)), "Ferro", int(cost.get("Cobre", 0)), "Cobre"]
	for existing in machines:
		if existing.global_position.distance_to(world_position) < 5.0:
			return "Espaço ocupado. Afaste-se pelo menos 5 metros de outra máquina."
	for extractor in extractors:
		if extractor.global_position.distance_to(world_position) < 4.0:
			return "Não é possível construir sobre uma mineradora."
	for resource in cost:
		inventory[resource] = int(inventory.get(resource, 0)) - int(cost[resource])
	_machine(label, world_position, color, output, inputs, cycle)
	machines[machines.size() - 1].rotation.y = rotation_y
	return label + " construída com sucesso."

func _conveyor(pos: Vector3, length: float, angle: float = 0.0) -> Node3D:
	var belt := Node3D.new()
	belt.name = "Esteira transportadora"
	belt.set_script(CONVEYOR_SCRIPT)
	belt.position = pos
	belt.belt_length = length
	belt.rotation.y = angle
	add_child(belt)
	conveyors.append(belt)
	return belt

func place_free_conveyor(start: Vector3, finish: Vector3) -> String:
	var delta := finish - start
	delta.y = 0.0
	var length := delta.length()
	if length < 2.0:
		return "Esteira muito curta. Marque pontos com pelo menos 2 metros de distância."
	if length > 24.0:
		return "Esteira muito longa. O limite por segmento é 24 metros."
	for belt in conveyors:
		if belt.global_position.distance_to((start + finish) * 0.5) < 1.5:
			return "Esteira sobreposta. Escolha outro trajeto."
	var angle := atan2(-delta.z, delta.x)
	var midpoint := (start + finish) * 0.5
	midpoint.y = 0.65
	var belt := _conveyor(midpoint, length, angle)
	var source: Node3D = _nearest_transfer_node(start, 4.5)
	var destination: Node3D = _nearest_transfer_node(finish, 4.5)
	if source == null or destination == null or source == destination:
		belt.queue_free()
		conveyors.erase(belt)
		return "As duas pontas precisam ficar a até 4,5 metros de máquinas ou mineradoras diferentes."
	belt.source_machine = source
	belt.destination_machine = destination
	if source is Node3D and source.has_method("process_extractor"):
		belt.resource_name = source.resource_name
	elif source is Node3D and source.has_method("process_machine"):
		belt.resource_name = source.output_resource
	else:
		belt.queue_free()
		conveyors.erase(belt)
		return "Não foi possível identificar o material da origem."
	free_conveyors.append(belt)
	return "Esteira conectada: %s → %s." % [source.name, destination.name]

func collect_machine_outputs() -> String:
	var collected: Dictionary = {}
	for machine in machines:
		if not is_instance_valid(machine):
			continue
		var amount: int = int(machine.output_buffer)
		if amount > 0:
			var resource: String = str(machine.output_resource)
			inventory[resource] = int(inventory.get(resource, 0)) + amount
			collected[resource] = int(collected.get(resource, 0)) + amount
			machine.output_buffer = 0
	if collected.is_empty():
		return "Nenhum produto pronto para recolher."
	var parts: PackedStringArray = []
	for resource in collected:
		parts.append("%d %s" % [int(collected[resource]), str(resource)])
	return "Produtos recolhidos: " + ", ".join(parts) + "."

func _nearest_transfer_node(point: Vector3, max_distance: float) -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := max_distance
	for candidate in machines + extractors:
		if not is_instance_valid(candidate):
			continue
		var distance := candidate.global_position.distance_to(point)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func research_technology(technology: String) -> String:
	var costs: Dictionary = {
		"metalurgia": {"Lingote": 5, "Cobre": 3},
		"perfuracao": {"Ferro": 6, "Placa": 2},
		"eficiencia": {"Placa": 4, "Haste": 2},
		"logistica": {"Lingote": 4, "Cobre": 4},
		"combustao": {"Biomassa": 5, "Lingote": 3}
	}
	if not costs.has(technology):
		return "Pesquisa desconhecida."
	if bool(researched.get(technology, false)):
		return "Tecnologia já pesquisada."
	for resource in costs[technology]:
		if int(inventory.get(resource, 0)) < int(costs[technology][resource]):
			return "Recursos insuficientes para esta pesquisa."
	for resource in costs[technology]:
		inventory[resource] = int(inventory.get(resource, 0)) - int(costs[technology][resource])
	researched[technology] = true
	_apply_research_effects()
	return "Pesquisa concluída: " + technology.to_upper() + "."

func _apply_research_effects() -> void:
	machine_cycle_multiplier = 0.8 if bool(researched.get("metalurgia", false)) else 1.0
	extraction_interval_multiplier = 0.7 if bool(researched.get("perfuracao", false)) else 1.0
	machine_power_multiplier = 0.8 if bool(researched.get("eficiencia", false)) else 1.0
	extraction_power_multiplier = 0.8 if bool(researched.get("eficiencia", false)) else 1.0
	conveyor_interval_multiplier = 0.6 if bool(researched.get("logistica", false)) else 1.0
	generator_fuel_interval = 45.0 if bool(researched.get("combustao", false)) else 30.0

func save_game() -> bool:
	var save := ConfigFile.new()
	save.set_value("player", "position", player.global_position)
	save.set_value("inventory", "items", inventory)
	var machine_states: Array[Dictionary] = []
	for machine in machines:
		machine_states.append({
			"input_buffer": machine.input_buffer.duplicate(),
			"output_buffer": machine.output_buffer,
			"progress": machine.progress
		})
	save.set_value("factory", "machines", machine_states)
	var extractor_states: Array[Dictionary] = []
	for extractor in extractors:
		extractor_states.append({
			"output_buffer": extractor.output_buffer,
			"extraction_clock": extractor.extraction_clock,
			"remaining": int(extractor.deposit.get_meta("remaining", 0)) if is_instance_valid(extractor.deposit) else 0
		})
	save.set_value("factory", "extractors", extractor_states)
	var conveyor_states: Array[Dictionary] = []
	for belt in free_conveyors:
		if not is_instance_valid(belt) or not is_instance_valid(belt.source_machine) or not is_instance_valid(belt.destination_machine):
			continue
		conveyor_states.append({
				"start": belt.source_machine.global_position,
				"finish": belt.destination_machine.global_position,
				"position": belt.global_position,
				"length": belt.belt_length,
				"rotation_y": belt.rotation.y,
				"resource_name": belt.resource_name,
				"transfer_clock": belt.transfer_clock,
				"transferred_items": belt.transferred_items
			})
	save.set_value("factory", "free_conveyors", conveyor_states)
	save.set_value("factory", "generator_fuel_clock", generator_fuel_clock)
	save.set_value("research", "unlocked", researched)
	return save.save("user://ferrovale_save.cfg") == OK

func load_game() -> bool:
	var save := ConfigFile.new()
	if save.load("user://ferrovale_save.cfg") != OK:
		return false
	var saved_inventory: Variant = save.get_value("inventory", "items", null)
	if saved_inventory is Dictionary:
		for resource in inventory:
			inventory[resource] = int(saved_inventory.get(resource, 0))
	var saved_position: Variant = save.get_value("player", "position", null)
	if saved_position is Vector3:
		player.global_position = saved_position
	var machine_states: Variant = save.get_value("factory", "machines", [])
	if machine_states is Array:
		for i in range(mini(machine_states.size(), machines.size())):
			var state: Variant = machine_states[i]
			if state is Dictionary:
				machines[i].input_buffer = state.get("input_buffer", {}).duplicate()
				machines[i].output_buffer = int(state.get("output_buffer", 0))
				machines[i].progress = float(state.get("progress", 0.0))
	var extractor_states: Variant = save.get_value("factory", "extractors", [])
	if extractor_states is Array:
		for i in range(mini(extractor_states.size(), extractors.size())):
			var state: Variant = extractor_states[i]
			if state is Dictionary:
				extractors[i].output_buffer = int(state.get("output_buffer", 0))
				extractors[i].extraction_clock = float(state.get("extraction_clock", 0.0))
				if is_instance_valid(extractors[i].deposit):
					extractors[i].deposit.set_meta("remaining", int(state.get("remaining", 30)))
	for old_belt in free_conveyors:
		if is_instance_valid(old_belt):
			conveyors.erase(old_belt)
			old_belt.queue_free()
	free_conveyors.clear()
	generator_fuel_clock = float(save.get_value("factory", "generator_fuel_clock", 0.0))
	var saved_research: Variant = save.get_value("research", "unlocked", {})
	if saved_research is Dictionary:
		researched = saved_research.duplicate()
	_apply_research_effects()
	var conveyor_states: Variant = save.get_value("factory", "free_conveyors", [])
	if conveyor_states is Array:
		for state in conveyor_states:
			if not state is Dictionary:
				continue
			var source_position: Variant = state.get("start", Vector3.ZERO)
			var destination_position: Variant = state.get("finish", Vector3.ZERO)
			if not source_position is Vector3 or not destination_position is Vector3:
				continue
			var source := _nearest_transfer_node(source_position, 6.0)
			var destination := _nearest_transfer_node(destination_position, 6.0)
			if source == null or destination == null or source == destination:
				continue
			var belt_position: Variant = state.get("position", (source_position + destination_position) * 0.5)
			var belt := _conveyor(belt_position, float(state.get("length", 2.0)), float(state.get("rotation_y", 0.0)))
			belt.source_machine = source
			belt.destination_machine = destination
			belt.resource_name = str(state.get("resource_name", "Lingote"))
			belt.transfer_clock = float(state.get("transfer_clock", 0.0))
			belt.transferred_items = int(state.get("transferred_items", 0))
			free_conveyors.append(belt)
	return true
