extends CharacterBody2D

# --- CONFIGURATION ---
@export var max_health: int = 1500
@export var sprite_default_faces_left: bool = false # Toggle if art is reversed
var current_health: int = 1500
var player = null

# AI Variables (AGGRESSIVE TUNING)
var gravity = 980.0
var chase_speed = 150.0 # Base speed increased
var attack_range = 70.0 # Range to trigger attacks

# --- STATE MACHINE ---
# REMOVED: CAUTIOUS_RETREAT (He never retreats now)
enum STATE { IDLE, CHASE, ATTACK, SPECIAL_MOVE, SWITCHING, HURT, DIE }
var current_state = STATE.IDLE
var current_form = 1
var is_invincible = false
var facing_dir = 1

# --- NODES ---
@onready var anim = $AnimatedSprite2D
@onready var wall_checker = $WallChecker
@onready var floor_checker = $FloorChecker
@onready var form_timer = $FormTimer
@onready var atk_cooldown = $AttackCooldown

# --- COLLIDERS ---
@onready var body_colliders = {
	1: $BodyColl_Form1,
	2: $BodyColl_Form2,
	3: $BodyColl_Form3,
	4: $BodyColl_Form4
}

# --- HITBOXES ---
@onready var attack_hitboxes = {
	"F1_A1": $Hitbox_F1_A1, "F1_A2": $Hitbox_F1_A2,
	"F2_A1": $Hitbox_F2_A1,
	"F3_A1": $Hitbox_F3_A1, "F3_A2": $Hitbox_F3_A2,
	"F4_A1": $Hitbox_F4_A1, "F4_A2": $Hitbox_F4_A2
}

# --- ATTACK DATA ---
var attack_data = {
	"F1_A1": { "dmg": 30, "kb": 800.0, "y_kick": -300.0, "type": "normal" },
	"F1_A2": { "dmg": 35, "kb": 900.0, "y_kick": -400.0, "type": "normal" },
	"F2_A1": { "dmg": 80, "kb": 0.0, "y_kick": 0.0, "type": "pierce" },
	"F3_A1": { "dmg": 45, "kb": 1000.0, "y_kick": -200.0, "type": "normal" },
	"F3_A2": { "dmg": 60, "kb": 700.0, "y_kick": -300.0, "type": "normal" },
	"F4_A1": { "dmg": 20, "kb": 200.0, "y_kick": -100.0, "type": "normal" },
	"F4_A2": { "dmg": 25, "kb": 50.0, "y_kick": -1300.0, "type": "uppercut" }
}

func _ready():
	current_health = max_health
	player = get_tree().get_first_node_in_group("Player")
	if not player: player = get_parent().find_child("Player")

	# FORCE ENABLE RAYCASTS
	floor_checker.enabled = true
	wall_checker.enabled = true

	form_timer.timeout.connect(_on_form_timer_timeout)
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	
	for key in attack_hitboxes:
		var hb = attack_hitboxes[key]
		hb.monitoring = false 
		if not hb.body_entered.is_connected(_on_attack_hit_player):
			hb.body_entered.connect(_on_attack_hit_player.bind(key))

	await get_tree().create_timer(0.1).timeout
	switch_to_form(1)

func _physics_process(delta):
	# Gravity
	if not is_on_floor() and current_state != STATE.SPECIAL_MOVE:
		velocity.y += gravity * delta

	if current_state == STATE.DIE:
		move_and_slide()
		return

	match current_state:
		STATE.IDLE:
			velocity.x = move_toward(velocity.x, 0, 20)
			if player: set_state(STATE.CHASE)

		STATE.CHASE:
			if player:
				face_player()
				var dist = global_position.distance_to(player.global_position)
				
				# 1. ATTACK IF CLOSE
				if dist <= attack_range and atk_cooldown.is_stopped():
					velocity.x = 0 # Stop to hit
					decide_attack()
				
				# 2. RUN IF FAR (AGGRESSIVE)
				else:
					if is_safe_to_walk():
						velocity.x = facing_dir * chase_speed
						anim.play("Form%d_Walk" % current_form)
					else:
						# If blocked by wall/pit, stop momentarily (don't retreat)
						velocity.x = 0
						anim.play("Form%d_Idle" % current_form)

		STATE.ATTACK:
			velocity.x = 0 # Stand ground while punching
			
		STATE.SPECIAL_MOVE:
			if current_form == 3: # Goliath Vortex
				if is_on_floor() and velocity.y > 0:
					velocity.x = 0
					set_state(STATE.ATTACK)
			elif current_form == 4: # Valkyrie Dash
				pass 

		STATE.SWITCHING:
			velocity.x = 0

	move_and_slide()

# --- TRACKING LOGIC (From Boss 1) ---

func face_player():
	if not player: return
	var dir_x = (player.global_position.x - global_position.x)
	
	if dir_x > 0: facing_dir = 1
	else: facing_dir = -1
	
	# SPRITE DIRECTION LOGIC
	if sprite_default_faces_left:
		anim.flip_h = (facing_dir == 1) 
	else:
		anim.flip_h = (facing_dir == -1) 
		
	# Flip Raycasts
	wall_checker.target_position.x = abs(wall_checker.target_position.x) * facing_dir
	floor_checker.position.x = abs(floor_checker.position.x) * facing_dir
	
	# Flip Hitboxes
	for key in attack_hitboxes:
		var hb = attack_hitboxes[key]
		hb.position.x = abs(hb.position.x) * facing_dir

