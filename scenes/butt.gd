extends Node2D

var button_type = null

func _ready() -> void:
	$Control/menu.visible = true
	$Control/start.visible = true
	$Control/quit.visible = true
	$Panel.visible = false
	$credits.visible = false

func _on_button_pressed() -> void: #start button
	button_type = "start"
	print("dsh")
	$ColorRect.visible = true
	$ColorRect/AnimationPlayer.play("in")
	$ColorRect/Timer.start()
	
func _on_timer_timeout() -> void:
	if button_type == "start":
		get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_button_2_pressed() -> void: #menu button
	$Control/menu.visible = false
	$Control/start.visible = false
	$Control/quit.visible = false
	$Panel.visible = true

func _on_button_3_pressed() -> void: #quit button
	get_tree().quit()




func _on_exit_pressed() -> void:
	_ready()


func _on__pressed() -> void:
	$Control/menu.visible = false
	$Control/start.visible = false
	$Control/quit.visible = false
	$credits.visible = true
	


func _on_back_pressed() -> void:
	_ready()
	$credits/back. visible = false
