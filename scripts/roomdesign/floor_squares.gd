class_name FloorSquares
extends MeshInstance3D
## The lines of the grid (every second one, or they are a mesh) on the floor of place `c` of a room in the room designer, the room
## `w` metres wide and centred on x = 0.


func _init(c: Vector2i, w: float, settings: RoomDesignerSettings) -> void:
	var lines := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = settings.grid_color
	var y := c.y * settings.floor_height + 0.01
	var left := c.x * settings.bay_width - w / 2.0
	var half := settings.depth / 2.0
	lines.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var x := 0.0
	while x <= settings.bay_width + 0.001:
		lines.surface_add_vertex(Vector3(left + x, y, -half))
		lines.surface_add_vertex(Vector3(left + x, y, half))
		x += settings.grid_line
	var z := -half
	while z <= half + 0.001:
		lines.surface_add_vertex(Vector3(left, y, z))
		lines.surface_add_vertex(Vector3(left + settings.bay_width, y, z))
		z += settings.grid_line
	lines.surface_end()
	mesh = lines
