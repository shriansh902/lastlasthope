extends Node2D

@onready var player = $Player
@onready var hud = $HUD

func _ready():
	# 1. connect the signals
	player.health_changed.connect(hud.update_health_ui)
	# 2. Force an update right now so bars start full
# Called when the node enters the scene tree for the first time.



# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_area_2d_body_entered(body: Node2D) -> void:
	get_tree().change_scene_to_file("res://scenes/level_1_2.tscn")
