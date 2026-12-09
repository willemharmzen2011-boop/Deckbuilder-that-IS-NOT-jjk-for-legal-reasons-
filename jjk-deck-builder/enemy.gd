extends CharacterBody2D

enum STATE {
	FALL,
	FLOOR,
	TURNING,
	HIT,
	
	
}

const ENEMY_MOVEMENT_VELOCITY := 250.0
const BASE_ENEMY_DAMAGE := 20.0

var enemy_health = 100
var active_state := STATE.FALL
var double_jump_avalable := false
var facing_direction := 1.0
var saved_position := Vector2.ZERO

var current_health := 100
var current_player_damage = BASE_ENEMY_DAMAGE

func _ready() -> void:
	switch_state(active_state)
	

func _physics_process(delta: float) -> void:
	process_state()
	move_and_slide()


#this state lets the game switch to other states and you can define what each state does upon switching almost like a _ready function
func switch_state(to_state: STATE) -> void:
	
	#creates a variable that defines the previous state when
	var previous_state := active_state
	active_state = to_state
	
	# where i put the stuff that needs to happen when the state is switched to
	match active_state:
		
		STATE.FLOOR:
			if is_on_floor():
				velocity.x = ENEMY_MOVEMENT_VELOCITY * facing_direction

func process_state():
	pass
