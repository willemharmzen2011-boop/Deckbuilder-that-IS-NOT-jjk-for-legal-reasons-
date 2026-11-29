extends Node2D
const PAUSE_MENU = preload("res://pause_menu.tscn")
@onready var block_indicator: Label = $ValueLabel
var max_player_health = 70
var player_health = 70 :
	set(value):
		player_health = value
		if health_bar:
			health_bar.value = player_health

var energy_level = 5
var max_energy_level = 5
var max_special_energy_level = 3
var special_energy_level = 3
var pause_screen_open = false

var block = 0 
	

var player_damage = 0
var health_bar: ProgressBar

func _ready() -> void:
	health_bar = get_node_or_null("ProgressBar") as ProgressBar
	
	if health_bar != null:
		health_bar.max_value = max_player_health
		health_bar.value = player_health
	else:
		print("error: couldn't find progressbar node under da playa")
		

	
		
func update_block_indicator():
	block_indicator.text = str(block)

func receive_block(card):
	block += card.block
	
	

func take_damage(player_damage: int):
	print("player took damage! Incoming:", player_damage)
	
	if block > 0:
		if block >= player_damage:
			block -= player_damage
			player_damage = 0
		else:
			player_damage -= block
			block = 0
			
	player_health -= player_damage
	player_health = max(0, player_health)
	player_damage = 0
	
	if player_health <= 0:
		player_die()
	  
func player_die():
	card_manager.combat_finish()
	get_tree().change_scene_to_file("res://respawn_screen.tscn")

func _unhandled_input(event: InputEvent) -> void:
	
	
	if Input.is_action_just_pressed("pause") and pause_screen_open == false:
		var pause_instance = PAUSE_MENU.instantiate()
		var ui_layer = get_tree().current_scene.get_node_or_null("UIContainer")
		if ui_layer:
			pause_screen_open = true
			ui_layer.add_child(pause_instance)
		
		
		 
#func pause_menu_open():
	
func drain_heal(drain_card):
	player_health += drain_card.drained_health