func is_safe_to_walk() -> bool:
	return not wall_checker.is_colliding() and floor_checker.is_colliding()

# --- ATTACK LOGIC ---

func decide_attack():
	if current_form == 1:
		set_state(STATE.ATTACK)
		if randi() % 2 == 0: anim.play("Form1_Atk1")
		else: anim.play("Form1_Atk2")

	elif current_form == 2:
		set_state(STATE.ATTACK)
		anim.play("Form2_Atk1")

	elif current_form == 3:
		var dist = global_position.distance_to(player.global_position)
		if dist > 150: perform_vortex_jump()
		else:
			set_state(STATE.ATTACK)
			anim.play("Form3_Atk1")

	elif current_form == 4:
		var dist = global_position.distance_to(player.global_position)
		if dist > 100: perform_valkyrie_dash()
		else:
			set_state(STATE.ATTACK)
			anim.play("Form4_Atk2")

func perform_vortex_jump():
	set_state(STATE.SPECIAL_MOVE)
	anim.play("Form3_Atk2") 
	var target_x = player.global_position.x - (facing_dir * 80)
	var distance_x = target_x - global_position.x
	velocity.y = -600 
	velocity.x = distance_x * 1.5 

func perform_valkyrie_dash():
	set_state(STATE.SPECIAL_MOVE)
	anim.play("Form4_Atk1") 
	velocity.y = -100 
	velocity.x = facing_dir * 600 

# --- HITBOX EVENTS ---

func _on_frame_changed():
	var frame = anim.frame
	var ani = anim.animation
	
	var current_key = ""
	if "Form1_Atk1" in ani: current_key = "F1_A1"
	elif "Form1_Atk2" in ani: current_key = "F1_A2"
	elif "Form2_Atk1" in ani: current_key = "F2_A1"
	elif "Form3_Atk1" in ani: current_key = "F3_A1"
	elif "Form3_Atk2" in ani: current_key = "F3_A2"
	elif "Form4_Atk1" in ani: current_key = "F4_A1"
	elif "Form4_Atk2" in ani: current_key = "F4_A2"
	
	if current_key != "":
		# NOTE: Verify these frames in editor!
		if frame >= 2 and frame <= 5: 
			attack_hitboxes[current_key].monitoring = true
		else:
			attack_hitboxes[current_key].monitoring = false

func _on_attack_hit_player(body, hitbox_key):
	if body.name == "Player" or body.is_in_group("Player"):
		var stats = attack_data[hitbox_key]
		var impulse = Vector2.ZERO
		
		if stats["type"] == "uppercut":
			impulse = Vector2(0, stats["y_kick"]) 
		elif stats["type"] == "pierce":
			impulse = Vector2.ZERO
		else:
			var dir = (body.global_position - global_position).normalized()
			if dir.x > 0: dir.x = 1
			else: dir.x = -1
			impulse = Vector2(dir.x * stats["kb"], stats["y_kick"])

		if body.has_method("take_damage"):
			body.take_damage(stats["dmg"], global_position, impulse)

# --- FORM SWITCHING ---

func _on_form_timer_timeout():
	var next_form = current_form + 1
	if next_form > 4: next_form = 1
	switch_to_form(next_form)

func switch_to_form(new_form_id):
	set_state(STATE.SWITCHING)
	is_invincible = true
	anim.play("Transform_To_%d" % new_form_id)
	perform_form_swap(new_form_id)

func perform_form_swap(new_id):
	body_colliders[current_form].set_deferred("disabled", true)
	current_form = new_id
	update_form_characterstics(new_id)
	body_colliders[current_form].set_deferred("disabled", false)
	form_timer.start(randf_range(10.0, 20.0))
	is_invincible = false
	# WAIT FOR ANIMATION TO FINISH

func update_form_characterstics(id):
	# AGGRESSIVE STATS
	match id:
		1: 
			chase_speed = 160.0
			attack_range = 80.0
		2: 
			chase_speed = 220.0 # Fast!
			attack_range = 50.0
		3: 
			chase_speed = 90.0 # Slower but unstoppable
			attack_range = 100.0
		4: 
			chase_speed = 280.0 # Very Fast!
			attack_range = 60.0

# --- UTILS ---

func set_state(new_state):
	current_state = new_state

func _on_animation_finished():
	if current_state == STATE.ATTACK or current_state == STATE.SPECIAL_MOVE:
		atk_cooldown.start(0.2) # Almost instant recovery
		for key in attack_hitboxes:
			attack_hitboxes[key].monitoring = false
		set_state(STATE.CHASE)
		
	if "Transform" in anim.animation:
		set_state(STATE.CHASE)

func take_damage(amount: int, _source_pos: Vector2 = Vector2.ZERO, _impulse: Vector2 = Vector2.ZERO):
	if is_invincible or current_state == STATE.DIE: return
	
	current_health -= amount
	if current_health <= 0:
		set_state(STATE.DIE)
		anim.play("Die")
		for key in body_colliders: body_colliders[key].set_deferred("disabled", true)
	else:
		# Form 3 (Goliath) ignores pain (No Hurt state)
		if current_form != 3:
			anim.play("Form%d_Hurt" % current_form)
			set_state(STATE.HURT)
			await get_tree().create_timer(0.2).timeout # Fast recovery
			set_state(STATE.CHASE)
