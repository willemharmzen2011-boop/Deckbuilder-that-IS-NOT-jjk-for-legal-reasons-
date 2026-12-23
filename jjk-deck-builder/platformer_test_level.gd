extends Node2D
@onready var enemy: CharacterBody2D = %enemy


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

#this is the endzone the endzone when it is entered i checks for
func _end_zone_1_body_entered(body: Node2D) -> void:
	if body.has_method("die"):
		get_tree().change_scene_to_file("res://Main.tscn")



func _on_death_pit_body_entered(body: Node2D) -> void:
	if body.has_method("die"):
		body.die()



func _end_zone_2_body_entered(body: Node2D) -> void:
	if body.has_method("die"):
		get_tree().change_scene_to_file("res://Main.tscn")
