extends CharacterBody2D
#my state list :3
enum STATE {
	FALL,
	FLOOR,
	JUMP,
	DOUBLE_JUMP,
	FLOAT,
	LEDGE_CLIMB,
	LEDGE_JUMP,
	WALL_SLIDE,
	WALL_JUMP,
	WALL_CLIMB,
	DASH,
	TURNING,
	LOOK_UP,
	LOOK_DOWN,
	SLASH,
	SLASH_UP,
	SLASH_DOWN,
	
	
}

#all my constants
const FALL_GRAVITY := 1400.0
const FALL_VELOCITY := 700.0
const WALK_VELOCITY := 300.0
const JUMP_VELOCITY :=- 700.0
const JUMP_DECELERATION := 1500.0
const DOUBLE_JUMP_VELOCITY := -650.0
const WING_FLOAT_GRAVITY := 200.0
const WING_FLOAT_VELOCITY := 110.0
const WING_FLOAT_ACCELERATION := 700.0
const LEDGE_JUMP_VELOCITY := -500.0
const WALL_SLIDE_GRAVITY := 300.0
const WALL_SLIDE_VELOCITY := 500.0
const WALL_JUMP_LENGTH := 60.0
const WALL_JUMP_VELOCITY := -500.0
const WALL_CLIMB_VELOCITY := -400.0
const WALL_CLIMB_LENGTH := 90.0
const DASH_LENGTH := 80.0
const DASH_VELOCITY := 800.0
const SPRINT_VELOCITY := 500.0
const SPRINT_ACCELERATION := 1800.0
const BASE_PLAYER_DAMAGE := 30.0
const BASE_MAX_PLAYER_HEALTH := 100.0
const DOWN_HIT_BOUNCE_VELOCITY := -450.0
const HIT_AREA_X := 75.0
const SLASH_DURATION := 0.15
#my player component tags
@onready var player_collider: CollisionShape2D = %PlayerCollider
@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite
@onready var sprite_2d: Sprite2D = %Sprite2D
@onready var coyote_timer: Timer = %CoyoteTimer
@onready var float_cooldown: Timer = %FloatCooldown
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var wall_slide_ray_cast: RayCast2D = %WallSlideRayCast
@onready var dash_cooldown: Timer = %DashCooldown
@onready var hit_area: Area2D = %HitArea
@onready var hit_down_area: Area2D = %HitDownArea
@onready var hit_up_area: Area2D = %HitUpArea

#var list
var target_enemy: Node2D = null
var active_state := STATE.FALL
var double_jump_avalable := false
var facing_direction := 1.0
var saved_position := Vector2.ZERO
var can_dash := false
var dash_jump_buffer := false
var is_sprinting := false
var current_health := 100
var current_player_damage = BASE_PLAYER_DAMAGE
var hit_down_avalable = false
var hit_up_avalable = false
var hit_avalable
var slash_timer := 0.0

func _ready() -> void:
	switch_state(active_state)
	ledge_climb_ray_cast.add_exception(self)

func _physics_process(delta: float) -> void:
	process_state(delta)
	move_and_slide()


