extends Node

signal level_updated(new_lv: int)
signal change_character_sprite(l)
signal CharLevel(charlvl: int)
signal SaveTheGame
var target_player_location: Vector2 = Vector2.ZERO
var should_reposition: bool = false

func load_scene_with_position(scene_path: String, player_pos: Vector2):
	target_player_location = player_pos
	should_reposition = true
	get_tree().change_scene_to_file(scene_path)
