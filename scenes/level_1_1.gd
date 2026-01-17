extends Node2D
@onready var hud_control = $HUD/Control
@onready var player = $Player
@onready var hud = $HUD
var num = 1

func _ready():
	GameEvents.CharLevel.emit(1001)
	
	$Control.visible = false # Hide UI at start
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
	$Control.visible = true # IMPORTANT: Make sure the main parent is visible!
	$Control/a.visible = true
	$Control/Tablet.visible = true
	$r.visible = true
	
	update_tablet_ui()

# --- 3. BUTTONS ---
func _on_l_pressed() -> void:
	print("Left button clicked!")
	if num > 1:
		num -= 1
		update_tablet_ui()

func _on_r_pressed() -> void:
	print("Right button clicked!")
	if num < 4:
		num += 1
		update_tablet_ui()

func _on_button_pressed() -> void:
	$Control.visible = false

func _on_area_2d_body_entered(_body: Node2D) -> void:
	get_tree().change_scene_to_file("res://scenes/level_1_2.tscn")


func _on_area_2d_2_body_entered(body: Node2D) -> void:
	GameEvents.load_scene_with_position("res://Scenes/level_1_2.tscn", Vector2(-606, 443))
