extends Node2D

@onready var player = $Player
@onready var hud_control = $HUD/Control
var num = 1

func _ready():
	GameEvents.CharLevel.emit(1001)
	player.health_changed.connect(hud_control.update_health_ui)
	
	# 2. Force the bar to be full at the start
	hud_control.update_health_ui(player.current_health, player.max_health)

# --- 1. THE REFRESH LOGIC ---
func update_tablet_ui():
	print("Updating UI to page: ", num) # Look at the Output console!
	
	# Reset all pages to hidden
	$"Control/1".visible = false
	$"Control/2".visible = false
	$"Control/3".visible = false
	$"Control/4".visible = false
	
	# Show the page based on the number
	if num == 1: $"Control/1".visible = true
	elif num == 2: $"Control/2".visible = true
	elif num == 3: $"Control/3".visible = true
	elif num == 4: $"Control/4".visible = true
	
	# Hide arrows if at limits
	$l.visible = (num > 1)
	$r.visible = (num < 4)

# --- 2. TRIGGER AREA ---
func _on_area_2d_3_body_entered(_body: CharacterBody2D) -> void:
	print("Player touched the trigger!")
	

func _on_area_2d_body_entered(_body: Node2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/level_1_2.tscn", Vector2(-705,186))


func _on_area_2d_2_body_entered(body: Node2D) -> void:
	GameEvents.load_scene_with_position("res://scenes/level_1_2.tscn", Vector2(-606, 443))
