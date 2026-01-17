extends Node2D
@onready var timer: Timer = $Timer
@onready var animation_player: AnimationPlayer = $char_sample/ColorRect2/AnimationPlayer
@onready var men: Sprite2D = $char_sample/Men
@onready var near: Sprite2D = $ParallaxBackground/ParallaxLayer9/Near
@onready var hud_control = $HUD/Control
@onready var player = $Player

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameEvents.CharLevel.emit(2002)
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)
