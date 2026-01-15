extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION
# ==============================================================================
const GRAVITY = 980.0
const MOVE_SPEED = 80.0   
const MAX_HEALTH = 80     

const KNOCKBACK_FORCE = 100.0 
const KNOCKBACK_FRICTION = 600.0

# Intelligence Ranges
const SIGHT_RANGE = 640.0
const ATTACK_RANGE = 50.0
const SHIELD_TRIGGER_RANGE = 120.0 

# Combat Settings
const SHIELD_BREAK_THRESHOLD = 15 # Damage needed to break guard
const SHIELD_CHANCE = 0.6         # 6 in 10 chance to block

# State Machine
enum State { IDLE, CHASE, ATTACK, SHIELD, STUNNED, DIE }
var current_state = State.IDLE

var current_health = MAX_HEALTH
var stun_duration = 0.0
var reaction_cooldown = 0.0 # Timer to prevent "spamming" the RNG check

# ==============================================================================
# 2. REFERENCES
# ==============================================================================
@onready var sprite = $AnimatedSprite2D
@onready var wall_checker = $WallChecker
@onready var floor_checker = $FloorChecker
@onready var attack_hitbox = $AttackHitbox
@onready var player = null 

func _ready():
	player = get_parent().get_node_or_null("Player")
	attack_hitbox.monitoring = false 
	current_health = MAX_HEALTH

# ==============================================================================
# 3. PHYSICS LOOP
# ==============================================================================
func _physics_process(delta):
	# Cooldown management
	if reaction_cooldown > 0:
		reaction_cooldown -= delta

	# Apply Gravity
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# Dead physics (slide to stop)
	if current_state == State.DIE:
		velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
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
		State.SHIELD:
			process_shield_state()
		State.STUNNED:
			process_stunned_state(delta)
		State.ATTACK:
			pass 
	
	move_and_slide()

# ==============================================================================
# 4. LOGIC FUNCTIONS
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
	
	# --- 1. RANDOM SHIELD REFLEX ---
	# Only check if close enough, and cooldown is ready
	if dist < SHIELD_TRIGGER_RANGE and reaction_cooldown <= 0:
		# Check if player script has 'is_attacking' or check specific state
		# Assuming your player script has a variable 'ActiveState' or 'is_attacking'
		# We check if player is in an ATTACK state (index > 8 based on your player enum)
		var player_attacking = false
		if "ActiveState" in player:
			# Adjust this logic to match how YOU detect player attacks
			# Based on your Player Enum, ATTACK states start around index 9
			if player.ActiveState >= 9 and player.ActiveState <= 19: 
				player_attacking = true
		
		if player_attacking:
			reaction_cooldown = 2.0 # Wait 2 seconds before trying to react again
			
			# ROLL THE DICE: 6 in 10 chance (0.6)
			if randf() <= SHIELD_CHANCE:
				enter_shield_mode()
				return
			else:
				print("Enemy failed reflex roll - staying vulnerable!")
	
	# --- 2. ATTACK LOGIC ---
	if dist <= ATTACK_RANGE:
		start_attack()
		return
	
	# --- 3. MOVEMENT ---
	var is_facing_wall = wall_checker.is_colliding()
	var is_at_cliff_edge = is_on_floor() and not floor_checker.is_colliding()
	
	if is_facing_wall or is_at_cliff_edge:
		velocity.x = 0
		play_anim("Idle")
	else:
		face_direction(dir_to_player)
		velocity.x = dir_to_player * MOVE_SPEED
		play_anim("Run")

func process_shield_state():
	velocity.x = 0
	play_anim("Shielding")
	
	var dist = global_position.distance_to(player.global_position)
	if dist > SHIELD_TRIGGER_RANGE * 2:
		current_state = State.CHASE

func process_stunned_state(delta):
	velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
	stun_duration -= delta
	if stun_duration <= 0:
		current_state = State.CHASE

