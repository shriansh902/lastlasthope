extends CharacterBody2D
var save_path = "user//variable.save"
@onready var animated_sprite_2d: AnimatedSprite2D = %AnimatedSprite2D
@onready var coyote: Timer = %coyote
@onready var cooldown_glide: Timer = %cooldownGlide
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var collision_shape_2d: CollisionShape2D = %CollisionShape2D
@onready var invisibility_timer: Timer = %"Invisibility timer"
@onready var healing_timer: Timer = %"Healing timer"
@onready var attack_hitbox: Area2D = $AttackHitbox
# --- NEW HEALTH VARIABLES ---
signal health_changed(current, max)
signal player_died

@export var max_health: int = 100
var current_health: int = 100
var is_hitbox_active: bool = false
# Knockback handling
var knockback_vector: Vector2 = Vector2.ZERO
const KNOCKBACK_FORCE: float = 300.0
const KNOCKBACK_FRICTION: float = 5.0
# ----------------------------
var combo_count: int = 0
var combo_window_timer: float = 0.0
const COMBO_WINDOW_MAX: float = 1.0
var block_cooldown_timer: float = 0.0
const BLOCK_COOLDOWN_MAX: float = 2.0
var is_invincible: bool = false
enum STATE {FALL, WALL_CLIMB, WALK, GLIDE , WALL_JUMP, JUMP, DOUBLE_JUMP, SIT, ROLL, ATTACK1, ATTACK2, INVISIBLE, InvisToNormal, Healing, HURT, DEATH, ATTACK_COMBO, ATTACK_UP, ATTACK_DOWN, STINGER}
var ActiveState = STATE.FALL
var can_double_jump = true
var can_heal = true
var facingDir = 1.0
# DICTIONARY MAPPING: "Animation Name Partial String": [List of Hit Frames]
# We check if the animation name *contains* these keys.
var attack_data = {
	"AttackStab": [3, 4],      # Example: Frames 2 and 3 are the thrust
	"AttackOver": [3, 4],         # Example: Frame 4 is the smash
	"AttackMain": [3, 4],   # Example: The swing lasts 3 frames
}
var LvNo = 2
var lvl = 1000

var fff = false

const  InitialVelocity = 150
const Gravity = 1500
const JumpVelocity = -500
const DoubleJumpVelocity = -450
const GlideVelocity = 135
const GlideGravity = 200
const LEDGE_JUMP_VELOCITY := -500.0

var UnlockDoubleJump = true
var UnlockGlide = false
var UnlockInvisibility = true
var UnlockPulseHorizontal = false
var UnlockPulseCircular = false
var UnlockHealing = false
var UnlockElementInfusion = false

var current_attack_damage: int = 10
var hit_enemies: Array = []
func _ready() -> void:
	current_health = max_health
	start_step_process(ActiveState)
	ledge_climb_ray_cast.add_exception(self)
	GameEvents.level_updated.connect(_on_level_signal_received)
	health_changed.emit(current_health, max_health)
	attack_hitbox.monitoring = true
	attack_hitbox.monitorable = true
	is_hitbox_active = false
	if not attack_hitbox.body_entered.is_connected(_on_attack_hitbox_body_entered):
		attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	if not animated_sprite_2d.frame_changed.is_connected(_on_frame_changed):
		animated_sprite_2d.frame_changed.connect(_on_frame_changed)
	
	GameEvents.change_character_sprite.connect(on_sprite_changed)
	GameEvents.CharLevel.connect(current_level)
	GameEvents.SaveTheGame.connect(SaveIt)
	if GameEvents.should_reposition:
		global_position = GameEvents.target_player_location
		GameEvents.should_reposition = false
func on_sprite_changed(l):
	LvNo = l

func _on_level_signal_received(new_lv: int):
	LvNo = new_lv
	
func current_level(lv):
	lvl = lv

func SaveIt():
	save()
func _physics_process(delta: float) -> void:
	current_process(delta) 

	if Input.is_action_just_pressed("elements"):
		LvNo+= 1
	$Label.text = "State: %s and %d" % [STATE.keys()[ActiveState], lvl]
	if Input.is_action_just_pressed("Heal") and can_heal == true:
		if current_health < max_health:
			heal_player(30)
			$sp_animations.play("sphere3*")
			healing_timer.start()
			can_heal = false
		
	move_and_slide()