#this state lets the game switch to other states and you can define what each state does upon switching almost like a _ready function
func switch_state(to_state: STATE) -> void:
	
	#creates a variable that defines the previous state when
	var previous_state := active_state
	active_state = to_state
	
	# where i put the stuff that needs to happen when the state is switched to
	match active_state:
		
		#this is the state that is called to preform the act of falling
		STATE.FALL:
			#checks if the previous state wasn't STATE.DOUBLE_JUMP using the previous state var
			if previous_state != STATE.DOUBLE_JUMP:
			#if so play the fall animation
				animated_sprite.play("fall")
			
			#checks if the previous state was STATE.FLOOR
			if previous_state == STATE.FLOOR:
				#if so start the coyote timer 
				#this timer dictates the abount of time you can be in the air for before you lose the ablity to jump without using the double_jump
				coyote_timer.start()
		
		#the state that is called for when the player is on solid ground
		STATE.FLOOR:
			double_jump_avalable = true
			can_dash = true
		#used for jumping
		STATE.JUMP:
			#plays the jump animation
			animated_sprite.play("jump")
			#sets the players y velocity to the default jump velocity
			velocity.y = JUMP_VELOCITY
			#it then stops the coyote timer
			coyote_timer.stop()
		
		#state that handles the second jump
		STATE.DOUBLE_JUMP:
			#plays double jump animation
			animated_sprite.play("double_jump")
			#it then sets the y velocity to the double jumps default velocity which is slightly lower than the normal jump
			velocity.y = DOUBLE_JUMP_VELOCITY
			#after it has used its jump it sets double_jump_avalable to false
			double_jump_avalable = false
			#along with the is_sprinting
			is_sprinting = false
			
			#this is the state that is called to preform the act of falling gracefully
		STATE.FLOAT:
			#checks the float states cooldown timer if it is equal or less than 0
			if float_cooldown.time_left > 0:
				#if the cooldown is done set the active state to the previous state and return it to the caller
				active_state = previous_state
				return
			#if the previous state was not STATE.TURNING play the float animation
			if previous_state != STATE.TURNING:
				animated_sprite.play("float")
			#also set the y velocity  to 0 on  its start you pause and then begin to float giving it a sence of air resistance
			velocity.y = 0
			#then set sprinting to false
			is_sprinting = false
		
		# the state that is used for ledge climbing using ray casts
		STATE.LEDGE_CLIMB:
			#play the ledge climb animation
			animated_sprite.play("ledge_climb")
			#apply the saved_position as our velocity
			velocity = Vector2.ZERO
			#then set the global position to the raycast's collison point on y
			global_position.y = ledge_climb_ray_cast.get_collision_point().y
			#then you can also set double_jump_avalable to true because the player has "touched a surface"
			double_jump_avalable = true
			
		#the state that lets you jump cancel during STATE.LEDGE_CLIMB
		STATE.LEDGE_JUMP:
			#play the double jump animation because im going to be lazy
			animated_sprite.play("double_jump")
			# jumps by setting the y velocity to the ledge jump velocity thrusting the player into the air again
			velocity.y = LEDGE_JUMP_VELOCITY
			#sets can dash to true but is sprinting to false (I am sorry i cant remember my direct reasoning here)
			can_dash = true
			is_sprinting = false
		
		#state that lets you wall slide
		STATE.WALL_SLIDE:
			#plays the wall_slide animation
			animated_sprite.play("wall_slide")
			# sets the velocity to zero before sliding  down to simulated the impact against the wall
			velocity.y = 0
			#we then set double jump and can dash to true because the wall counts as a surface
			double_jump_avalable = true
			can_dash = true
			#but scince we are in the air we cant sprint
			is_sprinting = false
		
		#state to let the player jump off walls
		STATE.WALL_JUMP:
			#play the wall_jump animation
			animated_sprite.play("wall_jump")
			#then at the same time set the  players y velocity to the wall_jump_velocity const to launch the player up when they jump
			velocity.y = WALL_JUMP_VELOCITY
			#this automatically turns the player away from the wall so that he jumps away from the wall
			set_facing_direction(-facing_direction)
			#saves the position to saved_positio 
			saved_position = position
			
		#used for almost dashing/jumping straight up against the walls 
		STATE.WALL_CLIMB:
			#plays the wall climb animation
			animated_sprite.play("wall_climb")
			#sets the y velocity to y in turn moving the player up the wall
			velocity.y = WALL_CLIMB_VELOCITY
			#saves the position to saved_position
			saved_position = position
		
		#used for rapidly boosting the player forward for a very short period of time
		STATE.DASH:
			 #checks if the dash_cooldown is equal to or higher than 0
			if dash_cooldown.time_left > 0:
				#if so set active state to hte previous state and return it to the caller
				active_state = previous_state
				return
			
			#play the dash animation 
			animated_sprite.play("dash")
			#and set  the y velocity to 0 so if you jumped or were falling you stop and then dash and whenthat is done set the direction you face to the direction you input is in
			velocity.y = 0
			set_facing_direction(signf(Input.get_axis("move_left", "move_right")))
			#the x velocity is set to dash velocity but it is multiplyed by facing direction which is either positive or negitive meaning left or right or smth
			velocity.x = facing_direction * DASH_VELOCITY
			#save position to saved_position
			saved_position = position
			#checks if the player is still on a surface so they cant dash forever 
			can_dash = previous_state == STATE.FLOOR or previous_state == STATE.WALL_SLIDE
			#sets the jump dash buffer to false
			dash_jump_buffer = false
	
		#state for turning here it updates the facing direction
		STATE.TURNING:
			set_facing_direction(-facing_direction)
		
		#state that looks up which is mostly visual but is used for transitioning to the hitting states
		STATE.LOOK_UP:
			#plays animation transition for looking up
			animated_sprite.play("look_up_transition")
		# state that looks down which is mostly a visual thing but is used for transitioning to the hitting states
		STATE.LOOK_DOWN:
			#plays the transition animation for looking up
			animated_sprite.play("look_down_transition")
			
		
		#SLASH SECTION/ATTACK SECTION
		
		# this is your primary attack for things strait infront of you
		STATE.SLASH:
			slash_timer = SLASH_DURATION
			if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("slash"):
				animated_sprite.play("slash")
			#plays the slash animation and then turns the hit area on to detect
			hit_enemies_this_swing.clear()
			animated_sprite.play("slash")
			hit_area.monitoring = true
			hit_up_area.monitoring = false
			hit_down_area.monitoring = false
		#this is a branch of the basic attack where you hit up abouve you
		STATE.SLASH_UP:
			slash_timer = SLASH_DURATION
			if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("up_slash"):
				animated_sprite.play("up_slash")
			#plays the upslash animation then turns on the hit up area
			hit_enemies_this_swing.clear()
			animated_sprite.play("up_slash")
			hit_up_area.monitoring = true
			hit_down_area.monitoring = false
			hit_area.monitoring = false
		#this is another branch of the basic attack where you hit beneath you
		STATE.SLASH_DOWN:
			slash_timer = SLASH_DURATION
			if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("down_slash"):
				animated_sprite.play("down_slash")
			#plays the animated sprite and then activates the hit down area monitor
			hit_enemies_this_swing.clear()
			animated_sprite.play("down_slash")
			hit_down_area.monitoring = true
			hit_up_area.monitoring = false
			hit_area.monitoring = false
			


