extends Node2D

# Path to the HUD script we just wrote
@onready var hud_control = $HUD/Control

# Path to the Player (DRAG AND DROP YOUR PLAYER NODE HERE TO BE SAFE)
@onready var player = $Player 

func _ready():
	# 1. Connect the Player's shout to the HUD's ears
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)