func heal_player(amount: int):
	current_health += amount
	current_health = clamp(current_health, 0, max_health)
	health_changed.emit(current_health, max_health)

# This is the "Interface" function your enemies will call
# In character_body_2d.gd

# CHANGE: Add ", custom_velocity: Vector2 = Vector2.ZERO" to the end
func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO, custom_velocity: Vector2 = Vector2.ZERO) -> void:
	if ActiveState == STATE.DEATH or ActiveState == STATE.INVISIBLE:
		return 

	current_health -= amount
	current_health = clamp(current_health, 0, max_health)
	health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		start_step_process(STATE.DEATH)
	else:
		# --- NEW LOGIC START ---
		if custom_velocity != Vector2.ZERO:
			# 1. If Enemy sent a Smash Vector, use it!
			# We set the knockback vector directly to the incoming velocity
			knockback_vector = custom_velocity
			
			# Apply the Y velocity immediately so the player jumps up
			velocity.y = custom_velocity.y
			
		elif knockback_source_pos != Vector2.ZERO:
			# 2. Standard Knockback Logic
			var dir = (global_position - knockback_source_pos).normalized()
			knockback_vector = dir * KNOCKBACK_FORCE
			knockback_vector.y = -200 
		# --- NEW LOGIC END ---
			
		start_step_process(STATE.HURT)
func start_step_process(ToState : STATE):
	var previous = ActiveState
	ActiveState = ToState
	
	match ActiveState:
		STATE.HURT:
			animated_sprite_2d.play("%d_Damaged" % LvNo)
			var random = randi_range(2,5)
			match random:
				1:
					$AudioPlayer/Hurt/hurt1.play()
				2:
					$AudioPlayer/Hurt/hurt2.play()
				3:
					$AudioPlayer/Hurt/hurt3.play()
				4:
					$AudioPlayer/Hurt/hurt4.play()
				5:
					$AudioPlayer/Hurt/hurt5.play()
		STATE.DEATH:
			animated_sprite_2d.play("%d_Death" % LvNo)
			await animated_sprite_2d.animation_finished
			get_tree().reload_current_scene()
			velocity = Vector2.ZERO
			player_died.emit()
			$AudioPlayer/Death.play()
		STATE.FALL:
			#if previous != STATE.DOUBLE_JUMP:
			animated_sprite_2d.play("%d_Fall" % LvNo)
			if previous == STATE.WALK:
				coyote.start()

		STATE.WALK:
			can_double_jump = true
			$CollisionShape2D/collisionchanger.play("RESET")
			
		STATE.SIT:
			animated_sprite_2d.play("%d_StandToSit" % LvNo)
			velocity.x = 0
			velocity.y = 0

		STATE.JUMP:
			$AudioPlayer/jump.play()
			$CollisionShape2D/collisionchanger.play("RESET")
			animated_sprite_2d.play("%d_Jump" % LvNo)
			velocity.y = JumpVelocity
			coyote.stop()
			
		STATE.DOUBLE_JUMP:
			animated_sprite_2d.play("%d_Roll" % LvNo)
			velocity.y = DoubleJumpVelocity
			can_double_jump = false
			$AudioPlayer/jump.play()
			
		STATE.GLIDE:
			if cooldown_glide.time_left > 0:
				ActiveState = previous
				return
			animated_sprite_2d.play("%d_Roll" % LvNo)
			velocity.y = 0
			
		STATE.WALL_CLIMB:
			animated_sprite_2d.play("%d_WallClimb" % LvNo)
			velocity = Vector2.ZERO
			global_position.y = ledge_climb_ray_cast.get_collision_point().y
			can_double_jump = true
			
		STATE.WALL_JUMP:
			animated_sprite_2d.play("%d_Jump" % LvNo)
			velocity.y = LEDGE_JUMP_VELOCITY
		
		STATE.ROLL:
			$CollisionShape2D/collisionchanger.play("new_animation")
			
		STATE.INVISIBLE:
			animated_sprite_2d.play("%d_Invis" % LvNo )
			invisibility_timer.start()
			velocity.x = 0
			velocity.y = 0
			
		STATE.InvisToNormal:
			animated_sprite_2d.play_backwards("%d_Invis" % LvNo)
			
		STATE.ATTACK_COMBO:
			setup_attack(10)
			
			velocity.x = 0
			if combo_window_timer > 0:
				combo_count +=1
			else:
				combo_count = 1
			if combo_count > 3:
				combo_count = 1
			match combo_count:
				1:
					animated_sprite_2d.play("%d_AttackStab" % LvNo)
					$AudioPlayer/swords/attack1.play()
				2:
					animated_sprite_2d.play("%d_AttackOver" % LvNo)
					$AudioPlayer/swords/attack2.play()
				3:
					animated_sprite_2d.play("%d_AttackMain" % LvNo)
					$AudioPlayer/swords/attack3.play()
			
				
		STATE.ATTACK_UP:
			setup_attack(15)
			animated_sprite_2d.play("%d_AttackMain" % LvNo)
			velocity.y = JumpVelocity * 0.6
			$AudioPlayer/swords/attack3.play()
		STATE.ATTACK_DOWN:
			setup_attack(15)
			$AudioPlayer/swords/attack1.play()
			animated_sprite_2d.play("%d_AttackOver" % LvNo)
			if not is_on_floor():
				velocity.y = 800
			else:
				velocity.x = 0

		STATE.STINGER:
			setup_attack(5)
			animated_sprite_2d.play("%d_AttackStab" % LvNo)
			$AudioPlayer/swords/attack2.play()
