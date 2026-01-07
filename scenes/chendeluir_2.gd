extends PointLight2D

@export var min_energy: float = 0.5   # The lowest the glow will go
@export var max_energy: float = 2.0   # The highest the glow will go
@export var speed: float = 2.0        # How fast it transitions

var target_energy: float = 1.0

func _ready():
	# Initialize with a random target
	target_energy = randf_range(min_energy, max_energy)

func _process(delta):
	# Smoothly move the current energy toward the target energy
	energy = move_toward(energy, target_energy, speed * delta)
	
	# If we have reached the target, pick a new random target
	if abs(energy - target_energy) < 0.01:
		target_energy = randf_range(min_energy, max_energy)
