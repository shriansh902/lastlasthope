extends CanvasLayer

@onready var health_bar = $Control/HealthBar
@onready var stamina_bar = $Control/StaminaBar

func _ready():
	health_bar.value = 100
	# Only needed if you want to test without connecting manually
	pass
func update_health_ui(current_health, max_health):
	health_bar.max_value = max_health
	health_bar.value = current_health
