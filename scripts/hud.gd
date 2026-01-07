extends CanvasLayer

@onready var health_bar = $Control/HealthBar
@onready var stamina_bar = $Control/StaminaBar

func _ready():
	# Only needed if you want to test without connecting manually
	pass

func update_health(new_value):
	health_bar.value = new_value

func update_stamina(new_value):
	stamina_bar.value = new_value
