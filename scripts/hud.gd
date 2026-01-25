extends Control

# Find the HealthBar child
@onready var health_bar = $HealthBar

func update_health_ui(current_health, max_health):
	health_bar.max_value = max_health
	health_bar.value = current_health
