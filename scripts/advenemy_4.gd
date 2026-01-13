extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION & SETTINGS
# ==============================================================================
# Physics constants
const GRAVITY = 980.0
const MOVE_SPEED = 500.0
const JUMP_FORCE = -200.0

# Intelligence ranges
const SIGHT_RANGE = 640.0   
const ATTACK_RANGE = 40.0   
const RETREAT_RANGE = 30.0  

# State Machine
enum State { IDLE, CHASE, RETREAT, ATTACK, JUMP }
var current_state = State.IDLE

# Jump Timer
var jump_cooldown_timer = 0.0
const JUMP_COOLDOWN_TIME = 20.0 

# Combat State
var is_attacking = false

# ==============================================================================
# 2. REFERENCES
# ==============================================================================
@onready var sprite = $AnimatedSprite2D
@onready var wall_checker = $WallChecker 
@onready var floor_checker = $FloorChecker
@onready var attack_hitbox = $AttackHitbox 
var player = null 

func _ready():
	player = get_parent().get_node_or_null("Player")
	
	# Force connection just in case editor disconnected it
	if not attack_hitbox.body_entered.is_connected(_on_attack_hitbox_body_entered):
		attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
		print("Signal was broken, reconnected it via code!")    
	attack_hitbox.monitoring = false
	
	if not player:
		push_error("Enemy could not find node named 'Player'!")
		
	# --- FIX 1: SAFETY OFF BY DEFAULT ---
	# Ensure the hitbox doesn't hurt anyone until we attack
	# Note: In the Inspector, keep CollisionShape2D 'Disabled' UNCHECKED.
	attack_hitbox.monitoring = false
	attack_hitbox.monitorable = true 

# ==============================================================================
# 3. PHYSICS LOOP
# ==============================================================================
func _physics_process(delta):
	apply_gravity(delta)
	
	if jump_cooldown_timer > 0:
		jump_cooldown_timer -= delta
	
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
		State.RETREAT:
			process_retreat_state()
		State.ATTACK:
			process_attack_state()
		State.JUMP:
			process_jump_state()
			
	move_and_slide()

# ==============================================================================
# 4. LOGIC FUNCTIONS
# ==============================================================================

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta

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
	
	if dist <= RETREAT_RANGE:
		current_state = State.RETREAT
		return
	elif dist <= ATTACK_RANGE:
		start_random_attack()
		return
		
	face_direction(dir_to_player)
	velocity.x = dir_to_player * MOVE_SPEED
	play_anim("Run")
	
	# Ledge & Wall Logic
	if is_on_floor() and not floor_checker.is_colliding():
		perform_jump()
	
	if is_on_wall() or wall_checker.is_colliding():
		if is_on_floor():
			perform_jump()
			
	if player.global_position.y < global_position.y - 100 and is_on_floor() and abs(player.global_position.x - global_position.x) < 100:
		perform_jump()

func process_retreat_state():
	if not can_see_player():
		current_state = State.IDLE
		return
		
	var dist = global_position.distance_to(player.global_position)
	var dir_away = -global_position.direction_to(player.global_position).x
	
	face_direction(-dir_away) 
	velocity.x = dir_away * (MOVE_SPEED * 0.8) 
	play_anim("Run") 
	
	if dist > RETREAT_RANGE * 1.5:
		current_state = State.CHASE

func process_attack_state():
	velocity.x = 0
	if not is_attacking:
		current_state = State.CHASE

func process_jump_state():
	var dir = global_position.direction_to(player.global_position).x
	velocity.x = dir * MOVE_SPEED * 0.8
	if is_on_floor():
		current_state = State.CHASE

# ==============================================================================
# 5. HELPER FUNCTIONS
# ==============================================================================

func can_see_player():
	if not player: return false
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE: return false
	if "is_invisible" in player and player.is_invisible: return false
	return true

# --- FIX 2: FLIP THE HITBOX ---
func face_direction(dir):
	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		floor_checker.position.x = 15 
		attack_hitbox.scale.x = 1 # Flip Hitbox Right
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		floor_checker.position.x = -15
		attack_hitbox.scale.x = -1 # Flip Hitbox Left

func perform_jump():
	if jump_cooldown_timer > 0: return
	velocity.y = JUMP_FORCE
	play_anim("Jump")
	current_state = State.JUMP
	jump_cooldown_timer = JUMP_COOLDOWN_TIME

# --- FIX 3: RELIABLE ATTACK LOGIC ---
func start_random_attack():
	is_attacking = true
	current_state = State.ATTACK
	
	# 1. Face player
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	
	# 2. Play Anim
	var attack_id = (randi() % 3) + 1 
	var anim_name = "Attack" + str(attack_id)
	play_anim(anim_name)
	
	# 3. Windup
	await get_tree().create_timer(0.3).timeout
	
	# 4. TURN ON HITBOX
	attack_hitbox.monitoring = true
	
	# --- THE MISSING FIX ---
	# Wait 1 frame for Godot to find the player
	await get_tree().physics_frame
	
	# Manually hit anyone who is ALREADY inside
	if attack_hitbox.has_overlapping_bodies():
		for body in attack_hitbox.get_overlapping_bodies():
			# Call the damage function directly!
			_on_attack_hitbox_body_entered(body)
	# -----------------------
	
	# 5. Active Frames
	await get_tree().create_timer(0.2).timeout
	
	# 6. Turn Off
	attack_hitbox.monitoring = false
	
	# 7. Recovery
	await get_tree().create_timer(0.5).timeout
	
	is_attacking = false
	current_state = State.CHASE
func play_anim(anim_name):
	if sprite.animation != anim_name:
		sprite.play(anim_name)

# --- DAMAGE SIGNAL ---
func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player": # Or body.is_in_group("Player")
		if body.has_method("take_damage"):
		   # Deal 10 damage, pass enemy position for knockback calculation
			body.take_damage(10, global_position) 
