extends CharacterBody2D

# --- MOVEMENT SETTINGS ---
const SPEED = 130.0
const JUMP_VELOCITY = -600.0

# --- DASH/ROLL SETTINGS ---
const DASH_SPEED = 400.0
const DASH_DURATION = 0.5
const DASH_COOLDOWN = 2.0
var is_dashing = false
var can_dash = true

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var is_hurt = false
# --- NODES ---
@onready var animated_sprite = $AnimatedSprite2D
@onready var standing_box = $StandingBox
@onready var jumping_box = $JumpingBox
# NEW: Reference to the rolling hitbox
@onready var crouching_box = $CrouchingBox 

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += gravity * delta
	
	if is_hurt:
		move_and_slide()
		return
	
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


# 1. SIGNALS (This yells to the UI: "Hey! Update the bar!")
signal health_changed(new_value)
signal stamina_changed(new_value)

# 2. VARIABLES
var max_health = 100
var current_health = 100

var max_stamina = 100
var current_stamina = 100
var stamina_regen_rate = 20.0 # How fast it comes back per second

func _ready():
	# Initialize health
	current_health = max_health
	current_stamina = max_stamina
	
	# Notify UI immediately so bars start full
	health_changed.emit(current_health)
	stamina_changed.emit(current_stamina)

func _process(delta):
	# 3. STAMINA REGENERATION
	if current_stamina < max_stamina:
		current_stamina += stamina_regen_rate * delta
		
		# Cap it at max
		if current_stamina > max_stamina:
			current_stamina = max_stamina
			
		stamina_changed.emit(current_stamina)

# 4. TAKING DAMAGE
func take_damage(amount, attacker_pos = Vector2.ZERO, force = 0.0):
	# 1. God Mode Check
	if is_hurt: return
	
	current_health -= amount
	health_changed.emit(current_health)
	
	# 2. DEATH CHECK
	if current_health <= 0:
		die()
		return  # <--- ADD THIS! Stop running code on a dead body.
	
	# 3. Knockback
	if force > 0:
		var dir = global_position.direction_to(attacker_pos).x
		if dir > 0: velocity.x = -force
		else: velocity.x = force
		velocity.y = -300
	
	# 4. Invincibility (This caused the crash!)
	is_hurt = true
	modulate = Color.RED
	await get_tree().create_timer(0.5).timeout
	is_hurt = false
	modulate = Color.WHITE
# 5. USING STAMINA (Call this when attacking/dashing)
func use_stamina(amount):
	if current_stamina >= amount:
		current_stamina -= amount
		stamina_changed.emit(current_stamina)
		return true # Success, action allowed
	else:
		return false # Not enough energy!

func die():
	print("GAME OVER")
	get_tree().reload_current_scene()
