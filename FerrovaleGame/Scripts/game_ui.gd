extends CanvasLayer

var game
var player
var info: Label
var message: Label
var joystick_origin := Vector2.ZERO
var joystick_active := false
var look_active := false
var last_touch := Vector2.ZERO

func setup(game_ref, player_ref) -> void:
	game = game_ref
	player = player_ref
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	info = Label.new()
	info.position = Vector2(22, 18)
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(info)
	message = Label.new()
	message.text = "FERROVALE  |  Explore, colete e automatize"
	message.position = Vector2(22, 58)
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Color(0.8, 0.87, 0.9))
	root.add_child(message)
	var move_area := TouchScreenButton.new()
	move_area.position = Vector2(120, 560)
	move_area.action = ""
	root.add_child(move_area)
	var jump := Button.new()
	jump.text = "PULAR"
	jump.position = Vector2(1120, 590)
	jump.size = Vector2(120, 70)
	root.add_child(jump)
	jump.pressed.connect(func(): player.velocity.y = 6.0)
	var mine := Button.new()
	mine.text = "COLETAR"
	mine.position = Vector2(980, 500)
	mine.size = Vector2(130, 70)
	root.add_child(mine)
	mine.pressed.connect(_collect)
	var build := Button.new()
	build.text = "CONSTRUIR"
	build.position = Vector2(1120, 500)
	build.size = Vector2(140, 70)
	root.add_child(build)
	build.pressed.connect(_build_machine)

func _process(_delta: float) -> void:
	if game:
		info.text = "FERRO %d   COBRE %d   PEDRA %d" % [game.inventory["Ferro"], game.inventory["Cobre"], game.inventory["Pedra"]]

func _collect() -> void:
	game.inventory["Ferro"] += 1
	message.text = "Minério de ferro coletado."

func _build_machine() -> void:
	if game.inventory["Ferro"] >= 5:
		game.inventory["Ferro"] -= 5
		message.text = "Máquina construída: projeto inicial."
	else:
		message.text = "Necessário: 5 unidades de ferro."
