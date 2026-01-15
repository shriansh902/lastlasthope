extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION
# ==============================================================================
const GRAVITY = 980.0
const MOVE_SPEED = 100.0   
const MAX_HEALTH = 150     

const SIGHT_RANGE = 800.0
const ATTACK_RANGE = 100.0

# Damage Stats
const DAMAGE_ATK_1 = 15    # Scratch
const DAMAGE_ATK_2 = 35    # Bite
const KNOCKBACK_FORCE = 400.0 
const KNOCKBACK_FRICTION = 600.0

var is_biting_active = false  # The Safety Switch

# Added STUNNED state
enum State { IDLE, CHASE, ATTACK, STUNNED, DIE }
var current_state = State.IDLE
var current_health = MAX_HEALTH
var stun_duration = 0.0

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
	current_health = MAX_HEALTH
	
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
		State.ATTACK:
			# Stop moving while attacking
			pass 
		State.STUNNED:
			process_stunned_state(delta)
	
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
	if dist <= ATTACK_RANGE:
		decide_attack() 
		return
		
	# --- 2. MOVEMENT LOGIC ---
	face_direction(dir_to_player)
	
	# Only check for cliffs
	var is_at_edge = is_on_floor() and not floor_checker.is_colliding()
	
	if is_at_edge:
		velocity.x = 0
		play_anim("Idle")
	else:
		velocity.x = dir_to_player * MOVE_SPEED
		play_anim("Run")

func process_stunned_state(delta):
	velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
	stun_duration -= delta
	if stun_duration <= 0:
		current_state = State.CHASE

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
	
	# Check if stunned during windup
	if current_state != State.ATTACK: return
	
	# 1. Turn on
	attack_hitbox_1.monitoring = true
	
	# 2. Manual Hit Check (Physics Bypass)
	await get_tree().physics_frame
	var bodies = attack_hitbox_1.get_overlapping_bodies()
	
	if bodies.size() > 0:
		for body in bodies:
			_on_attack_hitbox_1_body_entered(body)
		
	# Cleanup
	await get_tree().create_timer(0.2).timeout
	attack_hitbox_1.monitoring = false
	
	await get_tree().create_timer(0.5).timeout
	if current_state == State.ATTACK:
		return_to_chase()

func start_heavy_bite():
	play_anim("Attack2")
	
	# Visual Warning
	modulate = Color(1.5, 1.5, 1, 1) 
	
	await get_tree().create_timer(1.0).timeout
	modulate = Color.WHITE
	
	# Check if stunned during windup
	if current_state != State.ATTACK: return
	
	# --- THE MATH CHECK (Physics Engine Bypass) ---
	if player != null:
		var mouth_pos = attack_hitbox_2.global_position
		var player_pos = player.global_position
		var distance = mouth_pos.distance_to(player_pos)
		
		# print(">>> DISTANCE CHECK: Player is ", distance, " pixels away.")
		
		if distance < 100.0:
			if player.has_method("take_damage"):
				player.take_damage(DAMAGE_ATK_2, global_position)
	
	if get_tree() == null: 
		return
	# Recovery
	await get_tree().create_timer(1.0).timeout
	if current_state == State.ATTACK:
		return_to_chase()

func return_to_chase():
	if current_state != State.DIE:
		current_state = State.CHASE

# ==============================================================================
# 6. HITBOX SIGNALS
# ==============================================================================

func _on_attack_hitbox_1_body_entered(body: Node2D) -> void:
	if body.name == "Player": 
		if body.has_method("take_damage"):
			body.take_damage(DAMAGE_ATK_1, global_position) 

# Bite Signal (Unused but kept for safety if Math Check fails)
func _on_attack_hitbox_2_body_entered(body):
	if is_biting_active == false: return 
	if body.has_method("take_damage"):
		body.take_damage(DAMAGE_ATK_2, global_position)
		is_biting_active = false

# ==============================================================================
# 7. HELPERS & DAMAGE
# ==============================================================================

# Updated Damage Function with Launch Logic
func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO, custom_velocity: Vector2 = Vector2.ZERO) -> void:
	if current_state == State.DIE: return

	# 1. Take Damage
	current_health -= amount
	print("Beast Hit! HP:", current_health)
	
	# 2. Apply Velocity (BEFORE checking death)
	if custom_velocity != Vector2.ZERO:
		# Uppercut / Special Launch
		velocity = custom_velocity
		stun_duration = 1.2
	else:
		# Normal Hit
		stun_duration = 0.5
		if knockback_source_pos != Vector2.ZERO:
			var dir = (global_position - knockback_source_pos).normalized()
			velocity.x = dir.x * KNOCKBACK_FORCE
			velocity.y = -150 
	
	# 3. Check Death
	if current_health <= 0:
		die()
		return
		
	# 4. Enter Stun
	current_state = State.STUNNED
	# Turn off hitboxes so he doesn't hurt you while stunned
	attack_hitbox_1.monitoring = false
	
	modulate = Color.RED
	play_anim("Hurt") # Make sure you have a 'Hurt' animation!
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE

func die():
	current_state = State.DIE
	velocity.x = 0
	attack_hitbox_1.set_deferred("monitoring", false)
	attack_hitbox_2.set_deferred("monitoring", false)
	play_anim("Die")
	
	# Disable collision
	$CollisionShape2D.set_deferred("disabled", true)
	
	await get_tree().create_timer(2.0).timeout
	queue_free()

func can_see_player():
	if not player: return false
	var dist = global_position.distance_to(player.global_position)
	if dist > SIGHT_RANGE: return false
	return true

func play_anim(anim_name):
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name:
			sprite.play(anim_name)

func face_direction(dir):
	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		attack_hitbox_1.scale.x = 1
		attack_hitbox_2.scale.x = 1
		wall_checker.position.x = abs(wall_checker.position.x)
		floor_checker.position.x = abs(floor_checker.position.x)
		
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		attack_hitbox_1.scale.x = -1
		attack_hitbox_2.scale.x = -1
		wall_checker.position.x = -abs(wall_checker.position.x)
		floor_checker.position.x = -abs(floor_checker.position.x)
