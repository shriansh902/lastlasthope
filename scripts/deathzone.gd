extends Area2D

func _on_body_entered(body):
	# Check if the thing that fell in is actually the Player
	# (We assume your player node is named "Player" or is in a group named "player")
	if body.name == "Player":
		print("Player fell in the void!")
		
		# Option A: Restart the Level immediately (Mario Style)
		get_tree().reload_current_scene()
		
		# Option B: Call a 'die' function on the player (If you have health/lives)
		# body.die()
