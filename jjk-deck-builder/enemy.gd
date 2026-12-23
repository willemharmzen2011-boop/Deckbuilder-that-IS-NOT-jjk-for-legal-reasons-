extends CharacterBody2D

enum STATE {
	FALL,
	FLOOR,
	TURNING,
	HIT,
	
	
}
@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite


const ENEMY_MOVEMENT_VELOCITY := 250.0
const BASE_ENEMY_DAMAGE := 20.0
const FALL_VELOCITY := 800.0
const FALL_GRAVITY := 1400.0

var target_player: Node2D = null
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
	process_state(delta)
	move_and_slide()

func enemy_take_damage(player):
	current_health -= player.current_player_damage
	if current_health <= 0:
		die()
	

func switch_state(to_state: STATE) -> void:
	var previous_state := active_state
	active_state = to_state

	match active_state:
		STATE.FALL:
			animated_sprite.play("fall")

		STATE.FLOOR:
			# Play walk/idle animation if you have one, e.g. animated_sprite.play("walk")
			velocity.x = ENEMY_MOVEMENT_VELOCITY * facing_direction

		STATE.TURNING:
			set_facing_direction(-facing_direction)
			if is_on_floor():
				switch_state(STATE.FLOOR)
			else:
				switch_state(STATE.FALL)


func process_state(delta: float) -> void:
	match active_state:
		STATE.FALL:
			velocity.y = move_toward(velocity.y, FALL_VELOCITY, FALL_GRAVITY * delta)
			if is_on_floor():
				velocity.y = 0.0
				switch_state(STATE.FLOOR)

		STATE.FLOOR:
			if not is_on_floor():
				switch_state(STATE.FALL)
				return

			if is_on_wall():
				switch_state(STATE.TURNING)
				return

			velocity.x = ENEMY_MOVEMENT_VELOCITY * facing_direction

func set_facing_direction(direction: float) -> void:
	if direction != 0.0:
		facing_direction = signf(direction)
		animated_sprite.flip_h = facing_direction < 0.0
	

func hit(player = null)-> void:
	var victim = player if player != null else target_player
	if victim != null and is_instance_valid(victim) and victim.has_method(player.take_damage):
		victim.take_damage(self)
		if target_player == victim:
			target_player = null
		

func die():
	if current_health < 0:
		animated_sprite.play("death")
		#await animated_sprite.animation_finished
		queue_free()
	
	
