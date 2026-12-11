extends Control

const REPLAY_SCENE_PATH: String = "res://main.tscn"
const MUSIC_PATH_FORMAT: String = "res://Audio/DesyncCredits%d.mp3"
const MUSIC_TRACK_COUNT: int = 5
const TITLE_FONT: FontFile = preload("res://fonts/xolonium/xolonium-fonts-4.1/ttf/Xolonium-Bold.ttf")
const BODY_FONT: FontFile = preload("res://fonts/xolonium/xolonium-fonts-4.1/ttf/Xolonium-Regular.ttf")

const HOLD_SECONDS: float = 2.5
const SCROLL_SPEED: float = 42.0
const ROLL_WIDTH: float = 720.0
const STAR_COUNT: int = 170
const STAR_PARALLAX: float = 0.18

const CREDITS: Array = [
	["Directed by", "Ammar"],
	["Written by", "Ammar"],
	["Game Design", "Ammar"],
	["Programming", "Ammar"],
	["Art & Sprites", "Ammar"],
	["Animation", "Ammar"],
	["Music Supervision", "Ammar"],
	["Sound Design", "Ammar"],
	["Vago", "Ammar"],
	["Soma", "Ammar"],
	["Amin", "Ammar"],
	["Hilal", "Ammar"],
	["Potty Investigation", "Ammar"],
	["Zyn Placement", "Ammar"],
	["Desync Coordinator", "Ammar"],
	["Catering", "Ammar"],
	["Quality Assurance", "Ammar"],
	["Special Thanks", "Ammar"],
]

const WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const GREY: Color = Color(0.62, 0.62, 0.62, 1.0)
const DIM: Color = Color(0.38, 0.38, 0.38, 1.0)

# Counts failures for the whole session, so each desync picks the next track.
static var desync_count: int = 0

var player
var roll: VBoxContainer
var replay_prompt: Label
var music: AudioStreamPlayer
var stars: Array = []
var elapsed: float = 0.0
var scroll_offset: float = 0.0
var is_leaving: bool = false


func _ready() -> void:
	desync_count += 1
	player = get_node("/root/Player")
	player.set_cutscene_state(true)
	pause_carried_audio(true)

	set_anchors_preset(Control.PRESET_FULL_RECT)
	create_stars()
	create_roll()
	create_replay_prompt()
	start_music()
	reset_roll_position()


func _exit_tree() -> void:
	if player != null:
		player.set_cutscene_state(false)


func _process(delta: float) -> void:
	elapsed += delta
	replay_prompt.modulate.a = 0.45 + 0.55 * abs(sin(elapsed * 2.2))

	if elapsed > HOLD_SECONDS:
		scroll_offset += SCROLL_SPEED * delta
		roll.position.y -= SCROLL_SPEED * delta

		# Once everything has rolled off the top, start again from the bottom.
		if roll.position.y + roll.size.y < 0.0:
			roll.position.y = size.y

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if is_leaving or not (event is InputEventKey):
		return

	var key_event: InputEventKey = event as InputEventKey

	if key_event.pressed and not key_event.echo and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		replay()


func replay() -> void:
	is_leaving = true
	music.stop()
	var pause_menu = get_node_or_null("/root/PauseMenu")

	# Replaying starts a fresh run from Vago's bedroom. Deferred, because
	# restarting frees this scene.
	if pause_menu != null:
		pause_menu.restart_game.call_deferred(REPLAY_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(REPLAY_SCENE_PATH)


func pause_carried_audio(is_paused: bool) -> void:
	if player.carried_audio_player != null:
		player.carried_audio_player.stream_paused = is_paused


func start_music() -> void:
	var track: int = (desync_count - 1) % MUSIC_TRACK_COUNT + 1
	music = AudioStreamPlayer.new()
	music.name = "CreditsMusic"
	music.stream = load(MUSIC_PATH_FORMAT % track)
	music.finished.connect(music.play)
	add_child(music)
	music.play()


func reset_roll_position() -> void:
	var view_size: Vector2 = get_viewport_rect().size
	roll.reset_size()
	roll.position = Vector2((view_size.x - ROLL_WIDTH) * 0.5, view_size.y * 0.32)


func create_roll() -> void:
	roll = VBoxContainer.new()
	roll.name = "CreditsRoll"
	roll.custom_minimum_size = Vector2(ROLL_WIDTH, 0.0)
	roll.add_theme_constant_override("separation", 6)
	add_child(roll)

	roll.add_child(create_label("Desynchronized!", TITLE_FONT, 56, WHITE))
	roll.add_child(create_label("that's not what vago would do, idiot.", BODY_FONT, 22, GREY))
	add_spacer(220.0)

	for entry in CREDITS:
		roll.add_child(create_label(String(entry[0]).to_upper(), BODY_FONT, 15, DIM))
		roll.add_child(create_label(entry[1], TITLE_FONT, 30, WHITE))
		add_spacer(34.0)

	add_spacer(160.0)
	roll.add_child(create_label("A GAME BY", BODY_FONT, 15, DIM))
	roll.add_child(create_label("Ammar", TITLE_FONT, 44, WHITE))
	add_spacer(120.0)
	roll.add_child(create_label("no one else helped.", BODY_FONT, 16, DIM))
	add_spacer(200.0)


func add_spacer(height: float) -> void:
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	roll.add_child(spacer)


func create_label(text: String, font: FontFile, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func create_replay_prompt() -> void:
	replay_prompt = Label.new()
	replay_prompt.name = "ReplayPrompt"
	replay_prompt.text = "press enter to replay"
	replay_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	replay_prompt.anchor_left = 1.0
	replay_prompt.anchor_right = 1.0
	replay_prompt.offset_left = -420.0
	replay_prompt.offset_right = -28.0
	replay_prompt.offset_top = 22.0
	replay_prompt.offset_bottom = 52.0
	replay_prompt.add_theme_font_override("font", BODY_FONT)
	replay_prompt.add_theme_font_size_override("font_size", 18)
	replay_prompt.add_theme_color_override("font_color", WHITE)
	add_child(replay_prompt)


func create_stars() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026

	for i in STAR_COUNT:
		stars.append({
			"position": Vector2(rng.randf(), rng.randf()),
			"radius": rng.randf_range(0.6, 1.8),
			"phase": rng.randf() * TAU,
			"speed": rng.randf_range(0.6, 2.4),
		})


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	draw_stars()


func draw_stars() -> void:
	for star in stars:
		var star_position: Vector2 = star["position"] * size
		star_position.y = fposmod(star_position.y - scroll_offset * STAR_PARALLAX, size.y)
		var twinkle: float = 0.35 + 0.65 * abs(sin(elapsed * star["speed"] + star["phase"]))
		draw_circle(star_position, star["radius"], Color(1.0, 1.0, 1.0, twinkle))

