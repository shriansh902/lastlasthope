extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION
# ==============================================================================
const GRAVITY = 980.0
const MOVE_SPEED = 100.0   
const MAX_HEALTH = 150     

const SIGHT_RANGE = 800.0
# INCREASED RANGE: Prevents him from getting stuck on the player's collision box
const ATTACK_RANGE = 100.0

# Damage Stats
const DAMAGE_ATK_1 = 15    # Scratch
const DAMAGE_ATK_2 = 35    # Bite
const KNOCKBACK_FORCE = 400.0 
var is_biting_active = false  # The Safety Switch
enum State { IDLE, CHASE, ATTACK, DIE }
var current_state = State.IDLE
var current_health = MAX_HEALTH
var is_dying = false

# ==============================================================================
# 2. REFERENCES
# ==============================================================================
@onready var sprite = $AnimatedSprite2D
@onready var wall_checker = $WallChecker
@onready var floor_checker = $FloorChecker

@onready var attack_hitbox_1 = $Tailwhip  # Scratch Hitbox
@onready var attack_hitbox_2 = $Grunch  # Bite Hitbox
@onready var player = null 

func _ready():
	player = get_parent().get_node_or_null("Player")
	
	# KEEP IT ON FOREVER!
	attack_hitbox_2.monitoring = true 
	attack_hitbox_2.monitorable = true
	
	# But turn the scratch hitbox off as usual
	attack_hitbox_1.monitoring = false

# ==============================================================================
# 3. PHYSICS LOOP
# ==============================================================================
func _physics_process(delta):
	# Always apply gravity
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if is_dying:
		move_and_slide()
		return

	if not player:
		velocity.x = 0
		play_anim("Idle")
		move_and_slide()
		return

	match current_state:
		State.IDLE:
			process_idle_state()
		State.CHASE:
			process_chase_state()
		State.ATTACK:
			# Stop moving while attacking
			pass 
	
	move_and_slide()

# ==============================================================================
# 4. LOGIC
# ==============================================================================

func process_idle_state():
	velocity.x = 0
	play_anim("Idle")
	if can_see_player():
		current_state = State.CHASE

func process_chase_state():
	if not can_see_player():
		current_state = State.IDLE
		return
	
	var dist = global_position.distance_to(player.global_position)
	var dir_to_player = global_position.direction_to(player.global_position).x
	
	# --- 1. ATTACK CHECK ---
	# If we are close enough, BITE!
	if dist <= ATTACK_RANGE:
		decide_attack() 
		return
		
	# --- 2. MOVEMENT LOGIC ---
	face_direction(dir_to_player)
	
	# We ONLY check for cliffs (falling to death).
	# We DO NOT check for walls. If he hits a wall, he will push against it.
	var is_at_edge = is_on_floor() and not floor_checker.is_colliding()
	
	if is_at_edge:
		# Stop! Don't fall off the ledge.
		velocity.x = 0
		play_anim("Idle")
	else:
		# NO WALL CHECKS HERE. Just Run.
		velocity.x = dir_to_player * MOVE_SPEED
		play_anim("Run")
# ==============================================================================
# 5. ATTACK FUNCTIONS
# ==============================================================================

func decide_attack():
	current_state = State.ATTACK
	velocity.x = 0
	
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	
	# 40% chance for heavy bite
	if randf() < 0.4:
		start_heavy_bite()
	else:
		start_scratch_attack()

func start_scratch_attack():
	play_anim("Attack1")
	await get_tree().create_timer(0.3).timeout
	
	# 1. Turn on
	attack_hitbox_1.monitoring = true
	
	# 2. DEBUG: Print the settings to the console
	print("--- DEBUG TAIL WHIP ---")
	print("Hitbox Name: ", attack_hitbox_1.name)
	print("Monitoring On? ", attack_hitbox_1.monitoring)
	print("Collision Mask (What layers it sees): ", attack_hitbox_1.collision_mask)
	print("Position: ", attack_hitbox_1.global_position)
	print("Bodies inside before wait: ", attack_hitbox_1.get_overlapping_bodies().size())
	
	# 3. Wait for Physics
	await get_tree().physics_frame
	
	# 4. Check again
	var bodies = attack_hitbox_1.get_overlapping_bodies()
	print("Bodies inside AFTER wait: ", bodies.size())
	
	if bodies.size() > 0:
		for body in bodies:
			print("Found: ", body.name)
			_on_attack_hitbox_1_body_entered(body)
	else:
		print("!!! HITBOX IS EMPTY !!!")
		
	# Cleanup
	await get_tree().create_timer(0.2).timeout
	attack_hitbox_1.monitoring = false
	print("--- END DEBUG ---")
	
	await get_tree().create_timer(0.5).timeout
	return_to_chase()

