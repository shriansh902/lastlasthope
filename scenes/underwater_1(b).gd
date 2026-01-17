extends Node2D
@onready var timer: Timer = $Timer
@onready var animation_player: AnimationPlayer = $char_sample/ColorRect2/AnimationPlayer
@onready var men: Sprite2D = $char_sample/Men
@onready var near: Sprite2D = $ParallaxBackground/ParallaxLayer9/Near


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2002)


func _on_basement_entry_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/under_water_1(c).tscn", Vector2(-2,272))