# ==============================================================================
# 5. ACTION FUNCTIONS
# ==============================================================================

func enter_shield_mode():
	current_state = State.SHIELD
	velocity.x = 0
	print("Reflex Successful: Tank raised SHIELD!")
	
	await get_tree().create_timer(2.0).timeout
	
	if current_state == State.SHIELD:
		current_state = State.CHASE

func start_attack():
	current_state = State.ATTACK
	velocity.x = 0
	
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	play_anim("Attack")
	
	await get_tree().create_timer(0.5).timeout 
	
	if current_state != State.ATTACK: return
	
	attack_hitbox.monitoring = true
	await get_tree().create_timer(0.3).timeout 
	attack_hitbox.monitoring = false
	
	await get_tree().create_timer(1.0).timeout 
	
	if current_state == State.ATTACK:
		current_state = State.CHASE

# ==============================================================================
# 6. DAMAGE LOGIC
# ==============================================================================

func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO, custom_velocity: Vector2 = Vector2.ZERO) -> void:
	if current_state == State.DIE: return

	# --- A. BLOCKING & GUARD BREAK LOGIC ---
	if current_state == State.SHIELD:
		var attack_dir_x = knockback_source_pos.x - global_position.x
		var is_attack_from_right = attack_dir_x > 0
		var am_i_facing_right = not sprite.flip_h
		
		# Check if attack is from the front
		if is_attack_from_right == am_i_facing_right:
			
			# NEW: GUARD BREAK CHECK
			if amount >= SHIELD_BREAK_THRESHOLD:
				print(">>> GUARD BREAK! Damage: ", amount)
				# Force him out of shield state
				current_state = State.STUNNED
				# Proceed to take damage below (Don't return!)
				
			else:
				# Normal Block
				print("TANK BLOCKED! (Damage blocked: ", amount, ")")
				velocity.x = -sign(attack_dir_x) * 50 
				return # NO DAMAGE TAKEN

	# --- B. APPLY DAMAGE ---
	current_health -= amount
	print("Tank Hit! HP:", current_health)
	
	# --- C. PHYSICS (VELOCITY FIRST) ---
	if custom_velocity != Vector2.ZERO:
		# Uppercut Logic
		velocity = custom_velocity
		stun_duration = 1.2
	else:
		# Normal Hit Logic
		# If we just broke his guard, give him a longer stun
		if current_state == State.SHIELD: # (Logic edge case catch)
			stun_duration = 2.0 
		else:
			stun_duration = 0.5 

		if knockback_source_pos != Vector2.ZERO:
			var dir = (global_position - knockback_source_pos).normalized()
			velocity.x = dir.x * KNOCKBACK_FORCE
			velocity.y = -100 
	
	# --- D. CHECK DEATH ---
	if current_health <= 0:
		die()
		return
		
	# --- E. ENTER STUN ---
	# Note: If we broke the guard, we already set STUNNED above, but this confirms it.
	attack_hitbox.monitoring = false
	current_state = State.STUNNED
	
	modulate = Color.RED
	play_anim("Hurt")
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE

func die():
	current_state = State.DIE
	velocity.x = 0
	attack_hitbox.set_deferred("monitoring", false)
	play_anim("Die")
	$CollisionShape2D.set_deferred("disabled", true)
	await get_tree().create_timer(2.0).timeout
	queue_free()

# ==============================================================================
# 7. HELPERS
# ==============================================================================

func can_see_player():
	if not player: return false
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE: return false
	if "is_invisible" in player and player.is_invisible: return false
	return true

func play_anim(anim_name):
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name:
			sprite.play(anim_name)

func face_direction(dir):
	if current_state == State.SHIELD or current_state == State.STUNNED: 
		return 

	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		floor_checker.position.x = 20
		attack_hitbox.scale.x = 1
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		floor_checker.position.x = -20
		attack_hitbox.scale.x = -1

func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player": 
		if body.has_method("take_damage"):
			body.take_damage(20, global_position)
