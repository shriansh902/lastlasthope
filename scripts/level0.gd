extends Node2D

@onready var player: CharacterBody2D = $Player

@onready var hud = $HUD

func _ready():
	# 1. connect the signals
	player.health_changed.connect(hud.update_health_ui)
	# 2. Force an update right now so bars start full
