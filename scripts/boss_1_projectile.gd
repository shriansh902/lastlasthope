extends Area2D

var velocity = Vector2(600,0)
var damage = 15

func _physics_process(delta):
	position += velocity * delta

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()

func _on_body_entered(body):
	if body.name == "Player": # Or use your specific Player class name
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
