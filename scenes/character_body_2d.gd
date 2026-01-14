extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = %AnimatedSprite2D
@onready var coyote: Timer = %coyote
@onready var cooldown_glide: Timer = %cooldownGlide
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var collision_shape_2d: CollisionShape2D = %CollisionShape2D
@onready var invisibility_timer: Timer = %"Invisibility timer"
@onready var healing_timer: Timer = %"Healing timer"
# --- NEW HEALTH VARIABLES ---
signal health_changed(current, max)
signal player_died

@export var max_health: int = 100
var current_health: int = 100

# Knockback handling
var knockback_vector: Vector2 = Vector2.ZERO
const KNOCKBACK_FORCE: float = 300.0
const KNOCKBACK_FRICTION: float = 5.0
# ----------------------------

enum STATE {FALL, WALL_CLIMB, WALK, GLIDE , WALL_JUMP, JUMP, DOUBLE_JUMP, SIT, ROLL, ATTACK1, ATTACK2, INVISIBLE, InvisToNormal, Healing, HURT, DEATH}
var ActiveState = STATE.FALL
var can_double_jump = true
var can_heal = true
var facingDir = 1.0

var LvNo = 3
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

func _ready() -> void:
	current_health = max_health
	start_step_process(ActiveState)
	ledge_climb_ray_cast.add_exception(self)
	GameEvents.level_updated.connect(_on_level_signal_received)
	health_changed.emit(current_health, max_health)
	GameEvents.change_character_sprite.connect(on_sprite_changed)

func on_sprite_changed(l):
	LvNo = l

func _on_level_signal_received(new_lv: int):
	LvNo = new_lv
	
func _physics_process(delta: float) -> void:
	current_process(delta) 
	if Input.is_action_just_pressed("elements"):
		LvNo+= 1
	$Label.text = "State: %s" % [STATE.keys()[ActiveState]]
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
func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO) -> void:
	if ActiveState == STATE.DEATH or ActiveState == STATE.INVISIBLE:
		return # Don't take damage if dead or invisible
	current_health -= amount
	current_health = clamp(current_health, 0, max_health)
	health_changed.emit(current_health, max_health)
	if current_health <= 0:
		start_step_process(STATE.DEATH)
	else:
		if knockback_source_pos != Vector2.ZERO:
			var dir = (global_position - knockback_source_pos).normalized()
			knockback_vector = dir * KNOCKBACK_FORCE
			# Push up slightly so they don't get stuck on floor friction
			knockback_vector.y = -200 
		start_step_process(STATE.HURT)

func start_step_process(ToState : STATE):
	var previous = ActiveState
	ActiveState = ToState
	
	match ActiveState:
		STATE.HURT:
			animated_sprite_2d.play("%d_Damaged" % LvNo)
		STATE.DEATH:
			animated_sprite_2d.play("%d_Death" % LvNo)
			velocity = Vector2.ZERO
			player_died.emit()
			collision_shape_2d.set_deferred("disabled",true)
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
			$CollisionShape2D/collisionchanger.play("RESET")
			$Node2D/Jump.play()
			animated_sprite_2d.play("%d_Jump" % LvNo)
			velocity.y = JumpVelocity
			coyote.stop()
			
		STATE.DOUBLE_JUMP:
			animated_sprite_2d.play("%d_Roll" % LvNo)
			velocity.y = DoubleJumpVelocity
			can_double_jump = false
			$Node2D/Doublejump.play()
			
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
func current_process(delta: float):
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
			Movement()
			if is_on_floor():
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
func Movement() -> void:
	var input = signf(Input.get_axis("Left","Right"))
	if input:
		animated_sprite_2d.flip_h = input < 0
		facingDir = input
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
