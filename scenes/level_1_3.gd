extends Node2D
var dead
@onready var splash_particles = $SplashParticles
@onready var player = $Player
@onready var hud_control = $HUD/Control
func _ready() -> void:
	GameEvents.CharLevel.emit(1003)
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)
func _on_area_2d_body_entered(body: Node2D) -> void:
	# Check if the object entering is the player (adjust name as needed)
	if body.name == "Player" or body is CharacterBody2D:
		trigger_splash(body.global_position.x)
	
func trigger_splash(x_pos: float) -> void:
	# 1. Move the particles to where the player hit the water
	# We keep the Y position at the water surface level
	$Splashing/SplashParticles.global_position.x = x_pos
	
	# 2. Start the animation
	$Splashing/SplashParticles.restart() 
	$Splashing/SplashParticles.emitting = true


func _on_metal_body_entered(body: CharacterBody2D) -> void:
	$AudioStreamPlayer2D.play()


func _on_dh_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/level_1_2.tscn", Vector2(5204, 132))


func _on_character_body_2d_2_dead() -> void:
	dead = true


func _on_hffff_body_entered(body: Node2D) -> void:
	if dead == true:
		GameEvents.load_scene_with_position("res://scenes/under_water_1(a).tscn", Vector2(-405,-84))
