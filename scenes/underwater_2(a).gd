extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2004)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


#func _on_area_2d_body_entered(body: Node2D) -> void:
	#get_tree().change_scene_to_file("res://scenes/underwater_2(b).tscn")


func _on_area_2d_2_body_entered(body: CharacterBody2D) -> void:
		GameEvents.load_scene_with_position("res://scenes/under_water_1(c).tscn", Vector2(1517,60))


func _on_area_2d_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/underwater_2(b).tscn", Vector2(378,-169))
