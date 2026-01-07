extends CharacterBody2D

# --- SETTINGS ---
const SPEED = 80.0
const MELEE_RANGE = 60.0    # How close for Slash/Stomp
const FLAME_RANGE = 300.0   # How close for Flamethrower
const ATTACK_COOLDOWN = 1.5 # Time between attacks

# --- REFERENCES ---
@export var player : Node2D         # Drag your Player node here in Inspector
@export var projectile_scene : PackedScene # Drag Flame.tscn here


@onready var sprite = $AnimatedSprite2D
@onready var muzzle = $Muzzle

# --- STATE MACHINE ---
enum State { CHASE, ATTACK, COOLDOWN }
var current_state = State.CHASE
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

func _physics_process(delta):
	# Apply Gravity
	if not is_on_floor():
		velocity.y += gravity * delta
	
	# If we don't have a player, do nothing
	if not player:
		return

	match current_state:
		State.CHASE:
			process_chase_state()
		State.ATTACK:
			pass # Do nothing, wait for animation to finish
		State.COOLDOWN:
			process_cooldown_state()
	
	move_and_slide()

# ---------------------------------------------------------
# LOGIC FUNCTIONS
# ---------------------------------------------------------

func process_chase_state():
	var distance_to_player = global_position.distance_to(player.global_position)
	var direction = global_position.direction_to(player.global_position)

	# 1. FACE THE PLAYER
	if direction.x > 0:
		sprite.flip_h = false # Face Right
		muzzle.position.x = abs(muzzle.position.x) # Move muzzle right
	else:
		sprite.flip_h = true  # Face Left
		muzzle.position.x = -abs(muzzle.position.x) # Move muzzle left

	# 2. DECIDE TO ATTACK OR WALK
	if distance_to_player < MELEE_RANGE:
		start_melee_attack()
	
	elif distance_to_player < FLAME_RANGE and distance_to_player > MELEE_RANGE:
		# Random chance to stop and shoot fire, or keep chasing (Unpredictability!)
		if randf() < 0.05: # 5% chance per frame to decide to shoot
			start_flame_attack(direction)
		else:
			move_towards_player(direction)
			
	else:
		# Too far away, just walk
		move_towards_player(direction)

func move_towards_player(direction):
	velocity.x = direction.x * SPEED
	sprite.play("Walk")

func process_cooldown_state():
	velocity.x = move_toward(velocity.x, 0, SPEED) # Stop moving physically
	sprite.play("Walk") # <-- CHANGED FROM "Idle"
	
	# The boss will "moonwalk" in place (playing walk anim with 0 speed)
	# which makes him look restless/angry waiting for the next attack.

# ---------------------------------------------------------
# ATTACK FUNCTIONS
# ---------------------------------------------------------

func start_melee_attack():
	current_state = State.ATTACK
	velocity.x = 0 # Stop moving to attack
	
	# UNPREDICTABILITY: Randomly choose Slash (0) or Stomp (1)
	var attack_type = randi() % 2 
	
	if attack_type == 0:
		sprite.play("Slash")
		# Enable your Slash Hitbox here if you have one
	else:
		sprite.play("Stomp")
		# Enable Stomp Hitbox here
		
	# Wait for animation to finish
	await sprite.animation_finished
	
	start_cooldown()

func start_flame_attack(direction):
	current_state = State.ATTACK
	velocity.x = 0
	
	# --- VISUAL FIX: LOCK THE FACING DIRECTION ---
	# We force the sprite to face the player before the animation starts
	if direction.x > 0:
		sprite.flip_h = false # Face Right
		muzzle.position.x = abs(muzzle.position.x) # Ensure muzzle is Right
	else:
		sprite.flip_h = true  # Face Left
		muzzle.position.x = -abs(muzzle.position.x) # Ensure muzzle is Left
	# ---------------------------------------------

	sprite.play("Flamethrower")
	
	# Wait 0.5s, then fire
	await get_tree().create_timer(0.5).timeout
	spawn_projectile()
	
	# Wait another 0.5s for the animation to end
	await get_tree().create_timer(0.5).timeout
	
	start_cooldown()

func spawn_projectile():
	if projectile_scene:
		# 1. Create the object
		var flame = projectile_scene.instantiate()
		
		# 2. Add it to the MAIN SCENE (not the boss, so it doesn't move with him)
		get_parent().add_child(flame)
		
		# 3. Set Position
		flame.global_position = muzzle.global_position
		
		# 4. Set Direction (Tell the flame which way to fly)
		if sprite.flip_h:
			flame.direction = Vector2.LEFT
			flame.rotation_degrees = 180 # Rotate sprite if needed
		else:
			flame.direction = Vector2.RIGHT
			flame.rotation_degrees = 0

func start_cooldown():
	current_state = State.COOLDOWN
	# Boss pauses for a random time between 1.0 and 2.0 seconds
	var wait_time = randf_range(1.0, 2.0) 
	await get_tree().create_timer(wait_time).timeout
	current_state = State.CHASE
