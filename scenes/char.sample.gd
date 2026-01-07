extends Node2D

var speed_x = 600
var jump_speed = -400
var gravity = 2000
var jump = false
var right = false
var left = false
@onready var animation = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y+=gravity*delta
	if Input.is_action_pressed("walk_right"):
		position.x+= speed_x*delta
		right = true
		
	elif Input.is_action_pressed("walk_left"):
		position.x-= speed_x*delta
		left = true
		
	elif Input.is_action_pressed("jump"):
		velocity.y = jump_speed
		animation.play("Jump Right")
		jump = true
	elif not jump:
		animation.play("Idle")
		right = false
		left = false
	if is_on_floor():
		jump = false
		
	#Playing animations
	if right and not jump:
		animation.flip_h = false
		animation.play("Run Right")
	if left and not jump:
		animation.flip_h = true
		animation.play("Run Right")
	move_and_slide()
