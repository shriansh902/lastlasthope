extends TileMap
var source_tile = 0

var pt1 = Vector2i(38,16)
var pt2 = Vector2i(7,3)
var pt3 = Vector2i(7,4)

var pt4 = Vector2i(23,10)

var pt5 = Vector2i(5,3)
var pt6 = Vector2i(5,4)
var pt7 = Vector2i(34,16)

func _on_dig_area_dig_1() -> void:
	print("gj")
	var target_tile_1 = Vector2i(-106,64)
	var target_tile_2 = Vector2i(-106,65)
	var target_tile_3 = Vector2i(-106,66)
	var target_tile_4 = Vector2i(-106,67)
	
	var target_tile_5 = Vector2i(-105,64)
	var target_tile_6 = Vector2i(-105,65)
	var target_tile_7 = Vector2i(-105,66)
	var target_tile_8 = Vector2i(-105,67)
	
	var target_tile_10 = Vector2i(-104,64)
	var target_tile_9= Vector2i(-104,65)
	var target_tile_11= Vector2i(-104,66)
	var target_tile_12= Vector2i(-104,67)
	
	set_cell(0, target_tile_1, source_tile, pt4)
	set_cell(0, target_tile_2, source_tile, pt2)
	set_cell(0, target_tile_3, source_tile, pt3)
	set_cell(0, target_tile_4, source_tile, pt3)
	
	set_cell(0, target_tile_5, source_tile, Vector2i(23,10))
	set_cell(0, target_tile_6, source_tile, pt4)
	set_cell(0, target_tile_7, source_tile, pt4)
	set_cell(0, target_tile_8, source_tile, pt4)
	
	set_cell(0, target_tile_9, source_tile, Vector2i(5,3))
	set_cell(0, target_tile_10, source_tile, pt4)
	set_cell(0, target_tile_11, source_tile, pt6)
	set_cell(0, target_tile_12, source_tile, pt6)
	
