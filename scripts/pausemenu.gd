extends Control

func _ready():
	$AnimationPlayer.play("RESET")

func resume():
	get_tree().paused = false
	$AnimationPlayer.play_backwards("blur")

func pause():
	get_tree().paused = true
	$AnimationPlayer.play("blur")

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


func _on_resume_mouse_entered() -> void:
	pass # Replace with function body.


func _on_restart_mouse_entered() -> void:
	pass # Replace with function body.


func _on_quit_mouse_entered() -> void:
	pass # Replace with function body.


func _on_menu_mouse_entered() -> void:
	pass
	


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_screen.tscn")
