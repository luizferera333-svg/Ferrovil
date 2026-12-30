extends CanvasLayer

var game
var player
var info: Label
var power_info: Label
var message: Label
var joystick_base: Panel
var joystick_knob: Panel
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var last_touch := Vector2.ZERO
var screen_size := Vector2(1280, 720)
var build_panel: Panel
var placement_button: Button
var selected_machine := ""
var build_rotation := 0.0
var conveyor_start := Vector3.ZERO
var conveyor_start_set := false
var research_panel: Panel
var jump_button: Button
var mine_button: Button
var build_button: Button

func setup(game_ref, player_ref) -> void:
	game = game_ref
	player = player_ref
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	info = Label.new()
	info.position = Vector2(22, 18)
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(info)
	power_info = Label.new()
	power_info.position = Vector2(22, 82)
	power_info.add_theme_font_size_override("font_size", 18)
	power_info.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	root.add_child(power_info)
	message = Label.new()
	message.text = "FERROVALE | Explore e colete recursos"
	message.position = Vector2(22, 112)
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Color(0.8, 0.87, 0.9))
	root.add_child(message)
	joystick_base = Panel.new()
	joystick_base.position = Vector2(55, 475)
	joystick_base.size = Vector2(170, 170)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.12, 0.16, 0.19, 0.48)
	base_style.corner_radius_top_left = 85
	base_style.corner_radius_top_right = 85
	base_style.corner_radius_bottom_left = 85
	base_style.corner_radius_bottom_right = 85
	base_style.border_width_left = 3
	base_style.border_width_top = 3
	base_style.border_width_right = 3
	base_style.border_width_bottom = 3
	base_style.border_color = Color(0.8, 0.85, 0.9, 0.65)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	root.add_child(joystick_base)
	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(72, 72)
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.72, 0.78, 0.82, 0.8)
	knob_style.corner_radius_top_left = 36
	knob_style.corner_radius_top_right = 36
	knob_style.corner_radius_bottom_left = 36
	knob_style.corner_radius_bottom_right = 36
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	jump_button = _make_button(root, "PULAR", Vector2.ZERO, Vector2(120, 70))
	jump_button.pressed.connect(_jump)
	mine_button = _make_button(root, "MINERAR", Vector2.ZERO, Vector2(130, 70))
	mine_button.pressed.connect(_collect)
	build_button = _make_button(root, "FÁBRICA", Vector2.ZERO, Vector2(140, 70))
	build_button.pressed.connect(_build_machine)
	build_panel = Panel.new()
	build_panel.position = Vector2(390, 180)
	build_panel.size = Vector2(500, 440)
	build_panel.visible = false
	build_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.07, 0.96)
	panel_style.border_color = Color(0.95, 0.35, 0.06)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(12)
	build_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(build_panel)
	var panel_title := Label.new()
	panel_title.text = "CONSTRUÇÃO INDUSTRIAL"
	panel_title.position = Vector2(22, 14)
	panel_title.add_theme_font_size_override("font_size", 22)
	build_panel.add_child(panel_title)
	var smelter_button := _make_button(build_panel, "FUNDIÇÃO | 5 Ferro + 3 Pedra", Vector2(20, 65), Vector2(460, 48))
	smelter_button.pressed.connect(func(): _select_machine("Fundição"))
	var constructor_button := _make_button(build_panel, "CONSTRUTORA | 8 Ferro + 2 Cobre", Vector2(20, 122), Vector2(460, 48))
	constructor_button.pressed.connect(func(): _select_machine("Construtora"))
	var assembler_button := _make_button(build_panel, "MONTADORA | 10 Ferro + 5 Cobre", Vector2(20, 179), Vector2(460, 48))
	assembler_button.pressed.connect(func(): _select_machine("Montadora"))
	var conveyor_button := _make_button(build_panel, "ESTEIRA | conectar duas máquinas", Vector2(20, 235), Vector2(460, 42))
	conveyor_button.pressed.connect(func(): _select_machine("Esteira"))
	var winder_button := _make_button(build_panel, "BOBINADORA | 7 Ferro + 6 Cobre", Vector2(20, 280), Vector2(460, 42))
	winder_button.pressed.connect(func(): _select_machine("Bobinadora"))
	var press_button := _make_button(build_panel, "PRENSA | 9 Ferro + 4 Pedra", Vector2(20, 325), Vector2(220, 42))
	press_button.pressed.connect(func(): _select_machine("Prensa"))
	var gear_button := _make_button(build_panel, "ENGRENAGENS | 12 Ferro + 6 Cobre", Vector2(250, 325), Vector2(230, 42))
	gear_button.pressed.connect(func(): _select_machine("Fábrica de engrenagens"))
	placement_button = _make_button(build_panel, "MARCAR PONTO", Vector2(20, 385), Vector2(285, 45))
	placement_button.disabled = true
	placement_button.pressed.connect(_place_selected_machine)
	var rotate_button := _make_button(build_panel, "GIRAR 90°", Vector2(20, 385), Vector2(140, 45))
	rotate_button.pressed.connect(_rotate_build)
	placement_button.position = Vector2(170, 385)
	placement_button.size = Vector2(180, 45)
	var cancel_place_button := _make_button(build_panel, "CANCELAR", Vector2(360, 385), Vector2(120, 45))
	cancel_place_button.pressed.connect(_cancel_build)
	var close_button := _make_button(build_panel, "FECHAR", Vector2(320, 385), Vector2(160, 45))
	close_button.pressed.connect(func(): build_panel.visible = false)
	var collect_button := _make_button(root, "RECOLHER", Vector2(650, 18), Vector2(145, 52))
	collect_button.pressed.connect(_collect_outputs)
	var save_button := _make_button(root, "SALVAR", Vector2(970, 18), Vector2(125, 52))
	save_button.pressed.connect(_save_game)
	var load_button := _make_button(root, "CARREGAR", Vector2(1105, 18), Vector2(145, 52))
	load_button.pressed.connect(_load_game)
	var research_button := _make_button(root, "PESQUISA", Vector2(810, 18), Vector2(145, 52))
	research_button.pressed.connect(_toggle_research)
	_build_research_panel(root)

