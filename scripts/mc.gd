extends CharacterBody2D

# --- MOVEMENT SETTINGS ---
const SPEED = 130.0
const JUMP_VELOCITY = -400.0

# --- DASH/ROLL SETTINGS ---
const DASH_SPEED = 400.0
const DASH_DURATION = 0.5
const DASH_COOLDOWN = 2.0
var is_dashing = false
var can_dash = true

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

# --- NODES ---
@onready var animated_sprite = $AnimatedSprite2D
@onready var standing_box = $StandingBox
@onready var jumping_box = $JumpingBox
# NEW: Reference to the rolling hitbox
@onready var crouching_box = $CrouchingBox 

func _physics_process(delta):
	
	# =================================================
	# 1. ACTION LOCK
	# =================================================
	if is_dashing:
		move_and_slide()
		return # Stop script here (Lock state)

	if Input.is_action_just_pressed("dash") and can_dash:
		start_dash_or_roll()
		return

	# =================================================
	# 2. GRAVITY & JUMP
	# =================================================
	if not is_on_floor():
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# =================================================
	# 3. MOVEMENT
	# =================================================
	var direction := Input.get_axis("move_left", "move_right")
	
	if direction > 0:
		animated_sprite.flip_h = false
	elif direction < 0:
		animated_sprite.flip_h = true

	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# =================================================
	# 4. ANIMATION & HITBOXES (Standard State)
	# =================================================
	# We need to ensure the CrouchingBox is OFF during normal movement
	
	if is_on_floor():
		if direction == 0:
			animated_sprite.play("Idle")
		else:
			animated_sprite.play("Run")
			
		# Enable Standing, Disable others
		jumping_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", true)
		standing_box.set_deferred("disabled", false)
		
	else:
		animated_sprite.play("Jump")
		
		# Enable Jumping, Disable others
		standing_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", true)
		jumping_box.set_deferred("disabled", false)

	move_and_slide()


# =================================================
# 5. DASH & ROLL LOGIC
# =================================================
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
		if animated_sprite.flip_h:
			velocity.x = -DASH_SPEED
		else:
			velocity.x = DASH_SPEED
			
	velocity.y = 0 
	
	# ---------------------------------------------------------
	# ### HITBOX SWITCHING ###
	# ---------------------------------------------------------
	if is_rolling:
		animated_sprite.play("Roll")
		
		# ROLL MODE: Enable ONLY CrouchingBox
		standing_box.set_deferred("disabled", true)
		jumping_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", false)
		
	else:
		animated_sprite.play("Dash")
		
		# DASH MODE: Enable StandingBox (Normal hitbox)
		jumping_box.set_deferred("disabled", true)
		crouching_box.set_deferred("disabled", true)
		standing_box.set_deferred("disabled", false)
	# ---------------------------------------------------------

	await get_tree().create_timer(DASH_DURATION).timeout
	
	is_dashing = false
	velocity.x = 0
	
	await get_tree().create_timer(DASH_COOLDOWN).timeout
	can_dash = true
