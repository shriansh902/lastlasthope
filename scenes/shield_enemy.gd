extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION
# ==============================================================================
const GRAVITY = 980.0
const MOVE_SPEED = 80.0   # Very slow and heavy
const MAX_HEALTH = 80     # Beefy health pool

# Intelligence Ranges
const SIGHT_RANGE = 640.0
const ATTACK_RANGE = 50.0
const SHIELD_TRIGGER_RANGE = 120.0 # Reacts sooner to raise shield

# State Machine (Notice NO JUMP state)
enum State { IDLE, CHASE, ATTACK, SHIELD, DIE }
var current_state = State.IDLE

var current_health = MAX_HEALTH
var is_dying = false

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

# ==============================================================================
# 3. PHYSICS LOOP
# ==============================================================================
func _physics_process(delta):
	# Apply Gravity (He still needs to fall if he spawns in air)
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
		State.SHIELD:
			process_shield_state()
		State.ATTACK:
			pass # handled by coroutine
	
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
	
	# --- 1. SHIELD REFLEX ---
	if dist < SHIELD_TRIGGER_RANGE:
		if "is_attacking" in player and player.is_attacking:
			enter_shield_mode()
			return
	
	# --- 2. ATTACK LOGIC ---
	if dist <= ATTACK_RANGE:
		start_attack()
		return
	
	# --- 3. MOVEMENT & COLLISION CHECKS ---
	
	# Check for obstacles BEFORE moving
	var is_facing_wall = wall_checker.is_colliding()
	var is_at_cliff_edge = is_on_floor() and not floor_checker.is_colliding()
	
	if is_facing_wall or is_at_cliff_edge:
		# OBSTACLE DETECTED:
		# Since I cannot jump, I must stop here.
		velocity.x = 0
		play_anim("Idle")
		# I will just stare at the player until they move to a reachable spot
	else:
		# PATH CLEAR: Move!
		face_direction(dir_to_player)
		velocity.x = dir_to_player * MOVE_SPEED
		play_anim("Run")

func process_shield_state():
	velocity.x = 0
	play_anim("Shielding")
	
	var dist = global_position.distance_to(player.global_position)
	# If player runs away, lower shield and chase
	if dist > SHIELD_TRIGGER_RANGE * 2:
		current_state = State.CHASE

# ==============================================================================
# 5. ACTION FUNCTIONS
# ==============================================================================

func enter_shield_mode():
	current_state = State.SHIELD
	velocity.x = 0
	print("Tank raised SHIELD!")
	
	# Hold shield for 2.5 seconds (longer than before because he is slow)
	await get_tree().create_timer(2.5).timeout
	
	if current_state == State.SHIELD and not is_dying:
		current_state = State.CHASE

func start_attack():
	current_state = State.ATTACK
	velocity.x = 0
	
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	play_anim("Attack")
	
	# Heavy Attack Timing
	await get_tree().create_timer(0.5).timeout # Windup
	attack_hitbox.monitoring = true
	
	await get_tree().create_timer(0.3).timeout # Active Hitbox
	attack_hitbox.monitoring = false
	
	await get_tree().create_timer(1.0).timeout # Recovery (Slow)
	
	if not is_dying:
		current_state = State.CHASE

# ==============================================================================
# 6. DAMAGE & HELPERS
# ==============================================================================

func take_damage(amount, attacker_pos = Vector2.ZERO):
	if is_dying: return

	# SHIELD BLOCK LOGIC
	if current_state == State.SHIELD:
		var attack_dir_x = attacker_pos.x - global_position.x
		var is_attack_from_right = attack_dir_x > 0
		var am_i_facing_right = not sprite.flip_h
		
		# If attack comes from the front -> BLOCK
		if is_attack_from_right == am_i_facing_right:
			print("TANK BLOCKED THE HIT!")
			return 

	# TAKE DAMAGE
	current_health -= amount
	print("Tank Hit! HP:", current_health)
	
	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	
	if current_health <= 0:
		die()

func die():
	is_dying = true
	velocity.x = 0
	attack_hitbox.monitoring = false
	play_anim("Die")
	await get_tree().create_timer(1.5).timeout
	queue_free()

func can_see_player():
	if not player: return false
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE: return false
	if "is_invisible" in player and player.is_invisible: return false
	return true

func play_anim(anim_name):
	if sprite.animation != anim_name:
		sprite.play(anim_name)

func face_direction(dir):
	if current_state == State.SHIELD: return 

	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		floor_checker.position.x = 20 # Wider stance
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		floor_checker.position.x = -20


func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player": # Or body.is_in_group("Player")
		if body.has_method("take_damage"):
		   # Deal 10 damage, pass enemy position for knockback calculation
			body.take_damage(20, global_position) 
