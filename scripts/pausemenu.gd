extends Control 
func _ready():
	$AnimationPlayer.play("RESET")
	$Control.visible =  false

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
	get_tree().change_scene_to_file("res://scenes/main_screen.tscn")
	
func _on_controls_pressed() -> void:
	$Control.visible = false
	$s.visible = true
	

func _on_sword_toggled(toggled_on: bool) -> void:
	var l = 1 
	if l== 1:
		l = 2
	if l == 2:
		l = 1
	GameEvents.emit_signal("change_character_sprite", l)



func _on_armour_toggled(toggled_on: bool) -> void:
	pass # Replace with function body.
