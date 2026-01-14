extends Node2D

@onready var player: CharacterBody2D = $Player

@onready var hud = $HUD

func _ready():
	# 1. connect the signals
	player.health_changed.connect(hud.update_health)
	player.stamina_changed.connect(hud.update_stamina)
	
	# 2. Force an update right now so bars start full
	hud.update_health(player.current_health)
	hud.update_stamina(player.current_stamina)
