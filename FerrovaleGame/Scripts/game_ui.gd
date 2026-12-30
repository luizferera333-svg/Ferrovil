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
	joystick_knob.position = Vector2(49, 49)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.72, 0.78, 0.82, 0.8)
	knob_style.corner_radius_top_left = 36
	knob_style.corner_radius_top_right = 36
	knob_style.corner_radius_bottom_left = 36
	knob_style.corner_radius_bottom_right = 36
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	var jump := _make_button(root, "PULAR", Vector2(1120, 590), Vector2(120, 70))
	jump.pressed.connect(func(): player.velocity.y = 6.0)
	var mine := _make_button(root, "MINERAR", Vector2(970, 500), Vector2(130, 70))
	mine.pressed.connect(_collect)
	var build := _make_button(root, "FABRICA", Vector2(1120, 500), Vector2(140, 70))
	build.pressed.connect(_build_machine)
	var save_button := _make_button(root, "SALVAR", Vector2(970, 18), Vector2(125, 52))
	save_button.pressed.connect(_save_game)
	var load_button := _make_button(root, "CARREGAR", Vector2(1105, 18), Vector2(145, 52))
	load_button.pressed.connect(_load_game)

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
	if game:
		info.text = "FERRO %d | COBRE %d | PEDRA %d\nLINGOTE %d | PLACA %d | HASTE %d" % [
			game.inventory["Ferro"], game.inventory["Cobre"], game.inventory["Pedra"],
			game.inventory["Lingote"], game.inventory["Placa"], game.inventory["Haste"]]
		power_info.text = "ENERGIA %.0f / %.0f MW   |   MINERADORAS %d" % [game.power_used, game.power_capacity, game.extractors.size()]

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
	var radius := 58.0
	if offset.length() > radius:
		offset = offset.normalized() * radius
	player.joystick = Vector2(offset.x / radius, offset.y / radius)
	joystick_knob.position = Vector2(49, 49) + offset

func _collect() -> void:
	message.text = game.mine_nearest_node()

func _build_machine() -> void:
	message.text = "Construção livre ainda será implementada nesta etapa."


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
