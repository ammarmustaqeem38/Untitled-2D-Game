extends Area2D

var physics_frames_since_ready: int = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	physics_frames_since_ready += 1


func change_room() -> void:
	get_tree().change_scene_to_file("res://BalconyIdle.tscn")


func _on_body_entered(body: Node2D) -> void:
	# Ignore overlaps from before the player moved to this room's spawn.
	if body.name == "Player" and physics_frames_since_ready >= 3:
		call_deferred("change_room")
