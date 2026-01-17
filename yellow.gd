extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION & SETTINGS
# ==============================================================================
# Physics constants
const GRAVITY = 980.0
const MOVE_SPEED = 600.0
const JUMP_FORCE = -200.0
const KNOCKBACK_FORCE = 150.0 
const KNOCKBACK_FRICTION = 900.0

# Intelligence ranges
const SIGHT_RANGE = 640.0   
const ATTACK_RANGE = 40.0   
const RETREAT_RANGE = 30.0  

# Health & Combat Settings
@export var max_health: int = 150
var current_health: int = 150
var stun_duration: float = 0.0

# State Machine
enum State { IDLE, CHASE, RETREAT, ATTACK, JUMP, STUNNED, DEATH }
var current_state = State.IDLE

# Jump Timer
var jump_cooldown_timer = 0.0
const JUMP_COOLDOWN_TIME = 30.0 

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
	current_health = max_health # Set initial health

	# Signal Connection
	if not attack_hitbox.body_entered.is_connected(_on_attack_hitbox_body_entered):
		attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	
	# Safety Check
	attack_hitbox.monitoring = false
	attack_hitbox.monitorable = true 
	
	if not player:
		push_error("Enemy could not find node named 'Player'!")

# ==============================================================================
# 3. PHYSICS LOOP
# ==============================================================================
func _physics_process(delta):
	apply_gravity(delta)
	
	if jump_cooldown_timer > 0:
		jump_cooldown_timer -= delta
	
	# Dead logic: slide to a stop
	if current_state == State.DEATH:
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
		State.RETREAT:
			process_retreat_state()
		State.ATTACK:
			process_attack_state()
		State.JUMP:
			process_jump_state()
		State.STUNNED:
			process_stunned_state(delta)
			
	move_and_slide()

# ==============================================================================
# 4. LOGIC FUNCTIONS
# ==============================================================================

func apply_gravity(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta

# --- DAMAGE FUNCTION (Logic Only, No UI) ---
func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO, custom_velocity: Vector2 = Vector2.ZERO) -> void:
	if current_state == State.DEATH:
		return 
	
	current_health -= amount
	# Optional: Print to console so you know it worked
	print("Enemy Hit! HP Left: ", current_health) 
	
	if current_health <= 0:
		die()
		return
	
	# STUN LOGIC
	is_attacking = false
	attack_hitbox.monitoring = false 
	current_state = State.STUNNED
	
	# Random stun time between 0.6s and 1.0s
	
	if custom_velocity != Vector2.ZERO:
		velocity = custom_velocity
		stun_duration = 1.2
	# KNOCKBACK LOGIC
	else :
		stun_duration = randf_range(0.09, 0.3)
		if knockback_source_pos != Vector2.ZERO:
			var dir = (global_position - knockback_source_pos).normalized()
			velocity.x = dir.x * KNOCKBACK_FORCE
			velocity.y = -150 
	
	play_anim("Hurt")

func die():
	current_state = State.DEATH
	play_anim("Die") 
	
	# Disable collisions so player walks through corpse
	$CollisionShape2D.set_deferred("disabled", true)
	attack_hitbox.set_deferred("monitoring", false)
	
	# Wait 2 seconds then delete
	await get_tree().create_timer(2.0).timeout
	queue_free()

func process_stunned_state(delta):
	# Slide to a stop while stunned
	velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
	
	stun_duration -= delta
	if stun_duration <= 0:
		current_state = State.CHASE

# --- EXISTING MOVEMENT LOGIC ---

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

func face_direction(dir):
	if dir > 0:
		sprite.flip_h = false
		wall_checker.scale.x = 1
		floor_checker.position.x = 15 
		attack_hitbox.scale.x = 1 
	elif dir < 0:
		sprite.flip_h = true
		wall_checker.scale.x = -1
		floor_checker.position.x = -15
		attack_hitbox.scale.x = -1 

func perform_jump():
	if jump_cooldown_timer > 0: return
	velocity.y = JUMP_FORCE
	play_anim("Jump")
	current_state = State.JUMP
	jump_cooldown_timer = JUMP_COOLDOWN_TIME

func start_random_attack():
	is_attacking = true
	current_state = State.ATTACK
	
	var dir = global_position.direction_to(player.global_position).x
	face_direction(dir)
	
	var attack_id = (randi() % 3) + 1 
	var anim_name = "Attack" + str(attack_id)
	play_anim(anim_name)
	
	await get_tree().create_timer(0.3).timeout
	
	# Check if stunned during windup
	if current_state != State.ATTACK: return
	
	attack_hitbox.monitoring = true
	
	await get_tree().physics_frame
	
	if attack_hitbox.has_overlapping_bodies():
		for body in attack_hitbox.get_overlapping_bodies():
			_on_attack_hitbox_body_entered(body)
	
	await get_tree().create_timer(0.2).timeout
	
	attack_hitbox.monitoring = false
	
	await get_tree().create_timer(0.5).timeout
	
	if current_state == State.ATTACK:
		is_attacking = false
		current_state = State.CHASE

func play_anim(anim_name):
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name:
			sprite.play(anim_name)
	else:
		# Useful debug to see if you are missing "Hurt" or "Death"
		print("Missing Animation: ", anim_name)

func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player": 
		if body.has_method("take_damage"):
			body.take_damage(10, global_position)
			
