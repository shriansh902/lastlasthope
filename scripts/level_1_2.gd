extends Node2D

@onready var hud_control = $HUD/Control

# Path to the Player (DRAG AND DROP YOUR PLAYER NODE HERE TO BE SAFE)
@onready var player = $Player 
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(1002)
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)
func _on_bb_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://Scenes/level_1_1.tscn", Vector2(3360, -18))


func _on_df_body_entered(body: CharacterBody2D) -> void:
		GameEvents.load_scene_with_position("res://Scenes/level_1_1.tscn", Vector2(3337, -175))


func _on_area_2d_2_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://Scenes/level_1_3.tscn", Vector2(-1740, 297))
