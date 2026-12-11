extends Node2D

const PICKUP_INTERACTION_DISTANCE: float = 90.0
# Node path -> static flag name. Picking either up triggers the green glow and chime.
const PICKUPS: Dictionary = {
	"Props/Zyn": "zyn_collected",
	"Props/Chars": "chars_collected",
}

static var zyn_collected: bool = false
static var chars_collected: bool = false
# The bathroom scene only plays once per run.
static var mangi_baithak_visited: bool = false

var player
# Each entry: { "sprite": Sprite2D, "label": Label, "flag": String }
var pickups: Array = []
var audio_player: AudioStreamPlayer2D
var was_e_pressed: bool = false


func _ready() -> void:
	player = get_node("/root/Player")
	audio_player = get_node("AudioStreamPlayer2D")

	var mangi_baithak_trigger: Area2D = get_node("TriggerMangiBaithak")

	if mangi_baithak_visited:
		mangi_baithak_trigger.monitoring = false
		mangi_baithak_trigger.visible = false
	else:
		mangi_baithak_trigger.body_entered.connect(_on_mangi_baithak_trigger_body_entered)

	player.play_or_resume_scene_audio(audio_player)
	player.move_to_requested_spawn(self, "Spawn")

	for node_path in PICKUPS:
		var sprite: Sprite2D = get_node_or_null(node_path)
		if sprite != null:
			create_pickup(sprite, PICKUPS[node_path])


func _process(_delta: float) -> void:
	update_pickup_interaction()


func _on_mangi_baithak_trigger_body_entered(body: Node2D) -> void:
	if body.name == "Player" and not mangi_baithak_visited:
		mangi_baithak_visited = true
		call_deferred("go_to_mangi_baithak")


func go_to_mangi_baithak() -> void:
	player.carry_scene_audio(audio_player)
	get_tree().change_scene_to_file("res://MangiBaithak.tscn")


func is_collected(flag: String) -> bool:
	return zyn_collected if flag == "zyn_collected" else chars_collected


func mark_collected(flag: String) -> void:
	if flag == "zyn_collected":
		zyn_collected = true
	else:
		chars_collected = true


func create_pickup(sprite: Sprite2D, flag: String) -> void:
	sprite.visible = not is_collected(flag)

	var label: Label = Label.new()
	label.text = "e"
	label.position = sprite.global_position + Vector2(-8.0, -38.0)
	label.visible = false
	label.z_index = 100
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)

	pickups.append({ "sprite": sprite, "label": label, "flag": flag })


func update_pickup_interaction() -> void:
	var e_pressed: bool = Input.is_key_pressed(KEY_E)
	var can_interact: bool = not player.is_interaction_ui_active()
	var nearest = null
	var nearest_distance: float = PICKUP_INTERACTION_DISTANCE

	for pickup in pickups:
		pickup["label"].visible = false
		if is_collected(pickup["flag"]):
			continue
		var distance: float = player.global_position.distance_to(pickup["sprite"].global_position)
		if distance <= nearest_distance:
			nearest = pickup
			nearest_distance = distance

	if nearest != null and can_interact:
		nearest["label"].visible = true

		if e_pressed and not was_e_pressed:
			mark_collected(nearest["flag"])
			nearest["sprite"].visible = false
			nearest["label"].visible = false
			player.start_zyn_glow()

	was_e_pressed = e_pressed
