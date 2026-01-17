extends Control 
@onready var action_list = $ScrollContainer/VBoxContainer 
@onready var armour: CheckButton = $Control/Armour
@onready var sword: CheckButton = %Sword

var actions = ["Right", "Left", "Down", "Up", "Jump", "Attack", "roll", "invisible","Dash" ,"pulse_circ", "pulse_str", "elements", "Heal"]
var is_rebinding = false
var current_action = ""
var current_button = null
func _ready():
	
	$AnimationPlayer.play("RESET")
	$Control.visible =  false
	$Sprite2D.visible = false
	$ScrollContainer.visible = false
	for action_name in actions:
		var row = action_list.get_node(action_name) 
		var button = row.get_node("Button")
		

		_update_button_display(button, action_name)
		button.pressed.connect(_on_rebind_pressed.bind(button, action_name))

func resume():
	get_tree().paused = false
	$AnimationPlayer.play_backwards("blur")
	$Control.visible = false
func pause():
	get_tree().paused = true
	$AnimationPlayer.play("blur")
	$Control.visible = true
func testEsc():
	if Input.is_action_just_pressed("esc") and !get_tree().paused:
		pause()
	elif Input.is_action_just_pressed("esc") and get_tree().paused:
		resume()
func _on_resume_pressed() -> void:
	resume()
func _on_restart_pressed() -> void:
	resume()
	get_tree().reload_current_scene()
func _on_quit_pressed() -> void:
	get_tree().quit()
func _process(_delta):
	testEsc()
func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_screen.tscn")
func _on_controls_pressed() -> void:
	$Control.visible = false
	$Sprite2D.visible = true
	$ScrollContainer.visible = true
func _on_backfromcontrols_pressed() -> void:
	$Control.visible = true
	$Sprite2D.visible = false
	$ScrollContainer.visible = false

# Starts the "listening" mode
func _on_rebind_pressed(button, action):
	if not is_rebinding:
		is_rebinding = true
		current_action = action
		current_button = button
		button.text = "...." # Visual feedback
func _input(event):
	if is_rebinding and event is InputEventKey and event.pressed:
		InputMap.action_erase_events(current_action)
		InputMap.action_add_event(current_action, event)
		_update_button_display(current_button, current_action)
		is_rebinding = false
		get_viewport().set_input_as_handled()
func _update_button_display(button, action):
	var events = InputMap.action_get_events(action)
	if events.size() > 0:
		button.text = events[0].as_text().trim_suffix(" (Physical)")


func _on_armour_toggled(toggled_on: bool) -> void:
	if toggled_on:
		sword.button_pressed = true
		GameEvents.level_updated.emit(3) 
		$AudioStreamPlayer2D.play()
	else:
		GameEvents.level_updated.emit(2) # Fall back to Level 2: Sword
		$AudioStreamPlayer2D2.play()
func _on_sword_toggled(toggled_on: bool) -> void:
	if toggled_on:
		GameEvents.level_updated.emit(2) # Level 2: Sword
		$AudioStreamPlayer2D.play()
	else:
		armour.button_pressed = false
		GameEvents.level_updated.emit(1)
		$AudioStreamPlayer2D2.play()



func _on_save_pressed() -> void:
	GameEvents.SaveTheGame.emit()