# this is all that happens in each state after
func process_state(delta:float) ->void:
	#this is the match statement that forms the body of the state machine it checks which state your in and then does its things
	match active_state:
		#if your in the fall state the player must
		STATE.FALL:
			#sets y velocity  to move toward the fall velocity which is essentually the terminal velocity
			velocity.y = move_toward(velocity.y, FALL_VELOCITY, FALL_GRAVITY * delta)
			#if the player is sprinting call handle_sprint() other wised just call handle_movement() for normal walking
			if is_sprinting:
				handle_sprint(delta)
			else:
				handle_movement()
			#if hes on the floor switch the state to the floor state
			if is_on_floor():
				switch_state(STATE.FLOOR)
			#otherwise if the jump button is pressed the player should
			elif Input.is_action_just_pressed("jump"):
				#a check if the cotote_timer (think floating over a edge like wile coyote) is equal or more than 0 and if so switch to jump
				if coyote_timer.time_left > 0:
					switch_state(STATE.JUMP)
				#b  check if theres a avalable double jump and then switch to the double_jump state
				elif double_jump_avalable:
					switch_state(STATE.DOUBLE_JUMP)
				#c just switch to dloat if nothing else happens
				else:
					switch_state(STATE.FLOAT)
			#otherwise if the input is facing towards the dege and theres space switch to ledge climb
			elif is_input_toward_facing() and is_ledge() and is_space():
				switch_state(STATE.LEDGE_CLIMB)
			#otherwise if player is walking into the wall and the player can waall slide switch to wall silde
			elif is_input_toward_facing() and can_wall_slide():
				switch_state(STATE.WALL_SLIDE)
			#otherwise if the sprint button is pressed and you can dash switch to dash
			elif Input.is_action_pressed("sprint") and can_dash:
				switch_state(STATE.DASH)
			#otherwise if the w button (look_up button) is pressed switch to look_up state
			elif Input.is_action_pressed("look_up"):
				switch_state(STATE.LOOK_UP)
			#other wise if the s button (look_down button) switch to look down
			elif Input.is_action_pressed("look_down"):
				switch_state(STATE.LOOK_DOWN)
			#otherwise if the hit button is clicked  and 
			elif Input.is_action_just_pressed("hit"):
				#a you also held down look up then you switch to slash up
				if Input.is_action_pressed("look_up"):
					switch_state(STATE.SLASH_UP)
				#b you also pressed look_down then you switch to slash_down
				elif Input.is_action_pressed("look_down"):
					switch_state(STATE.SLASH_DOWN)
				#c you do nothing else you just switch to the normal slash state
				else:
					switch_state(STATE.SLASH)
		
		#if your in the floor state the player must do this it also handles its transitions
		STATE.FLOOR:
			#if the player is sprinting play sprint and handle the sprint
			if is_sprinting:
				animated_sprite.play("sprint")
				handle_sprint(delta)
			#otherwise you can
			else:
				#a check if you get a movement input play the walk animation and handle movement
				if Input.get_axis("move_left", "move_right"):
					animated_sprite.play("walk")
					handle_movement()
				#b check if look up button (w) was pressed and if it was switch to the look_up state
				elif Input.is_action_pressed("look_up"):
					switch_state(STATE.LOOK_UP)
				#c check if the look down button (s) was pressed and if it was switch to the look_down state
				elif Input.is_action_pressed("look_down"):
					switch_state(STATE.LOOK_DOWN)
				#d check if nothing else is happening and if so play the idle animation and handle movement incase we need to walk
				else:
					animated_sprite.play("idle")
					handle_movement()
				
				
			# if he is not on the floor switch_state to fall
			if not is_on_floor():
				switch_state(STATE.FALL)
			#otherwise if the jump button is pressed switch to the jump state
			elif Input.is_action_just_pressed("jump"):
					switch_state(STATE.JUMP)
			#otherwise if the sprint is pressed switch to the dash state
			elif Input.is_action_just_pressed("sprint"):
				switch_state(STATE.DASH)
				#otherwise if hes sprinting and the input is agains the direction you are moving switch to turning state
			elif is_sprinting and is_input_against_facing():
				switch_state(STATE.TURNING)
			#otherwise if the hit button is pressed we can either:
			elif Input.is_action_just_pressed("hit"):
				#a check if look up button (w) is pressed if so switch to slash up state
				if Input.is_action_pressed("look_up"):
					switch_state(STATE.SLASH_UP)
				#b check if the look down button (s) is pressed if so switch to  the slash down state
				elif Input.is_action_pressed("look_down"):
					switch_state(STATE.SLASH_DOWN)
				#c if no other inputs happen just switch to the normal slash state
				else:
					switch_state(STATE.SLASH)
			
		#The area that handles all of the jumping and its transitions
		STATE.JUMP, STATE.DOUBLE_JUMP, STATE.LEDGE_JUMP, STATE.WALL_JUMP:
			#im 90% sure that this just gets the player to jump with a good feel of momentum
			velocity.y = move_toward(velocity.y, 0, JUMP_DECELERATION * delta)
			#if the state that we are in is wall_jump then we can set the wall push off distance to our pos x - the saved pos x
			if active_state == STATE.WALL_JUMP:
				var distance := absf(position.x - saved_position.x)
				#if the player has moved more horizontally than the walljump length or if you can wall slide then switch to the jump state again
				if distance >= WALL_JUMP_LENGTH or can_wall_slide():
					active_state = STATE.JUMP
				#otherwise just handle the way the player faces
				else:
					handle_movement(facing_direction)
			#if the player is sprinting handle sprint
			if is_sprinting:
				handle_sprint(delta)
			#otehrwise if your in the wall jumpstate
			elif active_state!= STATE.WALL_JUMP:
				handle_movement()
			# if you released jump set the velocity to 0 and swithc to the fall state so you fall when you release the jump button for a presice jump
			if Input.is_action_just_released("jump") or velocity.y >= 0:
				velocity.y = 0
				switch_state(STATE.FALL)
			#but if you are jumping instead then switch to double jump
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.DOUBLE_JUMP)
			# or if you press sprint instead and you can dash then you switch to the dash state
			elif Input.is_action_just_pressed("sprint") and can_dash:
				switch_state(STATE.DASH)
			#otherwise if we press the hit button then we:
			elif Input.is_action_just_pressed("hit"):
				#a check if look up (w) is pressed then switch to the slash up state
				if Input.is_action_pressed("look_up"):
					switch_state(STATE.SLASH_UP)
				#b check if look down (s) was pressed and if it was then switch to the slash down state
				elif Input.is_action_pressed("look_down"):
					switch_state(STATE.SLASH_DOWN)
				#c if nothing else is done just switch to normal slash
				else: 
					switch_state(STATE.SLASH)
		#the thing that handles floating and its tranitions
		STATE.FLOAT:
			#when this state is active set the fall speed to the float values to make the player fall slower
			velocity.y = move_toward(velocity.y, WING_FLOAT_VELOCITY, WING_FLOAT_GRAVITY * delta)
			#and i beleive this is what makes they floaty turn
			handle_movement(0, WALK_VELOCITY, WING_FLOAT_ACCELERATION * delta)
			# if the players on the floor then switch to the floor state
			if is_on_floor():
				switch_state(STATE.FLOOR)
			#otherwise if the jump button is released you need to start the float cooldown and then start falling by switching to STATE.FLOOR
			elif Input.is_action_just_released("jump"):
				float_cooldown.start()
				switch_state(STATE.FALL)
			#if while your floating your facing the wall and there is space then climb by switching to STATE.LEDGE_CLIMB
			elif is_input_toward_facing() and is_ledge() and is_space():
				switch_state(STATE.LEDGE_CLIMB)
			# or if your facing the wall and you can wall slide, wall slide by switching the state to STATE.WALL_SLIDE
			elif is_input_toward_facing() and can_wall_slide():
				switch_state(STATE.WALL_SLIDE)
			# but if sprint is pressed and you can dash, dash by switching the state to STATE.DASH
			elif Input.is_action_just_pressed("sprint") and can_dash:
				switch_state(STATE.DASH)
			#otherwise you can check for the hit button but if
			elif Input.is_action_just_pressed("hit"):
				#A look_up is also pressed down hit up by switching the state to STATE.SLASH_UP
				if Input.is_action_pressed("look_up"):
					switch_state(STATE.SLASH_UP)
				#B look_down is also pressed down  hit down by switching the state to STATE.SLASH_DOWN
				elif Input.is_action_pressed("look_down"):
					switch_state(STATE.SLASH_DOWN)
				#C nothing else is pressed so just do a normal slash by switching to STATE.SLASH
				else:
					switch_state(STATE.SLASH)
		#this handles the logic for the mantle thingy and its transitions
		STATE.LEDGE_CLIMB:
			
			is_sprinting = Input.is_action_pressed("sprint")
			
			#if the animation isnt playing start to play the idle animation and then you set the offset tothe ledge climb offset
			if not animated_sprite.is_playing():
				animated_sprite.play("idle")
				var offset := ledge_climb_offset()
			#then times the offset of the players x coords times the direction he faces to move him in the correct direction
			#and then add the position and the offset together to actually move it
				offset.x *= facing_direction
				position += offset
				#then switch to the floor state by switching to STATE.FLOOR
				switch_state(STATE.FLOOR)
			#if jump is pressed while climbing get the frame the animation is on and push the player away from that ledge
			#based on the number of frames that came before they pressed the jump button and then switch to the jump state
			elif Input.is_action_just_pressed("jump"):
				var progress := inverse_lerp(0, animated_sprite.sprite_frames.get_frame_count("ledge_climb"), animated_sprite.frame)
				var offset := ledge_climb_offset()
				offset.x *= facing_direction * progress
				position += offset
				switch_state(STATE.LEDGE_JUMP)
		
		#this state handles the wall sliding ability in game and its transitions
		STATE.WALL_SLIDE:
			#set the y velocity to move towards the max sliding velocity overtime and them handle
			velocity.y = move_toward(velocity.y, WALL_SLIDE_VELOCITY, WALL_SLIDE_GRAVITY * delta)
			handle_movement()
			#if hes on the floor switch to the floor state  which is STATE.FLOOR
			if is_on_floor():
				switch_state(STATE.FLOOR)
			#but if  he is at a ledge and he has space then he should ledge climb by changing hgis state to STATE.FLOOR 
			elif is_ledge() and is_space():
				switch_state(STATE.LEDGE_CLIMB)
			#or if the player cant wall slide then switch to STATE.FALL
			elif not can_wall_slide():
				switch_state(STATE.FALL)
			# otherwise if jump is pressed during the wall slide start the wall jump by switching to STATE.WALL_JUMP
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.WALL_JUMP)
				#or you can check if the sprint button was pressed and on top of that if the player is dashing towards the wall 
				#start the wall climb by switching to STATE.WALL_CLIMB
			elif Input.is_action_just_pressed("sprint"):
				if is_input_toward_facing():
					switch_state(STATE.WALL_CLIMB)
				#but if only sprint was pressed turn the player around by timesign the facing direction by a negative number turning it around
				#then switch to STATE.DASH
				else:
					set_facing_direction(-facing_direction)
					switch_state(STATE.DASH)
					
				
		#state that handles the wall climbing and its transitions 
		STATE.WALL_CLIMB:
			#creates a value for tracking the players distance from their previous jump point distance which works by
			#taking the players save position from earlier and minusing it from your y position  and if the players
			
			var distance := absf(position.y - saved_position.y)
			# if the distance is further than the wall_climb_length ooooooooooor  you are on the ceiling then set the y velocity to 0 
			#so the player stops moving up aand switch to the wall slide state by changing the state to STATE.WALL_SLIDE
			if distance >= WALL_CLIMB_LENGTH or is_on_ceiling():
				velocity.y = 0
				switch_state(STATE.WALL_SLIDE)
			#or if theres a ledge do a ledge jump by switching to STATE.LEDGE_JUMP
			elif is_ledge():
				switch_state(STATE.LEDGE_JUMP)
			
			#this state is in control of the dash and its transitions
		STATE.DASH:
			#is_sprinting is true when sprint is pressed down
			is_sprinting = Input.is_action_pressed("sprint")
			# after dash starts it starts the cooldown
			dash_cooldown.start()
			#if the player is on the floor start the coyote timer so that you have a little window of time to jump after you
			#leave the ground
			if is_on_floor():
				coyote_timer.start()
			#if jump was just pressed the dash buffer is set to true 
			if Input.is_action_just_pressed("jump"):
				dash_jump_buffer = true 
			#creates a value for tracking the players distance from their previous point distance which works by
			#taking the players save position from earlier and minusing it from your x position  and if the players
			var distance := absf(position.x - saved_position.x)
			#if the distance is further than the DASH_LENGTH  oorrrr yousa are on da roof
			if distance >= DASH_LENGTH or signf(get_last_motion().x) != facing_direction:
				#A check if the dash bumper is true and the player time left is greater than 0 then yousa can changea da state to STATE.JUMP to jump
				if dash_jump_buffer and coyote_timer.time_left > 0:
					switch_state(STATE.JUMP)
				#B check if hes on the floor and if thats true the switch to the floor by switching to STATE.FLOOR 
				elif is_on_floor():
					switch_state(STATE.FLOOR)
				#C if nothing else is pressed start falling by switching to STATE.FALL
				else: 
					switch_state(STATE.FALL)
			#check if theres a ledge and if there is space and if that is so then start a ledge climb by switching to STATE.LEDGE_CLIMB
			elif is_ledge() and is_space():
				switch_state(STATE.LEDGE_CLIMB)
			#check if the player can wall slide if if you can... guess what... WALL SLIDE!!!!!!!!!!!!!!!!!!! 
			#by switching to STATE.WALL_SLIDE
			elif can_wall_slide():
				switch_state(STATE.WALL_SLIDE)
		
		#this handles turning and its transitions
		STATE.TURNING:
			#grab  the sign of the players x velocity and if its the same as facing direction 
			#and its input is facing against the facing direction
			if signf(velocity.x) == facing_direction and is_input_against_facing():
				set_facing_direction(-facing_direction)
			#... im ngl if you dont understand  this future me your autism got  a lot worse :) 
			handle_sprint(delta)
			#if hes not on the floor then fall by switching to STATE.FALL
			if not is_on_floor():
				switch_state(STATE.FALL)
			#but if he isn't sprinting or the players x velocity times the positive/ negative value assosiated with the direction you face
			# is greater than sprint velocity switch to the floor by switching to STATE.FLOOR
			elif not is_sprinting or velocity.x * facing_direction >= SPRINT_VELOCITY:
				switch_state(STATE.FLOOR)
			#or if jump was pressed play the double jump animation and set is_sprinting to false and jump by switching to STATE.JUMP
			elif Input.is_action_just_pressed("jump"):
				animated_sprite.play("double_jump")
				is_sprinting = false
				switch_state(STATE.JUMP)
			
			#this handles breaking your neck from looking up too long... and its transitions
		STATE.LOOK_UP:
			#play the looking up animation
			animated_sprite.play("look_up")
			# Stop moving while looking
			velocity.x = move_toward(velocity.x, 0, WALK_VELOCITY * delta)
			# if ye aint tooching de flooor ye will stert to faall bye switching to STATE.FALL
			if not is_on_floor():
				switch_state(STATE.FALL)
			#but if look_up is pressed:
			elif not Input.is_action_pressed("look_up"):
				#A if he is on the floor you can switch to STATE.FLOOR
				if is_on_floor():
					switch_state(STATE.FLOOR)
				# but if nothing else happens just fall by switching to STATE.FALL
				else:
					switch_state(STATE.FALL)
			#if jump button is pressed then we jump by jumping by switching to STATE.JUMP
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.JUMP)
			#if the sprint button do spri- wait no its a dash and we adahs by switching to STATE.DASH
			elif Input.is_action_just_pressed("sprint"):
				switch_state(STATE.DASH)
				
			
			
		#this handles your neck being broken and unable to look up... and its tranitions
		STATE.LOOK_DOWN:
			#play the look down animation
			animated_sprite.play("look_down")
			# Stop moving while looking
			velocity.x = move_toward(velocity.x, 0, WALK_VELOCITY * delta)
			#if hes not on the floor while looking down fall by switching to STATE.FALL
			if not is_on_floor():
				switch_state(STATE.FALL)
			# if look down is pressed down then:
			elif not Input.is_action_pressed("look_down"):
				#A check if the player is on the floor then switch to STATE.FLOOR
				if is_on_floor():
					switch_state(STATE.FLOOR)
				#B if nothing else happens just fall by switching to STATE.FLOOR
				else:
					switch_state(STATE.FALL)
			# if jump is pressed  then jump by switching to STATE.JUMP
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.JUMP)
			#or if sprint had been pressed dash by switching to STATE.DASH
			elif Input.is_action_just_pressed("sprint"):
				switch_state(STATE.DASH)
			#but if hit is pressed then swap to STATE.SLASH_DOWN to hit 
			elif Input.is_action_just_pressed("hit"):
				switch_state(STATE.SLASH_DOWN)
		
		#this handles slashing and its transition
		STATE.SLASH:
			velocity.x = move_toward(velocity.x, 0.0, WALK_VELOCITY * delta)
			slash_timer -= delta
			_apply_slash_hits(hit_area)
			if slash_timer <= 0.0:
				hit_area.monitoring = false
				if is_on_floor():
					switch_state(STATE.FLOOR)
				else:
					switch_state(STATE.FALL)
		
		# this handles the up slashing and its transitions
		STATE.SLASH_UP:
			velocity.x = move_toward(velocity.x, 0.0, WALK_VELOCITY * delta)
			slash_timer -= delta
			_apply_slash_hits(hit_up_area)
			if slash_timer <= 0.0:
				#but if he is on the floor then switch to STATE.FLOOR
				if is_on_floor():
					switch_state(STATE.FLOOR)
				#or if nothing else happens just switch to STATE.FALL
				else:
					switch_state(STATE.FALL)
		
		STATE.SLASH_DOWN:
			velocity.x = move_toward(velocity.x, 0.0, WALK_VELOCITY * delta)
			slash_timer -= delta
			_apply_slash_hits(hit_down_area)
			if slash_timer <= 0.0:
				hit_area.monitoring = false
				#but if he is on the floor then switch to STATE.FLOOR
				if is_on_floor():
					switch_state(STATE.FLOOR)
				#or if nothing else happens just switch to STATE.FALL
				else:
					switch_state(STATE.FALL)
				
