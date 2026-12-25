class_name CafeModels
extends RefCounted
## The few things a cafe on the pavement is made of, built from simple shapes: a round table with two cups, a
## chair, a striped parasol. Each is a node of BatchedMeshes, so all of them of one kind are drawn together.

const SIDES := 8   # panels of a parasol

static var _paints: Dictionary[Color, StandardMaterial3D] = {}
static var _striped: StandardMaterial3D
static var _shade: ArrayMesh
static var _legs: ArrayMesh


static func table(s: StreetLifeSettings) -> Node3D:
	var out := Node3D.new()
	_put(out, SharedMeshes.cylinder(s.table_wide / 2.0, s.table_wide / 2.0, 0.1), s.table_color, Vector3(0.0, s.table_high, 0.0))
	_put(out, SharedMeshes.cylinder(0.07, 0.07, s.table_high), s.iron, Vector3(0.0, s.table_high / 2.0, 0.0))
	_put(out, SharedMeshes.cylinder(0.12, 0.4, 0.08), s.iron, Vector3(0.0, 0.04, 0.0))
	for side: float in [-1.0, 1.0]:
		_put(out, SharedMeshes.cylinder(0.14, 0.09, 0.2), s.cup, Vector3(side * 0.42, s.table_high + 0.15, side * 0.18))
	return out


## It looks to -z.
static func chair(s: StreetLifeSettings) -> Node3D:
	var out := Node3D.new()
	var wide := s.chair.x
	_put(out, SharedMeshes.box(Vector3(wide, 0.09, wide)), s.chair_color, Vector3(0.0, s.chair.y, 0.0))
	_put(out, SharedMeshes.box(Vector3(wide, 0.34, 0.09)), s.chair_color, Vector3(0.0, s.chair.z - 0.17, wide / 2.0 - 0.05))
	if _legs == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var high := s.chair.z if z > 0.0 else s.chair.y
				st.append_from(SharedMeshes.box(Vector3(0.07, high, 0.07)), 0, Transform3D(Basis(),
						Vector3(x * (wide / 2.0 - 0.05), high / 2.0, z * (wide / 2.0 - 0.05))))
		_legs = st.commit()
	_put(out, _legs, s.iron, Vector3.ZERO)
	return out


## Open; its cloth is the child "Shade", which folds when it is made narrow.
static func parasol(s: StreetLifeSettings) -> Node3D:
	var out := Node3D.new()
	_put(out, SharedMeshes.cylinder(0.06, 0.06, s.parasol_high), s.iron, Vector3(0.0, s.parasol_high / 2.0, 0.0))
	_put(out, SharedMeshes.cylinder(0.3, 0.36, 0.14), s.iron, Vector3(0.0, 0.07, 0.0))
	if _shade == null:
		_shade = _cloth(s)
		_striped = StandardMaterial3D.new()
		_striped.vertex_color_use_as_albedo = true
		_striped.vertex_color_is_srgb = true
	var cloth := BatchedMesh.new()
	cloth.mesh = _shade
	cloth.material_override = _striped
	cloth.name = &"Shade"
	cloth.position.y = s.parasol_high
	out.add_child(cloth)
	return out


## A low cone of striped panels with a hem that hangs down, both sides of it.
static func _cloth(s: StreetLifeSettings) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := s.parasol_wide / 2.0
	var falls := s.parasol_wide * 0.2
	for k in SIDES:
		var a := Vector3(sin(TAU * k / SIDES), 0.0, cos(TAU * k / SIDES)) * far + Vector3.DOWN * falls
		var b := Vector3(sin(TAU * (k + 1) / SIDES), 0.0, cos(TAU * (k + 1) / SIDES)) * far + Vector3.DOWN * falls
		var tip := (a + b) / 2.0 + Vector3.DOWN * 0.34
		st.set_color(s.parasol_colors[k % s.parasol_colors.size()])
		for corners: Array in [[Vector3.ZERO, b, a], [a, b, tip], [Vector3.ZERO, a, b], [a, tip, b]]:
			for corner: Vector3 in corners:
				st.add_vertex(corner)
	st.generate_normals()
	return st.commit()


static func paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.8
		_paints[color] = m
	return _paints[color]


static func _put(to: Node3D, mesh: Mesh, color: Color, at: Vector3) -> void:
	var part := BatchedMesh.new()
	part.mesh = mesh
	part.material_override = paint(color)
	part.position = at
	to.add_child(part)
