extends HSlider

@export var audio_bus_name : String
var Audio_bus_ID

func _ready() -> void:
	Audio_bus_ID = AudioServer.get_bus_index(audio_bus_name)

func _on_value_changed(value: float) -> void:
	var dbbb = linear_to_db(value)
	AudioServer.set_bus_volume_db(Audio_bus_ID, dbbb)
