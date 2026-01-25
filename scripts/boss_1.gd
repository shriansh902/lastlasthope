extends CharacterBody2D
# --- CONFIGURATION ---
@export var projectile_scene: PackedScene
@export var max_health: int = 200
@export var speed: float = 60.0
@export var jump_slam_force: float = -400.0
@export var slam_forward_speed: float = 150.0
@export var gravity: float = 980.0
# Toggle this if your sprite faces LEFT in the png
@export var sprite_default_faces_left: bool = false 
@export var smash_frame : int = 30
signal dead
# --- NODES ---
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var wall_checker: RayCast2D = $WallChecker
@onready var floor_checker: RayCast2D = $FloorChecker
@onready var attack_hitbox_1: Area2D = $AttackHitbox
@onready var attack_hitbox_2: Area2D = $AttackHitbox2
@onready var mouth_pos1: Marker2D = $MouthPosition
@onready var mouth_pos2: Marker2D = $MouthPosition2
@onready var mouth_pos3: Marker2D = $MouthPosition3
@export var damage_amount : int = 20
enum STATE { IDLE, CHASE, ATTACK1, ATTACK2, ATTACK3, HURT, DIE }
var current_state = STATE.IDLE
var player = null
var current_health: int
var facing_dir = 1
var attack_cooldown = false
var smash_knockback = Vector2(500, -400) 
func _ready():
	current_health = max_health
	player = get_tree().get_first_node_in_group("Player")
	if not player: player = get_parent().find_child("Player")
	
	# Connect Animation Signals
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	
	# Connect Hitbox Signals (THE FIX FOR NO DAMAGE)
	attack_hitbox_1.body_entered.connect(_on_hitbox_body_entered.bind(20)) # 20 Damage
	attack_hitbox_2.body_entered.connect(_on_hitbox_body_entered.bind(35)) # 35 Damage
	
	# Turn off hitboxes initially
	attack_hitbox_1.monitoring = false
	attack_hitbox_2.monitoring = false
func direction_sign():
	return -1 if anim.flip_h else 1
func _physics_process(delta):
	if not is_on_floor(): velocity.y += gravity * delta

	match current_state:
		STATE.IDLE:
			velocity.x = move_toward(velocity.x, 0, 10)
			anim.play("Idle")
			if player_in_range(): set_state(STATE.CHASE)

		STATE.CHASE:
			if player:
				face_player()
				if is_safe_to_walk():
					velocity.x = facing_dir * speed
					anim.play("Walk")
				else:
					velocity.x = 0
					anim.play("Idle")
				decide_attack()

		STATE.ATTACK1: # Punch
			velocity.x = 0
			anim.play("Attack1")

		STATE.ATTACK2: # Jump Slam
			# Stop moving horizontally if we hit the player or land
			if is_on_floor() and velocity.y >= 0 and anim.frame > 1:
				velocity.x = 0
			# Stop overlapping the player (Landing Fix Part 1)
			elif player and abs(global_position.x - player.global_position.x) < 20:
				velocity.x = 0

		STATE.ATTACK3: # Projectile
			velocity.x = 0
			anim.play("Attack3")

		STATE.HURT:
			velocity.x = 0
			anim.play("Hurt")

		STATE.DIE:
			velocity.x = 0
			anim.play("Die")
			emit_signal("dead")
			

	move_and_slide()

# --- LOGIC ---

func set_state(new_state):
	if current_state == STATE.DIE: return
	current_state = new_state

func face_player():
	if not player: return
	var dir_x = (player.global_position.x - global_position.x)
	
	if dir_x > 0: facing_dir = 1
	else: facing_dir = -1
	
	# THE FIX FOR SPRITE DIRECTION
	if sprite_default_faces_left:
		anim.flip_h = (facing_dir == 1) # Flip if looking right
	else:
		anim.flip_h = (facing_dir == -1) # Flip if looking left
		
	# Manual Node Flipping (Keeps hitboxes aligned)
	wall_checker.target_position.x = abs(wall_checker.target_position.x) * facing_dir
	floor_checker.position.x = abs(floor_checker.position.x) * facing_dir
	mouth_pos1.position.x = abs(mouth_pos1.position.x) * facing_dir
	mouth_pos2.position.x = abs(mouth_pos2.position.x) * facing_dir
	mouth_pos3.position.x = abs(mouth_pos3.position.x) * facing_dir
	# Only flip X position if the hitbox is OFFSET from the center
	attack_hitbox_1.position.x = abs(attack_hitbox_1.position.x) * facing_dir
	attack_hitbox_2.position.x = abs(attack_hitbox_2.position.x) * facing_dir