func _build_research_panel(root: Control) -> void:
	research_panel = Panel.new()
	research_panel.position = Vector2(390, 180)
	research_panel.size = Vector2(500, 360)
	research_panel.visible = false
	research_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.07, 0.97)
	style.border_color = Color(0.15, 0.75, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	research_panel.add_theme_stylebox_override("panel", style)
	root.add_child(research_panel)
	var title := Label.new()
	title.text = "CENTRO DE PESQUISA"
	title.position = Vector2(20, 12)
	title.add_theme_font_size_override("font_size", 22)
	research_panel.add_child(title)
	var entries := [
		["metalurgia", "METALURGIA | 5 Lingotes + 3 Cobre"],
		["perfuracao", "PERFURAÇÃO | 6 Ferro + 2 Placas"],
		["eficiencia", "EFICIÊNCIA | 4 Placas + 2 Hastes"],
		["logistica", "LOGÍSTICA | 4 Lingotes + 4 Cobre"],
		["combustao", "COMBUSTÃO | 5 Biomassa + 3 Lingotes"]
	]
	for i in range(entries.size()):
		var item: Array = entries[i]
		var button := _make_button(research_panel, str(item[1]), Vector2(20, 52 + i * 48), Vector2(460, 42))
		button.pressed.connect(func(): _research(str(item[0])))
	var close := _make_button(research_panel, "FECHAR", Vector2(350, 302), Vector2(130, 42))
	close.pressed.connect(func(): research_panel.visible = false)

func _toggle_research() -> void:
	research_panel.visible = not research_panel.visible
	build_panel.visible = false
	selected_machine = ""
	game.set_build_preview(Vector3.ZERO, 0.0, false)
	message.text = "Pesquise tecnologias para melhorar sua fábrica."

func _research(technology: String) -> void:
	message.text = game.research_technology(technology)

func _make_button(root: Control, caption: String, pos: Vector2, button_size: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = button_size
	b.add_theme_font_size_override("font_size", 18)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(b)
	return b

func _process(_delta: float) -> void:
	screen_size = get_viewport().get_visible_rect().size
	_layout_touch_controls()
	if game:
		if not selected_machine.is_empty() and selected_machine != "Esteira":
			var forward: Vector3 = -player.global_transform.basis.z
			var target: Vector3 = player.global_position + forward * 8.0
			target.y = 0.0
			target.x = snappedf(target.x, 1.0)
			target.z = snappedf(target.z, 1.0)
			game.set_build_preview(target, build_rotation, true)
		else:
			game.set_build_preview(Vector3.ZERO, 0.0, false)
		info.text = "FERRO %d | COBRE %d | PEDRA %d | BIOMASSA %d\nLINGOTE %d | PLACA %d | HASTE %d | FIO %d | REFORÇADA %d | ENGRENAGEM %d" % [
			game.inventory["Ferro"], game.inventory["Cobre"], game.inventory["Pedra"], game.inventory["Biomassa"],
			game.inventory["Lingote"], game.inventory["Placa"], game.inventory["Haste"], game.inventory["Fio"], game.inventory["Placa reforçada"], game.inventory["Engrenagem"]]
		power_info.text = "ENERGIA %.0f / %.0f MW   |   BIOMASSA %d" % [game.power_used, game.power_capacity, game.inventory["Biomassa"]]

func _layout_touch_controls() -> void:
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return
	var s := minf(screen_size.x / 800.0, screen_size.y / 360.0)
	var margin := 18.0 * s
	var joystick_size := 132.0 * s
	joystick_base.size = Vector2.ONE * joystick_size
	joystick_base.position = Vector2(margin, screen_size.y - joystick_size - margin)
	joystick_knob.size = Vector2.ONE * 58.0 * s
	if joystick_touch == -1:
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	var button_w := 104.0 * s
	var button_h := 58.0 * s
	jump_button.size = Vector2(button_w, button_h)
	jump_button.position = Vector2(screen_size.x - button_w - margin, screen_size.y - button_h - margin)
	mine_button.size = Vector2(button_w, button_h)
	mine_button.position = Vector2(screen_size.x - button_w * 2.0 - margin * 1.5, screen_size.y - button_h - margin)
	build_button.size = Vector2(button_w, button_h)
	build_button.position = Vector2(screen_size.x - button_w - margin, screen_size.y - button_h * 2.0 - margin * 1.5)

func _jump() -> void:
	if player.is_on_floor():
		player.velocity.y = 6.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen_size.x * 0.5 and event.position.y > screen_size.y * 0.45 and joystick_touch == -1:
				joystick_touch = event.index
				joystick_origin = joystick_base.global_position + joystick_base.size * 0.5
				_update_joystick(event.position)
			elif event.position.x >= screen_size.x * 0.5 and look_touch == -1:
				look_touch = event.index
				last_touch = event.position
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				player.joystick = Vector2.ZERO
				joystick_knob.position = Vector2(49, 49)
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_update_joystick(event.position)
		elif event.index == look_touch:
			player.look_by(event.position - last_touch)
			last_touch = event.position

func _update_joystick(pos: Vector2) -> void:
	var offset := pos - joystick_origin
	var radius := joystick_base.size.x * 0.34
	if offset.length() > radius:
		offset = offset.normalized() * radius
	player.joystick = Vector2(offset.x / radius, offset.y / radius)
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset

func _collect() -> void:
	message.text = game.mine_nearest_node()

func _collect_outputs() -> void:
	message.text = game.collect_machine_outputs()

func _build_machine() -> void:
	build_panel.visible = not build_panel.visible
	selected_machine = ""
	placement_button.disabled = true
	message.text = "Escolha uma máquina para construir."

func _select_machine(machine_type: String) -> void:
	selected_machine = machine_type
	conveyor_start_set = false
	placement_button.disabled = false
	placement_button.text = "MARCAR PONTO INICIAL" if machine_type == "Esteira" else "POSICIONAR MÁQUINA"
	message.text = "Marque a primeira ponta da esteira." if machine_type == "Esteira" else machine_type + " selecionada. Toque em POSICIONAR MÁQUINA."

func _rotate_build() -> void:
	build_rotation = wrapf(build_rotation + PI * 0.5, 0.0, TAU)

func _cancel_build() -> void:
	selected_machine = ""
	conveyor_start_set = false
	build_panel.visible = false
	placement_button.disabled = true
	game.set_build_preview(Vector3.ZERO, 0.0, false)
	message.text = "Construção cancelada."

func _place_selected_machine() -> void:
	if selected_machine.is_empty():
		return
	var forward: Vector3 = -player.global_transform.basis.z
	var target: Vector3 = player.global_position + forward * 8.0
	target.y = 0.0
	target.x = snappedf(target.x, 1.0)
	target.z = snappedf(target.z, 1.0)
	if selected_machine == "Esteira":
		if not conveyor_start_set:
			conveyor_start = target
			conveyor_start_set = true
			placement_button.text = "MARCAR PONTO FINAL"
			message.text = "Ponto inicial marcado. Vá até a máquina de destino e marque o final."
			return
		message.text = game.place_free_conveyor(conveyor_start, target)
		if message.text.begins_with("Esteira conectada:"):
			build_panel.visible = false
			selected_machine = ""
			conveyor_start_set = false
			placement_button.disabled = true
			game.set_build_preview(Vector3.ZERO, 0.0, false)
		return
	message.text = game.place_machine(selected_machine, target, build_rotation)
	if message.text.ends_with("construída com sucesso."):
		build_panel.visible = false
		selected_machine = ""
		placement_button.disabled = true
		game.set_build_preview(Vector3.ZERO, 0.0, false)


func _save_game() -> void:
	if game.save_game():
		message.text = "Jogo salvo neste dispositivo."
	else:
		message.text = "Falha ao salvar o jogo."

func _load_game() -> void:
	if game.load_game():
		message.text = "Jogo carregado."
	else:
		message.text = "Nenhum salvamento encontrado."
