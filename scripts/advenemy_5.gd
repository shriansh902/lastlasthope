extends CharacterBody2D

# ==============================================================================
# 1. CONFIGURATION
# ==============================================================================
const GRAVITY = 980.0
const MOVE_SPEED = 80.0

# Ranges
const SIGHT_RANGE = 640.0
const ATTACK_RANGE = 60.0
const ATTACK_COOLDOWN = 1.5

# Combat Settings
@export var damage_amount : int = 20
# Normal hit pushes slightly, Smash hit pushes hard
var normal_knockback = Vector2(300, -200)
var smash_knockback = Vector2(500, -400) 

# Health & Physics
@export var max_health: int = 60
var current_health: int = 60
const KNOCKBACK_FRICTION = 600.0 

# HIT FRAMES
@export var hit_frame_1 : int = 6
@export var hit_frame_2 : int = 18
@export var smash_frame : int = 30

# ==============================================================================
# 2. NODES & STATE
# ==============================================================================
enum State { ROAM, CHASE, ATTACK, STUNNED, DIE }
var current_state = State.ROAM

var can_attack = true
var attack_timer = 0.0
var stun_duration = 0.0

@onready var anim = $AnimatedSprite2D
@onready var wall_checker = $WallChecker
@onready var floor_checker = $FloorChecker
@onready var attack_area = $AttackHitbox 
@onready var attack_shape = $AttackHitbox/CollisionShape2D1 # Verify this name!
var player = null

func _ready():
	player = get_parent().get_node_or_null("Player")
	current_health = max_health
	
	# --- FIX 1: CONNECT SIGNALS PROPERLY ---
	if not anim.frame_changed.is_connected(_on_frame_changed):
		anim.frame_changed.connect(_on_frame_changed)
	if not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)
	
	# Connect the Area2D signal so we don't miss hits!
	if not attack_area.body_entered.is_connected(_on_attack_hitbox_body_entered):
		attack_area.body_entered.connect(_on_attack_hitbox_body_entered)
	
	# Safety: Ensure hitbox is off at start
	attack_shape.disabled = true
	attack_area.monitoring = true
	attack_area.monitorable = true

func _physics_process(delta):
	# Apply Gravity
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	
	# Dead Physics
	if current_state == State.DIE:
		velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
		move_and_slide()
		return
	
	# Cooldowns
	if not can_attack:
		attack_timer -= delta
		if attack_timer <= 0:
			can_attack = true

	if not player: 
		current_state = State.ROAM

	match current_state:
		State.ROAM:
			process_roam_state()
		State.CHASE:
			process_chase_state()
		State.ATTACK:
			process_attack_state()
		State.STUNNED:
			process_stunned_state(delta)
			
	move_and_slide()

# ==============================================================================
# 3. STATE LOGIC
# ==============================================================================

func process_roam_state():
	play_anim("Run")
	velocity.x = MOVE_SPEED * direction_sign()
	
	if wall_checker.is_colliding() or (is_on_floor() and !floor_checker.is_colliding()):
		flip_direction()
		
	if can_see_player():
		current_state = State.CHASE

func process_chase_state():
	if not can_see_player():
		current_state = State.ROAM
		return

	var dist = global_position.distance_to(player.global_position)
	var dir_to_player = 1 if player.global_position.x > global_position.x else -1
	
	if dist <= ATTACK_RANGE:
		if can_attack:
			enter_attack_state()
		else:
			velocity.x = 0
			play_anim("Idle")
			face_direction(dir_to_player)
		return

	face_direction(dir_to_player)
	
	if floor_checker.is_colliding() and not wall_checker.is_colliding():
		velocity.x = dir_to_player * MOVE_SPEED
		play_anim("Run")
	else:
		velocity.x = 0
		play_anim("Idle")

func enter_attack_state():
	current_state = State.ATTACK
	velocity.x = 0
	anim.play("Attack")
	can_attack = false
	attack_timer = ATTACK_COOLDOWN

func process_attack_state():
	velocity.x = 0
	# Logic handled by signals

func process_stunned_state(delta):
	velocity.x = move_toward(velocity.x, 0, KNOCKBACK_FRICTION * delta)
	stun_duration -= delta
	if stun_duration <= 0:
		current_state = State.CHASE

