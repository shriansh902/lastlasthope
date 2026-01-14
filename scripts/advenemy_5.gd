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
@export var knockback_force : Vector2 = Vector2(300, -200)

# HIT FRAMES (Check your SpriteFrames!)
@export var hit_frame_1 : int = 6
@export var hit_frame_2 : int = 18
@export var smash_frame : int = 30

# ==============================================================================
# 2. NODES
# ==============================================================================
enum State { ROAM, CHASE, ATTACK, DIE }
var current_state = State.ROAM
var can_attack = true
var attack_timer = 0.0

@onready var anim = $AnimatedSprite2D
@onready var wall_checker = $WallChecker
@onready var floor_checker = $FloorChecker
# We need the parent Area2D to flip it, and the Shape to disable it
@onready var attack_area = $AttackHitbox 
@onready var attack_shape = $AttackHitbox/CollisionShape2D1
var player = null

func _ready():
	player = get_parent().get_node_or_null("Player")
	
	# Connect Signals
	anim.frame_changed.connect(_on_frame_changed)
	anim.animation_finished.connect(_on_animation_finished) # VITAL FIX
	
	attack_shape.disabled = true

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	
	if not can_attack:
		attack_timer -= delta
		if attack_timer <= 0:
			can_attack = true

	if current_state == State.DIE: 
		move_and_slide()
		return

	if not player: 
		current_state = State.ROAM

	match current_state:
		State.ROAM:
			process_roam_state()
		State.CHASE:
			process_chase_state()
		State.ATTACK:
			process_attack_state()
			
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
	# We wait for the signal _on_animation_finished to exit this state

# ==============================================================================
# 4. FIXING THE ROTATION (Scale vs Position)
# ==============================================================================

func face_direction(dir):
	if dir > 0 and anim.flip_h: 
		flip_direction()
	elif dir < 0 and not anim.flip_h:
		flip_direction()

func flip_direction():
	anim.flip_h = !anim.flip_h
	
	# FIX 1: Use SCALE to flip the Hitbox to the other side
	if anim.flip_h:
		# Facing Left
		attack_area.scale.x = -1 
		wall_checker.target_position.x = -abs(wall_checker.target_position.x)
		floor_checker.position.x = -abs(floor_checker.position.x)
	else:
		# Facing Right
		attack_area.scale.x = 1
		wall_checker.target_position.x = abs(wall_checker.target_position.x)
		floor_checker.position.x = abs(floor_checker.position.x)

func direction_sign():
	return -1 if anim.flip_h else 1

# ==============================================================================
# 5. FIXING THE LOOP (Animation Signals)
# ==============================================================================

func _on_animation_finished():
	# FIX 2: This forces the enemy out of the loop when the animation ends
	if anim.animation == "Attack":
		attack_shape.disabled = true
		current_state = State.CHASE
	elif anim.animation == "Die":
		queue_free()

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

func check_hit(is_smash : bool):
	var bodies = attack_area.get_overlapping_bodies()
	for body in bodies:
		if body.name == "Player":
			if body.has_method("take_damage"):
				body.take_damage(damage_amount)
			if is_smash and body.has_method("apply_knockback"):
				var knock_dir = 1 if body.global_position.x > global_position.x else -1
				body.apply_knockback(Vector2(knockback_force.x * knock_dir, knockback_force.y))

# ==============================================================================
# 6. HELPERS
# ==============================================================================

func play_anim(anim_name):
	if anim.animation != anim_name:
		anim.play(anim_name)

func can_see_player():
	if not player: return false
	return global_position.distance_to(player.global_position) <= SIGHT_RANGE

func die():
	current_state = State.DIE
	velocity.x = 0
	anim.play("Die")




func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "Player": # Or body.is_in_group("Player")
		if body.has_method("take_damage"):
		   # Deal 10 damage, pass enemy position for knockback calculation
			body.take_damage(10, global_position) 
