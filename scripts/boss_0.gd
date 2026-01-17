extends CharacterBody2D

# --- CONFIGURATION ---
@export var max_health: int = 1500
@export var sprite_default_faces_left: bool = false 
var current_health: int = 1500
var player = null

# AI Settings
var gravity = 980.0
var chase_speed = 100.0
var attack_range = 80.0 

# --- STATE MACHINE ---
enum STATE { IDLE, CHASE, ATTACK, SWITCHING, HURT, DIE }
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

# --- DAMAGE DATA ---
var attack_data = {
	"F1_A1": { "dmg": 30, "kb": 400.0 },
	"F1_A2": { "dmg": 35, "kb": 400.0 },
	"F2_A1": { "dmg": 80, "kb": 100.0 },
	"F3_A1": { "dmg": 45, "kb": 600.0 },
	"F3_A2": { "dmg": 60, "kb": 600.0 },
	"F4_A1": { "dmg": 20, "kb": 200.0 },
	"F4_A2": { "dmg": 25, "kb": 200.0 }
}

func _ready():
	current_health = max_health
	player = get_tree().get_first_node_in_group("Player")
	if not player: player = get_parent().find_child("Player")

	# 1. CRITICAL FIX: FORCE TIMER TO BE ONE SHOT
	# If this is false, the timer loops forever and the boss never attacks again.
	atk_cooldown.one_shot = true 
	
	floor_checker.enabled = true
	wall_checker.enabled = true
	
	for key in body_colliders:
		body_colliders[key].disabled = true

	for key in attack_hitboxes:
		var hb = attack_hitboxes[key]
		hb.monitoring = false 
		hb.monitorable = false 
		if not hb.body_entered.is_connected(_on_attack_hit_player):
			hb.body_entered.connect(_on_attack_hit_player.bind(key))

	form_timer.timeout.connect(_on_form_timer_timeout)
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	
	await get_tree().create_timer(0.1).timeout
	switch_to_form(1)

func _physics_process(delta):
	if not is_on_floor():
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
				
				if dist <= attack_range:
					if atk_cooldown.is_stopped():
						velocity.x = 0 
						decide_attack()
				else:
					if is_safe_to_walk():
						velocity.x = facing_dir * chase_speed
						anim.play("Form%d_Walk" % current_form)
					else:
						velocity.x = 0
						anim.play("Form%d_Idle" % current_form)

		STATE.ATTACK:
			velocity.x = 0 
			
		STATE.SWITCHING:
			velocity.x = 0 

	move_and_slide()

# --- TRACKING ---

func face_player():
	if current_state == STATE.ATTACK or current_state == STATE.SWITCHING: return
	if not player: return
	var dir_x = (player.global_position.x - global_position.x)
	if dir_x > 0: facing_dir = 1
	else: facing_dir = -1
	
	if sprite_default_faces_left: anim.flip_h = (facing_dir == 1) 
	else: anim.flip_h = (facing_dir == -1) 
		
	wall_checker.target_position.x = abs(wall_checker.target_position.x) * facing_dir
	floor_checker.position.x = abs(floor_checker.position.x) * facing_dir
	
	for key in attack_hitboxes:
		var hb = attack_hitboxes[key]
		hb.position.x = abs(hb.position.x) * facing_dir
		
	var active_collider = body_colliders[current_form]
	active_collider.position.x = abs(active_collider.position.x) * facing_dir

func is_safe_to_walk() -> bool:
	return not wall_checker.is_colliding() and floor_checker.is_colliding()

# --- ATTACK LOGIC ---

func decide_attack():
	# Stop previous animation to ensure the new one triggers "Changed" signals
	anim.stop() 
	set_state(STATE.ATTACK)
	
	if current_form == 1:
		if randi() % 2 == 0: anim.play("Form1_Atk1")
		else: anim.play("Form1_Atk2")
	elif current_form == 2:
		anim.play("Form2_Atk1")
	elif current_form == 3:
		if randi() % 2 == 0: anim.play("Form3_Atk1")
		else: anim.play("Form3_Atk2")
	elif current_form == 4:
		if randi() % 2 == 0: anim.play("Form4_Atk1")
		else: anim.play("Form4_Atk2")

# --- HITBOX LOGIC ---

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
		if frame >= 2 and frame <= 5: 
			attack_hitboxes[current_key].monitoring = true
		else:
			attack_hitboxes[current_key].monitoring = false

func _on_attack_hit_player(body, hitbox_key):
	if body.name == "Player" or body.is_in_group("Player"):
		var stats = attack_data[hitbox_key]
		var dir = (body.global_position - global_position).normalized()
		var impulse = Vector2(dir.x * stats["kb"], -200) 
		if body.has_method("take_damage"):
			body.take_damage(stats["dmg"], global_position, impulse)

# --- DAMAGE RECEIVING ---

func take_damage(amount: int, _source_pos: Vector2 = Vector2.ZERO, _impulse: Vector2 = Vector2.ZERO):
	if is_invincible or current_state == STATE.DIE: return
	current_health -= amount
	if current_health <= 0:
		set_state(STATE.DIE)
		anim.play("Form%d_Die" % current_form)
	else:
		modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		modulate = Color.WHITE
		if current_state != STATE.ATTACK:
			set_state(STATE.HURT)
			await get_tree().create_timer(0.3).timeout
			set_state(STATE.CHASE)

# --- FORM SWITCHING (RESET LOGIC) ---

func _on_form_timer_timeout():
	var next_form = current_form + 1
	if next_form > 4: next_form = 1
	switch_to_form(next_form)

func switch_to_form(new_form_id):
	# 1. HARD RESET: FORCE COOLDOWN TO STOP
	# This ensures that even if he was stuck waiting for a timer, he is free now.
	atk_cooldown.stop() 
	
	# 2. Disable all hitboxes (Prevent "Lawnmower" bug)
	for key in attack_hitboxes:
		attack_hitboxes[key].monitoring = false
	
	set_state(STATE.SWITCHING)
	is_invincible = true
	anim.play("Transform_To_%d" % new_form_id)
	
	body_colliders[current_form].set_deferred("disabled", true)
	current_form = new_form_id
	update_stats(new_form_id) 
	body_colliders[current_form].set_deferred("disabled", false)
	
	form_timer.start(randf_range(10.0, 20.0))
	is_invincible = false

func update_stats(id):
	match id:
		1: 
			chase_speed = 100.0
			attack_range = 100.0
		2: 
			chase_speed = 120.0
			attack_range = 90.0
		3: 
			chase_speed = 50.0  
			attack_range = 160.0 # Wide range for big body
		4: 
			chase_speed = 180.0 
			attack_range = 90.0  

# --- UTILS ---

func set_state(new_state):
	current_state = new_state

func _on_animation_finished():
	if current_state == STATE.ATTACK:
		atk_cooldown.start(1.5) 
		for key in attack_hitboxes:
			attack_hitboxes[key].monitoring = false
		set_state(STATE.CHASE)
		
	if "Transform" in anim.animation:
		set_state(STATE.CHASE)
