extends Node3D

var machine_name := "Máquina"
var output_resource := "Lingote"
var input_resources: Dictionary = {"Ferro": 3}
var cycle_seconds := 5.0
var progress := 0.0
var active := false
var input_buffer: Dictionary = {}
var output_buffer := 0
var power_required := 10.0
var indicator: MeshInstance3D
var status_label: Label3D
var indicator_material: StandardMaterial3D

const DARK := Color(0.075, 0.09, 0.105)
const STEEL := Color(0.25, 0.30, 0.34)
const ORANGE := Color(0.95, 0.31, 0.055)
const YELLOW := Color(1.0, 0.72, 0.08)
const GLASS := Color(0.08, 0.48, 0.58)

func build(color: Color) -> void:
	# Base industrial frame
	_box("Base estrutural", Vector3(0, 0.18, 0), Vector3(3.8, 0.36, 3.5), DARK, 0.75)
	_box("Chassi principal", Vector3(0, 1.65, 0), Vector3(3.15, 2.75, 2.85), STEEL, 0.78)
	_box("Painel frontal", Vector3(0, 1.65, -1.455), Vector3(2.45, 1.72, 0.08), DARK, 0.55)
	_box("Painel laranja", Vector3(-0.83, 1.65, -1.51), Vector3(0.55, 1.35, 0.035), ORANGE, 0.42)
	_box("Visor", Vector3(0.28, 1.95, -1.515), Vector3(1.25, 0.56, 0.045), GLASS, 0.28)
	_box("Console inferior", Vector3(0.28, 1.12, -1.52), Vector3(1.25, 0.28, 0.06), DARK, 0.5)

	# Reinforced corner posts and hazard markings
	for x in [-1.42, 1.42]:
		for z in [-1.28, 1.28]:
			_box("Coluna reforçada", Vector3(x, 1.65, z), Vector3(0.18, 2.85, 0.18), DARK, 0.8)
	for x in [-1.12, -0.72, -0.32, 0.08, 0.48, 0.88]:
		_box("Faixa de segurança", Vector3(x, 0.43, -1.49), Vector3(0.22, 0.12, 0.035), YELLOW, 0.25)

	# Upper processing chamber, exhaust and pipes
	_box("Câmara superior", Vector3(0, 3.18, 0), Vector3(2.2, 0.42, 2.0), DARK, 0.72)
	_cylinder("Tampa de pressão", Vector3(0, 3.52, 0), 0.92, 0.20, color, 0.65)
	_cylinder("Chaminé", Vector3(0.82, 4.0, 0.55), 0.25, 0.9, DARK, 0.8)
	_cylinder("Boca da chaminé", Vector3(0.82, 4.48, 0.55), 0.31, 0.12, ORANGE, 0.45)
	_pipe("Tubo lateral vertical", Vector3(-1.18, 2.7, 0.35), Vector3(-1.18, 3.45, 0.35), 0.12, ORANGE)
	_pipe("Tubo lateral horizontal", Vector3(-1.18, 3.45, 0.35), Vector3(-0.55, 3.45, 0.35), 0.12, ORANGE)
	_pipe("Tubo de serviço", Vector3(1.18, 2.5, -0.35), Vector3(1.18, 3.25, -0.35), 0.10, YELLOW)

	# Side ventilation and service details
	for side in [-1.0, 1.0]:
		for i in range(5):
			_box("Aleta de ventilação", Vector3(side * 1.59, 1.55 + i * 0.22, 0.15), Vector3(0.045, 0.09, 1.15), DARK, 0.65)
		_box("Tampa lateral", Vector3(side * 1.62, 2.65, -0.2), Vector3(0.06, 0.52, 0.9), color, 0.65)
		_cylinder("Junta lateral", Vector3(side * 1.68, 0.82, 0.65), 0.18, 0.12, YELLOW, 0.5)

	_build_machine_identity(color)

	# Status lamp and readable machine label
	indicator = MeshInstance3D.new()
	var lamp := SphereMesh.new()
	lamp.radius = 0.19
	lamp.height = 0.38
	indicator.mesh = lamp
	indicator.position = Vector3(1.0, 3.0, -1.55)
	indicator_material = StandardMaterial3D.new()
	indicator_material.albedo_color = ORANGE
	indicator_material.emission_enabled = true
	indicator_material.emission = ORANGE
	indicator_material.emission_energy_multiplier = 1.4
	indicator.material_override = indicator_material
	add_child(indicator)

	var label := Label3D.new()
	label.text = machine_name.to_upper()
	label.position = Vector3(0, 4.9, 0)
	label.font_size =  thirty_six()
	label.modulate = Color(0.92, 0.96, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

	status_label = Label3D.new()
	status_label.position = Vector3(0, 4.48, 0)
	status_label.font_size = 20
	status_label.modulate = Color(0.75, 0.9, 0.98)
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.text = "AGUARDANDO INSUMOS"
	add_child(status_label)

func _build_machine_identity(color: Color) -> void:
	# Cada categoria recebe uma silhueta própria para evitar máquinas idênticas.
	match machine_name:
		"Fundição industrial":
			_cylinder("Forno de fusão", Vector3(0, 2.55, 0.15), 0.78, 1.55, Color(0.16, 0.19, 0.21), 0.82)
			_cylinder("Anel refratário", Vector3(0, 3.22, 0.15), 0.88, 0.16, ORANGE, 0.55)
			_box("Porta do forno", Vector3(0, 1.45, -1.59), Vector3(1.0, 1.0, 0.12), Color(0.28, 0.12, 0.07), 0.45)
			_box("Janela incandescente", Vector3(0, 1.55, -1.67), Vector3(0.48, 0.42, 0.035), Color(1.0, 0.24, 0.025), 0.1)
		"Construtora":
			_box("Mesa de montagem", Vector3(0, 0.72, -0.15), Vector3(2.2, 0.18, 1.7), Color(0.12, 0.16, 0.18), 0.8)
			for x in [-0.8, 0.8]:
				_cylinder("Coluna do atuador", Vector3(x, 2.7, -0.2), 0.16, 1.65, YELLOW, 0.72)
				_cylinder("Pistão", Vector3(x, 1.85, -0.2), 0.10, 0.65, Color(0.68, 0.73, 0.76), 0.9)
			_box("Travessa superior", Vector3(0, 3.55, -0.2), Vector3(2.15, 0.28, 0.45), ORANGE, 0.65)
		"Montadora":
			for x in [-0.85, 0.85]:
				_box("Módulo de montagem", Vector3(x, 2.0, 0.15), Vector3(0.72, 2.3, 1.25), color, 0.72)
				_cylinder("Eixo de montagem", Vector3(x, 2.0, -0.58), 0.22, 0.18, YELLOW, 0.8)
			_box("Ponte robótica", Vector3(0, 3.45, 0.15), Vector3(2.8, 0.22, 0.35), ORANGE, 0.7)
			_pipe("Braço robótico", Vector3(0, 3.35, -0.1), Vector3(0.55, 2.25, -0.85), 0.13, YELLOW)
		"Bobinadora de cobre":
			for x in [-0.72, 0.72]:
				_cylinder("Bobina de cobre", Vector3(x, 1.95, -1.62), 0.48, 0.34, Color(0.78, 0.34, 0.12), 0.88)
				_cylinder("Núcleo da bobina", Vector3(x, 1.95, -1.82), 0.13, 0.08, STEEL, 0.9)
			_box("Suporte de bobinas", Vector3(0, 1.95, -1.48), Vector3(2.35, 1.35, 0.12), DARK, 0.75)
		"Prensa industrial":
			_box("Mesa de prensagem", Vector3(0, 0.82, -0.25), Vector3(2.45, 0.22, 2.0), STEEL, 0.82)
			_box("Cabeçote hidráulico", Vector3(0, 3.05, -0.25), Vector3(2.25, 0.65, 1.8), ORANGE, 0.7)
			_cylinder("Cilindro hidráulico", Vector3(0, 2.35, -0.25), 0.34, 0.95, Color(0.72, 0.76, 0.78), 0.92)
			for x in [-0.95, 0.95]:
				_cylinder("Coluna hidráulica", Vector3(x, 2.15, -0.25), 0.12, 2.6, YELLOW, 0.8)
		"Fábrica de engrenagens":
			for x in [-0.72, 0.72]:
				_cylinder("Carcaça redutora", Vector3(x, 2.0, -1.6), 0.58, 0.28, Color(0.18, 0.23, 0.20), 0.85)
				_cylinder("Engrenagem visível", Vector3(x, 2.0, -1.79), 0.38, 0.12, YELLOW, 0.9)
				_cylinder("Cubo da engrenagem", Vector3(x, 2.0, -1.88), 0.12, 0.08, STEEL, 0.9)
			_box("Caixa de transmissão", Vector3(0, 1.95, -1.42), Vector3(2.5, 1.4, 0.16), DARK, 0.8)
		_:
			_box("Módulo de processo", Vector3(0, 3.65, 0.1), Vector3(1.6, 0.22, 1.4), color, 0.7)

func thirty_six() -> int:
	return 36

func _box(part_name: String, pos: Vector3, size: Vector3, color: Color, metal: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = 0.34 if metal > 0.5 else 0.58
	part.material_override = material
	add_child(part)
	return part

func _cylinder(part_name: String, pos: Vector3, radius: float, height: float, color: Color, metal: float) -> MeshInstance3D:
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
	material.metallic = metal
	material.roughness = 0.36
	part.material_override = material
	add_child(part)
	return part

func _pipe(part_name: String, start: Vector3, finish: Vector3, radius: float, color: Color) -> void:
	var delta := finish - start
	var pipe := _cylinder(part_name, (start + finish) * 0.5, radius, delta.length(), color, 0.78)
	pipe.look_at(finish, Vector3.UP)
	pipe.rotate_object_local(Vector3.RIGHT, PI * 0.5)

func process_machine(delta: float, game) -> void:
	var has_inputs := true
	for resource in input_resources:
		var required := int(input_resources[resource])
		var buffered := int(input_buffer.get(resource, 0))
		var available := buffered + int(game.inventory.get(resource, 0))
		if available < required:
			has_inputs = false
	var effective_power: float = power_required * float(game.machine_power_multiplier)
	if has_inputs and game.power_used + effective_power <= game.power_capacity:
		game.power_used += effective_power
		active = true
	else:
		active = false
	if not active:
		progress = 0.0
		status_label.text = "AGUARDANDO INSUMOS"
		indicator_material.albedo_color = ORANGE
		indicator_material.emission = ORANGE
		return
	if progress == 0.0:
		for resource in input_resources:
			var required := int(input_resources[resource])
			var from_buffer: int = mini(required, int(input_buffer.get(resource, 0)))
			input_buffer[resource] = int(input_buffer.get(resource, 0)) - from_buffer
			var from_inventory: int = required - from_buffer
			game.inventory[resource] = int(game.inventory.get(resource, 0)) - from_inventory
	progress += delta / float(game.machine_cycle_multiplier)
	status_label.text = "PRODUZINDO %d%% | SAÍDA %d" % [int(progress / cycle_seconds * 100.0), output_buffer]
	indicator_material.albedo_color = Color(0.12, 1.0, 0.28)
	indicator_material.emission = Color(0.05, 0.9, 0.12)
	if progress >= cycle_seconds:
		progress = 0.0
		output_buffer += 1
