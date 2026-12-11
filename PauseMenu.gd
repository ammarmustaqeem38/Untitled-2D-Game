extends CanvasLayer

const PLAYER_SCENE_PATH: String = "res://Player.tscn"
const TITLE_SCENE_PATH: String = "res://TitleScreen.tscn"
const MENU_FONT: FontFile = preload("res://fonts/connection_ii/ConnectionII.otf")
const AMUNS_ROOM_SCRIPT_PATH: String = "res://AmunsRoom.gd"
const LIVING_ROOM_SCRIPT_PATH: String = "res://Livingroom.gd"
const MANGI_BAITHAK_SCRIPT_PATH: String = "res://MangiBaithak.gd"

var overlay: Control
var resume_button: Button
var restart_button: Button
var quit_button: Button


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	create_menu_ui()
	overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if overlay.visible:
			close_menu()
		else:
			open_menu()


func open_menu() -> void:
	overlay.visible = true
	get_tree().paused = true
	resume_button.grab_focus()


func close_menu() -> void:
	overlay.visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	close_menu()


func _on_restart_pressed() -> void:
	close_menu()
	restart_game()


func _on_quit_pressed() -> void:
	get_tree().quit()


func restart_game(start_scene_path: String = TITLE_SCENE_PATH) -> void:
	var tree: SceneTree = get_tree()
	var root: Window = tree.root

	# Free the current scene right away so its exit code still sees the old player.
	tree.unload_current_scene()

	# The Player autoload holds all progress (objectives, calls, carried audio),
	# so swap it for a fresh instance before the title screen is added.
	var old_player: Node = root.get_node_or_null("Player")
	if old_player != null:
		old_player.name = "PlayerDiscarded"
		root.remove_child(old_player)
		old_player.queue_free()

	var new_player: Node = load(PLAYER_SCENE_PATH).instantiate()
	new_player.name = "Player"
	root.add_child(new_player)

	reset_story_state()
	tree.change_scene_to_file(start_scene_path)


# Rooms keep one-time story progress in static vars, which outlive their scenes.
func reset_story_state() -> void:
	var amuns_room_script = load(AMUNS_ROOM_SCRIPT_PATH)
	amuns_room_script.zyn_collected = false
	amuns_room_script.chars_collected = false
	var mangi_baithak_script = load(MANGI_BAITHAK_SCRIPT_PATH)
	mangi_baithak_script.c_zone_played = false
	amuns_room_script.mangi_baithak_visited = false
	var living_room_script = load(LIVING_ROOM_SCRIPT_PATH)
	living_room_script.ashfaq_interaction_count = 0


func create_menu_ui() -> void:
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.02, 0.02, 0.02, 0.92)
	panel_style.border_color = Color(0.82, 0.82, 0.8, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_content_margin_all(28.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)

	var title: Label = Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", MENU_FONT)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.82, 0.82, 0.8, 1.0))
	stack.add_child(title)

	resume_button = create_menu_button("Resume", _on_resume_pressed)
	stack.add_child(resume_button)
	restart_button = create_menu_button("Restart", _on_restart_pressed)
	stack.add_child(restart_button)
	quit_button = create_menu_button("Quit (Typical)", _on_quit_pressed)
	stack.add_child(quit_button)

	# Browsers don't let a page close itself, so Quit would do nothing on web.
	if OS.has_feature("web"):
		quit_button.visible = false


func create_menu_button(label_text: String, on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(240.0, 48.0)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", MENU_FONT)
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", Color(0.82, 0.82, 0.8, 1.0))
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.08, 0.08, 1.0)
	var focused: StyleBoxFlat = normal.duplicate()
	focused.bg_color = Color(0.22, 0.22, 0.22, 1.0)
	focused.border_color = Color.WHITE
	focused.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", focused)
	button.add_theme_stylebox_override("focus", focused)
	button.add_theme_stylebox_override("pressed", focused)

	button.pressed.connect(on_pressed)
	return button