# ==============================================================================
# 4. DAMAGE LOGIC (Self)
# ==============================================================================

func take_damage(amount: int, knockback_source_pos: Vector2 = Vector2.ZERO, custom_velocity: Vector2 = Vector2.ZERO) -> void:
	if current_state == State.DIE: return

	# 1. Take Damage
	current_health -= amount
	print("Enemy Hit! HP: ", current_health)
	
	# 2. Physics First
	if custom_velocity != Vector2.ZERO:
		velocity = custom_velocity
		stun_duration = 1.2
	else:
		stun_duration = 0.5
		if knockback_source_pos != Vector2.ZERO:
			var dir = (global_position.x - knockback_source_pos.x) 
			if dir > 0: dir = 1
			else: dir = -1
			velocity.x = dir * 150
			velocity.y = -150

	# 3. Check Death
	if current_health <= 0:
		die()
		return

	# 4. Enter Stun
	current_state = State.STUNNED
	attack_shape.set_deferred("disabled", true) # Interrupt our own attack!
	
	if anim.sprite_frames.has_animation("Hurt"):
		anim.play("Hurt")

func die():
	current_state = State.DIE
	attack_shape.disabled = true
	anim.play("Die")

# ==============================================================================
# 5. HELPERS
# ==============================================================================

func face_direction(dir):
	if current_state == State.ATTACK or current_state == State.DIE or current_state == State.STUNNED:
		return

	if dir > 0 and anim.flip_h: 
		flip_direction()
	elif dir < 0 and not anim.flip_h:
		flip_direction()

func flip_direction():
	anim.flip_h = !anim.flip_h
	if anim.flip_h:
		attack_area.scale.x = -1 
		wall_checker.target_position.x = -abs(wall_checker.target_position.x)
		floor_checker.position.x = -abs(floor_checker.position.x)
	else:
		attack_area.scale.x = 1
		wall_checker.target_position.x = abs(wall_checker.target_position.x)
		floor_checker.position.x = abs(floor_checker.position.x)

func direction_sign():
	return -1 if anim.flip_h else 1

func play_anim(anim_name):
	if anim.animation != anim_name:
		anim.play(anim_name)

func can_see_player():
	if not player: return false
	return global_position.distance_to(player.global_position) <= SIGHT_RANGE

# ==============================================================================
# 6. HIT LOGIC (The Fixed Part)
# ==============================================================================

func _on_animation_finished():
	if anim.animation == "Attack":
		attack_shape.disabled = true
		current_state = State.CHASE
	elif anim.animation == "Die":
		queue_free()
	elif anim.animation == "Hurt":
		if current_state != State.DIE:
			current_state = State.CHASE

func _on_frame_changed():
	if anim.animation == "Attack":
		var frame = anim.frame
		if frame == hit_frame_1 or frame == hit_frame_2:
			attack_shape.disabled = false
			check_hit(false)
		elif frame == smash_frame:
			attack_shape.disabled = false
			check_hit(true)
		else:
			attack_shape.disabled = true

# --- FIX 2: Correctly calling Damage on Player ---
func check_hit(is_smash : bool):
	var bodies = attack_area.get_overlapping_bodies()
	for body in bodies:
		if body.name == "Player":
			apply_hit_to_player(body, is_smash)

# --- FIX 3: Signal Backup (In case frame logic misses) ---
func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		# If signal fires, we assume standard hit unless smash frame is active
		var is_smash = (anim.frame == smash_frame)
		apply_hit_to_player(body, is_smash)

# --- Helper to unify logic ---
func apply_hit_to_player(body, is_smash):
	if body.has_method("take_damage"):
		var launch_vector = Vector2.ZERO
		
		# If it's a smash, calculate the launch!
		if is_smash:
			var knock_dir = direction_sign() # 1 or -1
			launch_vector = Vector2(smash_knockback.x * knock_dir, smash_knockback.y)
			
		# Call Player's function. 
		# If launch_vector is ZERO, player uses default knockback.
		# If launch_vector has values, player flies!
		body.take_damage(damage_amount, global_position, launch_vector)