func current_process(delta: float):
	if combo_window_timer > 0:
		combo_window_timer -= delta
	if block_cooldown_timer > 0:
		block_cooldown_timer -= delta
	match ActiveState:
		STATE.HURT:
			velocity.x = knockback_vector.x
			velocity.y += Gravity * delta
			knockback_vector.x = move_toward(knockback_vector.x, 0, KNOCKBACK_FRICTION)
			if abs(knockback_vector.x) < 10 and is_on_floor():
				start_step_process(STATE.WALK)
		STATE.DEATH:
			velocity.x = 0
			velocity.y += Gravity * delta
		STATE.FALL:
			velocity.y = move_toward(velocity.y , InitialVelocity, delta * Gravity)
			check_attack_inputs()
			Movement()
			if is_on_floor():
				$AudioPlayer/AudioStreamPlayer2D.play()
				start_step_process(STATE.WALK)
			elif Input.is_action_just_pressed("Jump"):
				if coyote.time_left > 0:
					start_step_process(STATE.JUMP)
				elif can_double_jump :
					if UnlockDoubleJump == true:
						start_step_process(STATE.DOUBLE_JUMP)
				else:
					start_step_process(STATE.GLIDE)
			elif is_input_toward_facing() and is_ledge() and is_space():
				start_step_process(STATE.WALL_CLIMB)
			
		
		STATE.WALK:
			if Input.get_axis("Left","Right"):
				animated_sprite_2d.play("%d_Run" % LvNo)
			else:
				animated_sprite_2d.play("%d_Idle" % LvNo)
			if not is_on_floor():
				start_step_process(STATE.FALL)
			elif Input.is_action_just_pressed("Jump"):
				start_step_process(STATE.JUMP)
			elif Input.is_action_just_pressed("Down"):
				animated_sprite_2d.play("%d_StandToSit" % LvNo)
				start_step_process(STATE.SIT)
			elif Input.is_action_just_pressed("roll"):
				start_step_process(STATE.ROLL)
			elif Input.is_action_just_pressed("Attack"):
				pass
				#start_step_process(STATE.ATTACK1) 
			elif Input.is_action_just_pressed("invisible"):
				if UnlockInvisibility == true:
					start_step_process(STATE.INVISIBLE)
			check_attack_inputs()
			Movement()
			
		STATE.SIT:
			animated_sprite_2d.play("%d_SitLoop" % LvNo)
			if Input.is_action_just_pressed("Up"):
				animated_sprite_2d.play_backwards("%d_StandToSit" % LvNo)
				start_step_process(STATE.WALK)
			
		STATE.JUMP, STATE.DOUBLE_JUMP, STATE.WALL_JUMP:
			velocity.y = move_toward(velocity.y,0 ,Gravity*delta)
			if Input.is_action_just_released("Up") or velocity.y >= 0:
				velocity.y = 0
				start_step_process(STATE.FALL)
			Movement()

		STATE.GLIDE:
			velocity.y = move_toward(velocity.y ,GlideVelocity, delta * GlideGravity)
			Movement()
			if is_on_floor():
				start_step_process(STATE.WALK)
			elif Input.is_action_just_released("Up"):
				cooldown_glide.start()
				start_step_process(STATE.FALL)
			elif is_input_toward_facing() and is_ledge() and is_space():
				start_step_process(STATE.WALL_CLIMB)

		STATE.WALL_CLIMB:
			if not animated_sprite_2d.is_playing():
				animated_sprite_2d.play("%d_WallClimb" % LvNo)
				var offset = ledge_climbing_offset()
				offset.x *= facingDir
				position += offset
				start_step_process(STATE.WALK)
			elif Input.is_action_just_pressed("Jump"):
				var progress := inverse_lerp(0, animated_sprite_2d.sprite_frames.get_frame_count("%d_WallClimb" % LvNo), animated_sprite_2d.frame)
				var offset := ledge_climbing_offset()
				offset.x *= facingDir * progress
				position += offset
				start_step_process(STATE.WALL_JUMP)
		
		STATE.ROLL:
			animated_sprite_2d.play("%d_Roll" % LvNo)
			velocity.y = move_toward(velocity.y , InitialVelocity, delta * Gravity)
			Movement()
			if Input.is_action_just_pressed("roll"):
				start_step_process(STATE.WALK)
			elif Input.is_action_just_pressed("Jump"): 
				start_step_process(STATE.JUMP)
			elif Input.is_action_just_pressed("Up"):
				start_step_process(STATE.WALK)
			elif Input.is_action_just_pressed("Down"):
				animated_sprite_2d.play("%d_StandToSit" % LvNo)
				await animated_sprite_2d.animation_finished
				start_step_process(STATE.SIT)
				
		STATE.ATTACK1:
			animated_sprite_2d.play("%d_AttackMain" % LvNo)
			
			$Timer.start()
			Movement()
			if fff == true:
				start_step_process(STATE.WALK)
				
		STATE.INVISIBLE:
			Movement()
			if Input.is_action_just_pressed("Heal"):
				if UnlockHealing == true:
					$sp_animations.play("sphere3*")
					
		STATE.InvisToNormal:
			if Input.is_action_just_pressed("Left") or Input.is_action_just_pressed("Right"):
				start_step_process(STATE.WALK)
		
		STATE.ATTACK_COMBO:
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			velocity.y = move_toward(velocity.y , InitialVelocity, delta * Gravity)
			if not animated_sprite_2d.is_playing():
				combo_window_timer = COMBO_WINDOW_MAX
				end_attack_state(STATE.WALK)
		
		STATE.ATTACK_UP:
			velocity.y = move_toward(velocity.y , InitialVelocity, delta * Gravity)
			Movement()
			if  not animated_sprite_2d.is_playing():
				end_attack_state(STATE.FALL)
		
		STATE.ATTACK_DOWN:
			if not is_on_floor():
				velocity.y = 800
			else:
				velocity.y = 0
				velocity.x = 0
			if not animated_sprite_2d.is_playing():
				end_attack_state(STATE.WALK)

		
		STATE.STINGER:
			velocity.x = facingDir * 300
			velocity.y = 0
			if not animated_sprite_2d.is_playing():
				velocity.x = 0
				end_attack_state(STATE.WALK)
