# Flame.gd
extends Area2D

const SPEED = 400
var direction = Vector2.RIGHT # Default direction

func _physics_process(delta):
	# Move in the direction we were told to go
	position += direction * SPEED * delta

# Delete flame if it hits a wall or goes off screen
func _on_body_entered(body):
	if body.name == "Player": 
		# Add your damage code here, e.g., body.take_damage()
		queue_free() # Destroy flame
	elif body.name != "Boss0": # Don't hit the boss himself!
		queue_free()
