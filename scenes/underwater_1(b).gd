extends Node2D
@onready var timer: Timer = $Timer
@onready var animation_player: AnimationPlayer = $char_sample/ColorRect2/AnimationPlayer
@onready var men: Sprite2D = $char_sample/Men
@onready var near: Sprite2D = $ParallaxBackground/ParallaxLayer9/Near


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$char_sample/Men.visible = false

func _physics_process(delta: float) -> void:
	pass
