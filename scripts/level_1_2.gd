extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(1002)

func _on_bb_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://Scenes/level_1_1.tscn", Vector2(3360, -18))


func _on_df_body_entered(body: CharacterBody2D) -> void:
		GameEvents.load_scene_with_position("res://Scenes/level_1_1.tscn", Vector2(3337, -175))


func _on_area_2d_2_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://Scenes/level_1_3.tscn", Vector2(-1740, 297))
