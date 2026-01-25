extends Node2D
@onready var timer: Timer = $Timer
@onready var animation_player: AnimationPlayer = $char_sample/ColorRect2/AnimationPlayer
@onready var men: Sprite2D = $char_sample/Men
@onready var near: Sprite2D = $ParallaxBackground/ParallaxLayer9/Near
@onready var player = $Player
@onready var hud_control = $HUD/Control

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2002)
	player.health_changed.connect(hud_control.update_health_ui)
	hud_control.update_health_ui(player.current_health, player.max_health)

func _on_basement_entry_body_entered(body: CharacterBody2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/under_water_1(c).tscn", Vector2(-2,272))
func _on_area_2d_3_body_entered(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = false
	$tiles/TileMap4.visible = true
	$lights.visible = false
func _on_area_2d_3_body_exited(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = true
	$lights.visible = true
	$tiles/TileMap4.visible = false
func _on_area_2d_2_body_entered(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = false
	$tiles/TileMap4.visible = true
	$lights.visible = false
func _on_area_2d_2_body_exited(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = true
	$lights.visible = true
	$tiles/TileMap4.visible = false
func _on_area_2d_4_body_entered(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = false
	$tiles/TileMap4.visible = true
	$lights.visible = false

func _on_area_2d_4_body_exited(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = true
	$lights.visible = true
	$tiles/TileMap4.visible = false
func _on_area_2d_5_body_entered(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = false
	$tiles/TileMap4.visible = true
	$lights.visible = false

func _on_area_2d_5_body_exited(body: CharacterBody2D) -> void:
	$tiles/TileMap.visible = true
	$tiles/TileMap4.visible = false
	$lights.visible = true


func _physics_process(delta: float) -> void:
	$lights/crystals.energy = 18 + 6*sin(delta)