#this handles  the movement by
func handle_movement(input_direction: = 0, horizontal_velocity = WALK_VELOCITY, step = WALK_VELOCITY) -> void:
	#checking if input_direction is equal to 0 and if it is, set input direction the direction the input is going
	 #and then you execute it with set_facing_direction() after that you actually turn the player by timesing velocity x by the 
	#facing direction turning the plyer
	if input_direction == 0:
		input_direction = signf(Input.get_axis("move_left", "move_right"))
	set_facing_direction(input_direction)
	velocity.x = move_toward(velocity.x, input_direction * horizontal_velocity, step)

#this obviously handles the sprint
func handle_sprint(delta: float) -> void:
	handle_movement(facing_direction, SPRINT_VELOCITY, SPRINT_ACCELERATION * delta)
	is_sprinting= Input.is_action_pressed("sprint") and not is_on_wall()
	
	# flips the player to the player when its called
func set_facing_direction(direction: float ) -> void: 
	#checks if the player has a direction
	if direction:
		#if so 
		sprite_2d.flip_h = direction < 0
		animated_sprite.flip_h = direction < 0
		facing_direction = direction
		
		ledge_climb_ray_cast.position.x = direction * absf(ledge_climb_ray_cast.position.x)
		ledge_climb_ray_cast.target_position.x = direction * absf(ledge_climb_ray_cast.target_position.x)
		ledge_climb_ray_cast.force_raycast_update()
		
		wall_slide_ray_cast.position.x = direction * absf(wall_slide_ray_cast.position.x)
		wall_slide_ray_cast.target_position.x = direction * absf(wall_slide_ray_cast.target_position.x)
		wall_slide_ray_cast.force_raycast_update()
		
		ledge_space_ray_cast.position.x = -direction * absf(ledge_space_ray_cast.position.x)
		ledge_space_ray_cast.target_position.x = -direction * absf(ledge_space_ray_cast.target_position.x)
		ledge_space_ray_cast.force_raycast_update()
		
		hit_area.position.x = direction * HIT_AREA_X
	
	