func is_safe_to_walk() -> bool:
	return not wall_checker.is_colliding() and floor_checker.is_colliding()

func player_in_range() -> bool:
	if not player: return false
	return global_position.distance_to(player.global_position) < 400

func decide_attack():
	if attack_cooldown or not player: return
	var dist = global_position.distance_to(player.global_position)
	
	if dist < 60: set_state(STATE.ATTACK1)
	elif dist >= 60 and dist < 180: start_jump_slam()
	elif dist >= 180: set_state(STATE.ATTACK3)

func start_jump_slam():
	set_state(STATE.ATTACK2)
	anim.play("Attack2")
	velocity.y = jump_slam_force
	velocity.x = facing_dir * slam_forward_speed

# --- ANIMATION EVENTS ---

# --- ANIMATION EVENTS ---

func _on_frame_changed():
	var frame = anim.frame
	var anim_name = anim.animation
	
	# ATTACK 1 (Punch)
	if anim_name == "Attack1":
		if frame == 8: # Adjust this frame number to match your punch impact!
			attack_hitbox_1.monitoring = true
		else:
			attack_hitbox_1.monitoring = false
			
	# ATTACK 2 (Jump Slam)
	elif anim_name == "Attack2":
		if frame == 8: # Adjust this frame number to match the slam landing!
			attack_hitbox_2.monitoring = true
		else:
			attack_hitbox_2.monitoring = false
			
	# ATTACK 3 (Projectile)
	elif anim_name == "Attack3" and frame == 8:
		spawn_projectile()

# THIS IS THE ONLY PLACE DAMAGE SHOULD HAPPEN
func _on_hitbox_body_entered(body: Node2D) -> void:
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
func spawn_projectile():
	if projectile_scene:
		var proj = projectile_scene.instantiate()
		var proj2 = projectile_scene.instantiate()
		var proj3 = projectile_scene.instantiate()
		get_parent().add_child(proj)
		get_parent().add_child(proj2)
		get_parent().add_child(proj3)
		proj.global_position = mouth_pos1.global_position
		proj2.global_position = mouth_pos2.global_position
		proj3.global_position = mouth_pos3.global_position
		
		var direction = (player.global_position - mouth_pos1.global_position).normalized()
		var direction2 = (player.global_position - mouth_pos2.global_position).normalized()
		var direction3 = (player.global_position - mouth_pos3.global_position).normalized()
		proj.rotation = direction.angle()
		proj2.rotation = direction2.angle()
		proj3.rotation = direction3.angle()
		# SPRITE FIX FOR PROJECTILE
		# If the projectile moves left, we might need to flip it upside down 
		# so it doesn't look like it's flying on its back
		if direction.x < 0:
			proj.scale.y = -1
		else:
			proj.scale.y = 1
			
		proj.velocity = direction * 300
		if direction2.x < 0:
			proj2.scale.y = -1
		else:
			proj2.scale.y = 1
			
		proj2.velocity = direction2 * 300
		if direction3.x < 0:
			proj3.scale.y = -1
		else:
			proj3.scale.y = 1
			
		proj3.velocity = direction3 * 300

func _on_animation_finished():
	if current_state in [STATE.ATTACK1, STATE.ATTACK2, STATE.ATTACK3, STATE.HURT]:
		attack_cooldown = true
		attack_hitbox_1.monitoring = false
		attack_hitbox_2.monitoring = false
		set_state(STATE.CHASE)
		await get_tree().create_timer(1.5).timeout
		attack_cooldown = false
	if current_state == STATE.DIE: queue_free()
# --- ADD THIS TO THE BOTTOM OF YOUR ENEMY SCRIPT ---

func take_damage(amount: int, source_pos: Vector2 = Vector2.ZERO, impulse: Vector2 = Vector2.ZERO) -> void:
	if current_state == STATE.DIE:
		return
		
	current_health -= amount
	print("Enemy Took Damage! Health: ", current_health) # Debug print
	
	if current_health <= 0:
		set_state(STATE.DIE)
	else:
		set_state(STATE.HURT)
