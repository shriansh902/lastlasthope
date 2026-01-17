extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2005)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_area_2d_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/underwater_2(a).tscn", Vector2(4460,-580))


func _on_area_2d_2_body_entered(body:CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/under_water_1(c).tscn", Vector2(1520,443))
