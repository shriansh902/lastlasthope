extends Node2D

@onready var player = $Player
@onready var hud_control = $HUD/Control
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2003)
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_area_2d_body_entered(body: CharacterBody2D) -> void:
		GameEvents.load_scene_with_position("res://scenes/underwater_2(a).tscn", Vector2(113,206))


func _on_area_2d_2_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/underwater_1(b).tscn", Vector2(6737,720))


func _on_area_2d_3_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/underwater_2(b).tscn", Vector2(-2531,15))


func _on_area_2d_4_body_entered(body: Node2D) -> void:
	$AudioStreamPlayer2D.play()