func start_heavy_bite():
	play_anim("Attack2")
	
	# Visual Warning
	modulate = Color(1.5, 1.5, 1, 1) 
	
	await get_tree().create_timer(1.0).timeout
	modulate = Color.WHITE
	
	# --- THE MATH CHECK (Physics Engine Bypass) ---
	# We rely on raw distance. No collision shapes needed.
	
	if player != null:
		# 1. Where is the mouth?
		var mouth_pos = attack_hitbox_2.global_position
		
		# 2. Where is the player?
		var player_pos = player.global_position
		
		# 3. Calculate distance (Pixel distance)
		var distance = mouth_pos.distance_to(player_pos)
		
		print(">>> DISTANCE CHECK: Player is ", distance, " pixels away.")
		
		# 4. If close enough (80 pixels is a good bite range), apply pain.
		# You can increase 80.0 to 100.0 if it feels too short.
		if distance < 100.0:
			print(">>> MATH SAYS HIT! Applying Damage.")
			if player.has_method("take_damage"):
				player.take_damage(DAMAGE_ATK_2, global_position)
	
	# -----------------------------------------------
	if get_tree() == null: 
		return
	# Recovery
	await get_tree().create_timer(1.0).timeout
	return_to_chase()

func return_to_chase():
	if not is_dying:
		current_state = State.CHASE

# ==============================================================================
# 6. HITBOX SIGNALS
# ==============================================================================

# SIGNAL 1: Scratch (Standard Damage)
func _on_attack_hitbox_1_body_entered(body: Node2D) -> void:
	print("Hit something: ", body.name) # DEBUG PRINT
	if body.name == "Player": # Or body.is_in_group("Player")
		if body.has_method("take_damage"):
		   # Deal 10 damage, pass enemy position for knockback calculation
			body.take_damage(DAMAGE_ATK_1, global_position) 

# SIGNAL 2: Bite (Damage + Knockback)
# MAKE SURE THIS IS CONNECTED IN NODE TAB!
func _on_attack_hitbox_2_body_entered(body):
	# 1. CHECK THE SWITCH
	if is_biting_active == false:
		return # Ignore collisions if we aren't biting right now
		
	# 2. DAMAGE LOGIC
	if body.has_method("take_damage"):
		print(">>> CRUNCH! Bit the player!")
		body.take_damage(DAMAGE_ATK_2, global_position)
		
		# Turn off immediately so we don't hit 60 times a second
		is_biting_active = false
# ==============================================================================
# 7. HELPERS
# ==============================================================================

func take_damage(amount, _attacker_pos = Vector2.ZERO):
	if is_dying: return
	current_health -= amount
	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if current_health <= 0:
		die()

func die():
	is_dying = true
	velocity.x = 0
	attack_hitbox_1.monitoring = false
	attack_hitbox_2.monitoring = false
	play_anim("Die")
	await get_tree().create_timer(1.5).timeout
	queue_free()

func can_see_player():
	if not player: return false
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE: return false
	return true

func play_anim(anim_name):
	if sprite.animation != anim_name:
		sprite.play(anim_name)

# --- SAFE DIRECTION FLIPPING ---
# This version does NOT hardcode positions. It trusts your Editor placement.
func face_direction(dir):
	if dir > 0:
		# Face Right
		sprite.flip_h = false
		wall_checker.scale.x = 1
		
		# Ensure hitboxes point right
		attack_hitbox_1.scale.x = 1
		attack_hitbox_2.scale.x = 1
		
		# Flip the X position to be Positive (Right side)
		wall_checker.position.x = abs(wall_checker.position.x)
		floor_checker.position.x = abs(floor_checker.position.x)
		
	elif dir < 0:
		# Face Left
		sprite.flip_h = true
		wall_checker.scale.x = -1
		
		# Ensure hitboxes point left
		attack_hitbox_1.scale.x = -1
		attack_hitbox_2.scale.x = -1
		
		# Flip the X position to be Negative (Left side)
		wall_checker.position.x = -abs(wall_checker.position.x)
		floor_checker.position.x = -abs(floor_checker.position.x)