func is_input_toward_facing() -> bool:
	return signf(Input.get_axis("move_left", "move_right")) == facing_direction

func is_input_against_facing() -> bool:
	return signf(Input.get_axis("move_left", "move_right" )) == -facing_direction

func is_ledge() -> bool:
	return is_on_wall_only() and \
	ledge_climb_ray_cast.is_colliding() and \
	ledge_climb_ray_cast.get_collision_normal().is_equal_approx(Vector2.UP)


func is_space() -> bool:
	ledge_space_ray_cast.force_raycast_update()
	return not ledge_space_ray_cast.is_colliding()
	

func ledge_climb_offset() -> Vector2:
	var shape := player_collider.shape
	if shape is CapsuleShape2D:
		return Vector2(shape.radius * 2.0, -shape.height * 0.5)
	if shape is RectangleShape2D:
		return Vector2(shape.size.x, -shape.size.y * 0.5)
	return Vector2.ZERO

func can_wall_slide() -> bool:
	return is_on_wall_only() and wall_slide_ray_cast.is_colliding()
	


func _on_hit_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_avalable = true
		target_enemy = body


func _on_hit_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_avalable = false
		if target_enemy == body:
			target_enemy = null


func _on_hit_down_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_down_avalable = true
		target_enemy = body




func _on_hit_down_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_down_avalable = false
		if target_enemy == body:
			target_enemy = null
			velocity.x = DOWN_HIT_BOUNCE_VELOCITY



func _on_hit_up_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_up_avalable = true
		target_enemy = body
	


func _on_hit_up_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		hit_up_avalable = false
		if target_enemy == body:
			target_enemy = null

var hit_enemies_this_swing: Array[Node] = []
func hit(enemy: Node = null) -> void:
	var victim = enemy if enemy != null else target_enemy
	if victim == null or not is_instance_valid(victim):
		return
	if victim in hit_enemies_this_swing:
		return
	if victim.has_method("enemy_take_damage"):
		hit_enemies_this_swing.append(victim)
		victim.enemy_take_damage(self)

func die():
	get_tree().change_scene_to_file("res://respawn_screen.tscn")

func take_damage():
	pass

func _apply_slash_hits(area:Area2D) -> void:
	for body in area.get_overlapping_bodies():
		if body != null and is_instance_valid(body) and body.is_in_group("enemy"):
			hit(body)
			
