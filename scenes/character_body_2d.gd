extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = %AnimatedSprite2D
@onready var coyote: Timer = %coyote
@onready var cooldown_glide: Timer = %cooldownGlide
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var collision_shape_2d: CollisionShape2D = %CollisionShape2D
@onready var crouching_box = $CrouchingBox 
@onready var jumping_box = $JumpingBox
const DASH_SPEED = 400.0
const DASH_DURATION = 0.5
const DASH_COOLDOWN = 2.0
var is_dashing = false
var can_dash = true
var is_hurt = false
enum STATE {FALL, WALL_CLIMB, WALK, GLIDE , WALL_JUMP, JUMP, DOUBLE_JUMP, SIT, ATTACK}
var ActiveState = STATE.FALL
var can_double_jump = true
var can_heal = true
var facingDir = 1.0

var LvNo = 1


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

var UnlockEnvironmentPhasing = false
var UnlockPulseHorizontal = false
var UnlockPulseCircular = false
var UnlockHealing = false
var UnlockElementInfusion = false
var UnlockClone = false
var UnlockStunSlow = false


func _physics_process(delta: float) -> void:
	current_process(delta)
	$Label.text = "State: %s" % [STATE.keys()[ActiveState]]
	if Input.is_action_just_pressed("Heal") and can_heal == true:
		$sp_animations.play("sphere3*")
		healing_timer.start()
		can_heal = false
	move_and_slide()
	if is_hurt:
		move_and_slide()
		return
	if is_dashing:
		move_and_slide()
		return
	if Input.is_action_just_pressed("dash") and can_dash:
		start_dash_or_roll()
		return
func start_dash_or_roll():
	is_dashing = true
	can_dash = false
	
	# Check for Roll Input (On Floor + Holding Down)
	var is_rolling = is_on_floor() and Input.is_action_pressed("move_down")
	
	# Calculate Direction
	var move_dir = Input.get_axis("move_left", "move_right")
	
	if move_dir != 0:
		velocity.x = move_dir * DASH_SPEED
	else:
		if animated_sprite_2d.flip_h:
			velocity.x = -DASH_SPEED
		else:
			velocity.x = DASH_SPEED
			
	velocity.y = 0 
	if is_rolling:
		animated_sprite_2d.play("Roll")
		
		# ROLL MODE: Enable ONLY CrouchingBox
		collision_shape_2d.set_deferred("disabled", true)
		jumping_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", false)
		
	else:
		animated_sprite_2d.play("Dash")
		
		# DASH MODE: Enable StandingBox (Normal hitbox)
		jumping_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", true)
		collision_shape_2d.set_deferred("disabled", false)
	# ---------------------------------------------------------

	await get_tree().create_timer(DASH_DURATION).timeout
	
	is_dashing = false
	velocity.x = 0
	
	await get_tree().create_timer(DASH_COOLDOWN).timeout
	can_dash = true

func start_step_process(ToState : STATE):
	var previous = ActiveState
	ActiveState = ToState
	
	match ActiveState:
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
			animated_sprite_2d.play("%d_Jump" % LvNo)
			velocity.y = JumpVelocity
			coyote.stop()
			
		STATE.DOUBLE_JUMP:
			animated_sprite_2d.play("%d_Roll" % LvNo)
			velocity.y = DoubleJumpVelocity
			can_double_jump = false
			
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
		STATE.ATTACK:
			animated_sprite_2d.play("%d_AttackMain")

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