func Movement() -> void:
	var input = signf(Input.get_axis("Left","Right"))
	if input:
		animated_sprite_2d.flip_h = input < 0
		facingDir = input
		attack_hitbox.scale.x = input
		ledge_climb_ray_cast.position.x = input * absf(ledge_climb_ray_cast.position.x)
		ledge_climb_ray_cast.target_position.x = input * absf(ledge_climb_ray_cast.target_position.x)
		ledge_climb_ray_cast.force_raycast_update()
	velocity.x = input * InitialVelocity 
func is_input_toward_facing() -> bool:
	return signf(Input.get_axis("Left", "Right")) == facingDir
func is_ledge() -> bool:
	return is_on_wall_only() and \
	ledge_climb_ray_cast.is_colliding() and \
	ledge_climb_ray_cast.get_collision_normal().is_equal_approx(Vector2.UP)
func is_space() -> bool:
	ledge_space_ray_cast.global_position = ledge_climb_ray_cast.get_collision_point()
	ledge_space_ray_cast.force_raycast_update()
	return not ledge_space_ray_cast.is_colliding()
func ledge_climbing_offset() -> Vector2:
		var shape := collision_shape_2d.shape
		if shape is CapsuleShape2D:
			return Vector2(shape.radius * 2.0, -shape.height * 0.5)
		if shape is RectangleShape2D:
			return Vector2(shape.size.x, -shape.size.y * 0.5)
		return Vector2.ZERO

