extends Control

enum DialogueState {
	SHOWING_INTRO,
	AWAITING_CHOICE,
	SHOWING_RESPONSE,
}

const CHOICE_PROMPT: String = "(x) normal response    (c) cunt response    (v) nothingburger"
const AMUNS_ROOM_BATHROOM_DOOR_SPAWN: String = "MangiBaithakReturnSpawn"

const INTRO_LINES: Array[String] = [
	"Hilal: \"Meri potty kon kha raha hai\"",
	"Soma: \"bro put some music on\"",
	"Amin: \"anything but this conversation\"",
	"Soma: \"put on something good then\"",
	"Vago: \"You guys are proper music aficionados\"",
	"Hilal: \"what does that even mean\"",
	"Vago: \"nothing\"",
	"Amin: \"Vago tu laga phir, you're so smart\"",
	"Soma: \"haan Vago, say something\"",
]

# X: Vago is polite and helpful, which is so out of character that he desyncs.
const NORMAL_ROUTE_LINES: Array[String] = [
	"Vago: \"Sure, I'll put something on. Any requests?\"",
	"Hilal: \"...what\"",
	"Amin: \"why is he talking like that\"",
	"Vago: \"I just want everyone to have a nice time.\"",
	"Soma: \"Vago blink twice if you need help\"",
	"Hilal: \"this is not Vago\"",
]

# C: Vago antagonises everyone, it escalates, and he ragequits.
const CUNT_ROUTE_LINES: Array[String] = [
	"Vago: \"Fuck you guys, kill yourself\"",
	"Soma: \"bhai what did we even do\"",
	"Hilal: \"it was literally about music\"",
	"Amin: \"tu hamesha aisa kyun karta hai\"",
	"Vago: \"because you're all annoying\"",
	"Soma: \"then leave\"",
	"Vago: \"gladly\"",
	"*Vago ragequits the bathroom*",
]

# V: Vago says something useless, they talk around him, and he ragequits.
const NOTHINGBURGER_ROUTE_LINES: Array[String] = [
	"Vago: \"did you know pigeons can't sweat\"",
	"Soma: \"...ok\"",
	"Amin: \"anyway. Hilal, about your potty\"",
	"Hilal: \"I'm telling you someone's eating it\"",
	"Soma: \"who would even eat it\"",
	"Vago: \"I can't think\"",
	"Amin: \"nobody asked you to\"",
	"Hilal: \"the potty chor is in this room\"",
	"Vago: \"I'm out\"",
	"*Vago ragequits the bathroom*",
]

const DESYNC_CREDITS_SCENE_PATH: String = "res://DesyncCredits.tscn"
const C_ZONE_SOUND: AudioStream = preload("res://Audio/C-zone.mp3")

# Plays the first time this dialogue is triggered in each run; reset on restart/replay.
static var c_zone_played: bool = false

var player
var dialogue_text: Label
var choice_text: Label
var dialogue_state: int = DialogueState.SHOWING_INTRO
var dialogue_index: int = 0
var selected_route_lines: Array[String] = []
var selected_route_ends_game: bool = false
var is_returning: bool = false


func _ready() -> void:
	player = get_node("/root/Player")
	dialogue_text = get_node("DialoguePanel/DialogueText")
	choice_text = get_node("DialoguePanel/ChoiceText")
	player.set_cutscene_state(true)
	play_c_zone_once()
	dialogue_state = DialogueState.SHOWING_INTRO
	dialogue_index = 0
	show_current_intro_line()


func play_c_zone_once() -> void:
	if c_zone_played:
		return

	c_zone_played = true
	var c_zone_player: AudioStreamPlayer = AudioStreamPlayer.new()
	c_zone_player.name = "CZonePlayer"
	c_zone_player.stream = C_ZONE_SOUND
	add_child(c_zone_player)
	c_zone_player.play()


func _exit_tree() -> void:
	if player != null:
		player.set_cutscene_state(false)


func _unhandled_input(event: InputEvent) -> void:
	if is_returning or not (event is InputEventKey):
		return

	var key_event: InputEventKey = event as InputEventKey

	if not key_event.pressed or key_event.echo:
		return

	if dialogue_state == DialogueState.AWAITING_CHOICE:
		select_choice(key_event.keycode)
	elif key_event.keycode == KEY_X:
		advance_dialogue()


func select_choice(keycode: int) -> void:
	if dialogue_state != DialogueState.AWAITING_CHOICE:
		return

	match keycode:
		KEY_X:
			start_route(NORMAL_ROUTE_LINES, true)
		KEY_C:
			start_route(CUNT_ROUTE_LINES, false)
		KEY_V:
			start_route(NOTHINGBURGER_ROUTE_LINES, false)


func start_route(lines: Array[String], ends_game: bool) -> void:
	selected_route_lines = lines
	selected_route_ends_game = ends_game
	dialogue_index = 0
	dialogue_state = DialogueState.SHOWING_RESPONSE
	show_current_route_line()


func advance_dialogue() -> void:
	match dialogue_state:
		DialogueState.SHOWING_INTRO:
			if dialogue_index < INTRO_LINES.size() - 1:
				dialogue_index += 1
				show_current_intro_line()

		DialogueState.SHOWING_RESPONSE:
			if dialogue_index < selected_route_lines.size() - 1:
				dialogue_index += 1
				show_current_route_line()
			elif selected_route_ends_game:
				go_to_desync_credits()
			else:
				return_to_amuns_room()


func show_current_intro_line() -> void:
	var is_last_line: bool = dialogue_index == INTRO_LINES.size() - 1
	show_dialogue(INTRO_LINES[dialogue_index], CHOICE_PROMPT if is_last_line else "x: next")

	if is_last_line:
		dialogue_state = DialogueState.AWAITING_CHOICE


func show_current_route_line() -> void:
	var is_last_line: bool = dialogue_index == selected_route_lines.size() - 1
	var footer: String = "x: next"

	if is_last_line and not selected_route_ends_game:
		footer = "x: leave"

	show_dialogue(selected_route_lines[dialogue_index], footer)


func go_to_desync_credits() -> void:
	is_returning = true
	get_tree().change_scene_to_file(DESYNC_CREDITS_SCENE_PATH)


func return_to_amuns_room() -> void:
	is_returning = true
	player.request_scene_spawn(AMUNS_ROOM_BATHROOM_DOOR_SPAWN)
	get_tree().change_scene_to_file("res://AmunsRoom.tscn")


func show_dialogue(line: String, footer: String) -> void:
	dialogue_text.text = line
	choice_text.text = footer
