extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION & SETTINGS
# ==============================================================================
# Physics constants
const GRAVITY = 980.0
const MOVE_SPEED = 400.0
const JUMP_FORCE = -400.0

# Intelligence ranges (in pixels)
# Assuming 1 Tile = 64 pixels, 10 Tiles = 640.0
const SIGHT_RANGE = 640.0   # How far away it can see you
const ATTACK_RANGE = 50.0   # How close to start swinging sword
const RETREAT_RANGE = 40.0  # If player is closer than this, back off!

# State Machine definitions
enum State { IDLE, CHASE, RETREAT, ATTACK, JUMP }
var current_state = State.IDLE

# --- ADD THIS AT THE TOP ---
var jump_cooldown_timer = 0.0
const JUMP_COOLDOWN_TIME = 1.5 # Waits 1.5 seconds between jumps

# Tracking the current attack to prevent looping
var is_attacking = false

# ==============================================================================
# 2. REFERENCES
# ==============================================================================
@onready var sprite = $AnimatedSprite2D
@onready var wall_checker = $WallChecker # RayCast2D pointing forward
@onready var player = null # Will find automatically
@onready var floor_checker = $FloorChecker
@onready var attack_hitbox = $AttackHitbox # Add this at the top with other variables!
func _ready():
	# Automatically find the player node in the scene tree
	# Note: This assumes your player node is named "Player"
	player = get_parent().get_node_or_null("Player")
	
	if not player:
		push_error("Enemy could not find node named 'Player'!")

# ==============================================================================
# 3. PHYSICS LOOP (The Brain)
# ==============================================================================
func _physics_process(delta):
	# Always apply gravity first so falling works in every state
	apply_gravity(delta)
	
	# --- NEW: COUNT DOWN TIMER ---
	if jump_cooldown_timer > 0:
		jump_cooldown_timer -= delta
	# -----------------------------
	
	# If we don't have a player, just stand still
	if not player:
		velocity.x = 0
		play_anim("Idle")
		move_and_slide()
		return

	# --- STATE MACHINE CONTROLLER ---
	# This 'match' statement decides which logic to run based on current mode
	match current_state:
		State.IDLE:
			process_idle_state()
		State.CHASE:
			process_chase_state()
		State.RETREAT:
			process_retreat_state()
		State.ATTACK:
			process_attack_state()
		State.JUMP:
			process_jump_state()
			
	# Finally, apply the calculated movement
	move_and_slide()

# ==============================================================================
# 4. LOGIC FUNCTIONS (The Details)
# ==============================================================================

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta

# ------------------------------------------------------------------------------
# STATE: IDLE
# Behavior: Stand still, look for player.
# ------------------------------------------------------------------------------
func process_idle_state():
	velocity.x = 0
	play_anim("Idle")
	
	# Check if we should wake up
	if can_see_player():
		current_state = State.CHASE

# ------------------------------------------------------------------------------
# STATE: CHASE
# Behavior: Run towards player. Jump obstacles. Switch to Attack/Retreat.
# ------------------------------------------------------------------------------
func process_chase_state():
	# 1. Lost sight? Go back to sleep.
	if not can_see_player():
		current_state = State.IDLE
		return

	var dist = global_position.distance_to(player.global_position)
	var dir_to_player = global_position.direction_to(player.global_position).x
	
	# 2. Distance Logic
	if dist <= RETREAT_RANGE:
		# Player is too close! Switch to retreat mode to dodge.
		current_state = State.RETREAT
		return
		
	elif dist <= ATTACK_RANGE:
		# Player is in sword range. Attack!
		start_random_attack()
		return
		
	# 3. Movement Logic (The actual chasing)
	face_direction(dir_to_player)
	velocity.x = dir_to_player * MOVE_SPEED
	play_anim("Run")
	
	# --- NEW: LEDGE DETECTION ---
	# If we are on the ground, but the sensor sees AIR, we are at a cliff.
	if is_on_floor() and not floor_checker.is_colliding():
		# Option A: Try to jump the gap
		perform_jump()
		# Option B: Stop (Uncomment below if you prefer him to be safe)
		# velocity.x = 0
	# ----------------------------
	
	# 4. Jump Logic (Smart Navigation)
	# If we hit a wall AND we are on the floor, we need to jump.
	if is_on_wall() or wall_checker.is_colliding():
		if is_on_floor():
			perform_jump()
			
	# Also jump if player is significantly higher than us (on a platform)
	if player.global_position.y < global_position.y - 100 and is_on_floor() and abs(player.global_position.x - global_position.x) < 100:
		perform_jump()