func _on_invisibility_timer_timeout() -> void:
	start_step_process(STATE.InvisToNormal)
func _on_healing_timer_timeout() -> void:
	can_heal = true

func check_attack_inputs() -> void:
	# Only attack if cooldowns allow it
	if Input.is_action_just_pressed("Attack"):
		var input_x = signf(Input.get_axis("Left", "Right"))
		

		if input_x == facingDir and input_x != 0:
			start_step_process(STATE.STINGER)
			return
		# 2. UPPERCUT (Holding Up + Attack)
		if Input.is_action_pressed("Up"):
			start_step_process(STATE.ATTACK_UP)
			return

		# 3. SLAM (Holding Down + Attack)
		if Input.is_action_pressed("Down"):
			start_step_process(STATE.ATTACK_DOWN)
			return

		# 4. BASIC COMBO (Neutral Attack)
		start_step_process(STATE.ATTACK_COMBO)
func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if not is_hitbox_active: return
	if body == self: return
	if body in hit_enemies: return
	
	if body.has_method("take_damage"):
		var special_impulse = Vector2.ZERO
		
		
		# DEBUG: Print the current state to the console
		print("HIT REGISTERED! Current State ID: ", ActiveState)
		
		if ActiveState == STATE.ATTACK_UP:
			print(">>> UPPERCUT DETECTED! Launching Enemy!")
			special_impulse = Vector2(facingDir * 100, -800) # Increased to -800 for better launch
		else:
			print(">>> Normal Hit (Not Uppercut)")
		body.take_damage(current_attack_damage, global_position, special_impulse)
		hit_enemies.append(body)
func setup_attack(damage: int):
	# 1. Stop movement (unless Stinger overrides it later)
	velocity.x = 0 
	
	# 2. Set the damage for this specific move
	current_attack_damage = damage
	
	# 3. Clear the list so we can hit fresh targets
	hit_enemies.clear() 
func end_attack_state(next_state = STATE.WALK):
	# 1. Turn OFF the hitbox immediately
	print("Hitbox DISABLED. Attack ended.")
	is_hitbox_active = false 
	
	# 2. Reset combo window (give player 1 second to continue combo)
	combo_window_timer = 1.0 
	
	# 3. Return to normal movement
	start_step_process(next_state)
func _on_frame_changed():
	
	
	var anim_name = animated_sprite_2d.animation
	var current_frame = animated_sprite_2d.frame
	var active_hit_frames = []
	for key in attack_data.keys():
		if key in anim_name:
			active_hit_frames = attack_data[key]
			break
			
	if current_frame in active_hit_frames:
		# LOGIC GATE: OPEN
		if not is_hitbox_active:
			is_hitbox_active = true
			print("!!! HIT FRAME ACTIVE !!!")
			
			# NOW this will work because monitoring was never turned off!
			if attack_hitbox.has_overlapping_bodies():
				for body in attack_hitbox.get_overlapping_bodies():
					_on_attack_hitbox_body_entered(body)
	else:
		# LOGIC GATE: CLOSED
		is_hitbox_active = false

func save():
	
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_var(current_health)
	###
	file.store_var(UnlockDoubleJump)
	file.store_var(UnlockElementInfusion)
	file.store_var(UnlockGlide)
	file.store_var(UnlockInvisibility)
	file.store_var(UnlockPulseHorizontal)
	file.store_var(UnlockPulseCircular)
	file.store_var(UnlockHealing)
	###
	file.store_var(global_position)
	###
	file.store_var(lvl)
	###
	#bosses_defeated
	###
func load():
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		current_health = file.get_var(current_health)
		###
		UnlockDoubleJump = file.get_var(UnlockDoubleJump)
		UnlockElementInfusion = file.get_var(UnlockElementInfusion)
		UnlockGlide = file.get_var(UnlockGlide)
		UnlockInvisibility =  file.get_var(UnlockInvisibility)
		UnlockPulseHorizontal =  file.get_var(UnlockPulseHorizontal)
		UnlockPulseCircular = file.get_var(UnlockPulseCircular)
		UnlockHealing = file.get_var(UnlockHealing)
		###
		global_position = file.get_var()
	###
		lvl = file.get_var(lvl)
	###
	#bosses_defeated
	###
