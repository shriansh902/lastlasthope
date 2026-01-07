extends TileMapLayer # Or 'TileMap' if you haven't updated to the newest 4.3 nodes

# --- SETTINGS ---
# The coordinates of your light tile in the Atlas (check TileSet editor)
var light_tile_coords = Vector2i(3, 0) 
var source_id = 0 # Usually 0 unless you have multiple sprite sheets

# Light Settings
var light_color = Color(1.0, 1.0, 1.0, 1.0) # Orange fire color
var light_energy = 0.6
var light_texture_scale = 2.0
# You need a texture for the light. Preload a standard circle glow.
var light_texture = preload("res://assets/sprites/scifi/scifi_3a2b.png") 

func _ready():
	spawn_lights_on_tiles()

func spawn_lights_on_tiles():
	# Get a list of every single tile placed in the game
	var used_cells = get_used_cells()
	
	for cell_pos in used_cells:
		# Check: Is this tile the "Torch" tile?
		var atlas_coords = get_cell_atlas_coords(cell_pos)
		
		if atlas_coords == light_tile_coords:
			create_light_at(cell_pos)

func create_light_at(cell_pos):
	# 1. Create the Light Node in memory
	var light = PointLight2D.new()
	
	# 2. Configure it
	light.texture = light_texture
	light.color = light_color
	light.energy = light_energy
	light.texture_scale = light_texture_scale
	light.shadow_enabled = true # Optional: Cast shadows
	
	# 3. Add it to the scene
	add_child(light)
	
	# 4. Position it (Convert Map Grid Coordinates -> World Pixels)
	# map_to_local gives the center of the tile
	light.position = map_to_local(cell_pos)