# ------------------------------------------------------------------------------
# STATE: RETREAT
# Behavior: Backstep away from player to avoid getting hit.
# ------------------------------------------------------------------------------
func process_retreat_state():
	if not can_see_player():
		current_state = State.IDLE
		return
		
	var dist = global_position.distance_to(player.global_position)
	var dir_away_from_player = -global_position.direction_to(player.global_position).x
	
	# Face the player while backing up (looks cooler, like combat stance)
	face_direction(-dir_away_from_player) 
	
	# Move backwards
	velocity.x = dir_away_from_player * (MOVE_SPEED * 0.8) # Retreat slightly slower
	play_anim("Run") # Or a "WalkBack" anim if you have one
	
	# If we created enough gap, go back to chasing/attacking
	if dist > RETREAT_RANGE * 1.5:
		current_state = State.CHASE

# ------------------------------------------------------------------------------
# STATE: ATTACK
# Behavior: Stand still and play attack animation.
# ------------------------------------------------------------------------------
func process_attack_state():
	# Stop moving while swinging sword
	velocity.x = 0
	
	# If the animation finished, the attack is done.
	# Note: We use 'await' in start_random_attack, so this state mostly just holds position.
	if not is_attacking:
		current_state = State.CHASE

# ------------------------------------------------------------------------------
# STATE: JUMP
# Behavior: Air control.
# ------------------------------------------------------------------------------
func process_jump_state():
	# While in air, move towards player but with less control (0.8 friction)
	var dir = global_position.direction_to(player.global_position).x
	velocity.x = dir * MOVE_SPEED * 0.8
	
	if is_on_floor():
		current_state = State.CHASE

# ==============================================================================
# 5. HELPER FUNCTIONS
# ==============================================================================

# Determines if the enemy "Sees" the target
func can_see_player():
	if not player: return false
	
	# 1. Check Distance (10 Tile Radius)
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE:
		return false
		
	# 2. Check Invisibility (CRITICAL REQUIREMENT)
	# Assumes Player script has a variable 'is_invisible'
	if "is_invisible" in player and player.is_invisible:
		return false
		
	return true

# Handles facing direction robustly to avoid glitchy flipping
func face_direction(dir):
	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		floor_checker.position.x = 15 # Move sensor to Right foot
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		floor_checker.position.x = -15 # Move sensor to Left foot

# Handles jumping physics
func perform_jump():
	if jump_cooldown_timer > 0:
		return # STOP! Too tired to jump.
	
	velocity.y = JUMP_FORCE
	play_anim("Jump")
	current_state = State.JUMP
	
	jump_cooldown_timer = JUMP_COOLDOWN_TIME
# Picks one of the 3 melee attacks
func start_random_attack():
	is_attacking = true
	current_state = State.ATTACK
	
	# Pick random number 1, 2, or 3
	var attack_id = (randi() % 3) + 1 
	var anim_name = "Attack" + str(attack_id)
	
	# Force face player before swinging
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	
	play_anim(anim_name)
	
	# Wait for animation to finish before moving again
	# We calculate wait time manually to avoid "infinite loop" bugs if anim loops
	# 2. WAIT for the "Wind up" (e.g., 0.3 seconds before the hit lands)
	await get_tree().create_timer(0.3).timeout
	
	# 3. TURN ON HITBOX (The Strike)
	attack_hitbox.monitoring = true
	
	# 4. KEEP IT ON briefly (active frames)
	await get_tree().create_timer(0.2).timeout
	
	# 5. TURN OFF HITBOX
	attack_hitbox.monitoring = false
	
	# 6. Wait for rest of animation / cooldown
	await get_tree().create_timer(0.5).timeout
	
	is_attacking = false
	current_state = State.CHASE # Go back to chasing after swing

# Safe animation player (prevents restarting same anim every frame)
func play_anim(anim_name):
	if sprite.animation != anim_name:
		sprite.play(anim_name)
# Runs when the hitbox is active and touches something
func _on_attack_hitbox_body_entered(body):
	# Check if we hit the player
	if body.name == "Player":
		# Apply damage (e.g., 10 points)
		if body.has_method("take_damage"):
			body.take_damage(10)
			print("Enemy hit player!")
