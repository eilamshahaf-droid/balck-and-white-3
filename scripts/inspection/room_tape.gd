class_name RoomTape
extends Node3D
## City Hall's red tape on one room of a house of yours, on its front: two printed strips crossed
## over the room's windows, which are dark behind them, and one loose end up the wall to the
## roof. Tapes puts it on and takes it off; what waves over the roof and the scrap that hangs
## on it are drawn on the screen (TapeScraps).

const I: InspectorSettings = preload("res://data/inspectors.tres")

var building: Node3D
var piece: BuildingLayout.Piece
## The head of who put it on, for City Hall's slip.
var face := Inspector.Wear.HAT
## The hand is on it.
var hot := false:
	set(on):
		if on != hot:
			hot = on
			_edge.visible = on

var _layout: BuildingLayout
var _pane := MeshInstance3D.new()    # the dark windows
var _edge := Node3D.new()            # the yellow line round them
var _strips: Array[MeshInstance3D] = []   # the two, and the end up the wall
var _room := Rect2()                 # on the front, metres: x to the right as seen from the street, y up
var _cross := Rect2()                # and what the strips cross, over the neighbour's wall if they must
var _half := Vector3.ZERO
static var _paint: StandardMaterial3D
static var _shade: StandardMaterial3D
static var _yellow: StandardMaterial3D


func _init(on: Node3D, layout: BuildingLayout, room: BuildingLayout.Piece) -> void:
	building = on
	piece = room
	_layout = layout
	_make_paints()
	add_child(_pane)
	add_child(_edge)
	_edge.visible = false
	for k in 3:
		var strip := MeshInstance3D.new()
		strip.material_override = _paint
		_strips.append(strip)
		add_child(strip)


## Lay it over the room as the house is now.
func lay() -> void:
	# Turned round, so that its x runs to the right for who stands in the street.
	global_transform = building.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_half = BuildingBox.size_of(building) / 2.0
	var place := Vector2(_half.x * 2.0 / _layout.columns, _half.y * 2.0 / _layout.rows)
	var cells := cells_of(piece.kind)
	_room = Rect2(Vector2(piece.origin + cells.position) * place - Vector2(_half.x, _half.y), Vector2(cells.size) * place)
	var least := (I.tape_least * place).min(Vector2(_half.x, _half.y) * 2.0).max(_room.size)
	_cross = Rect2(_room.get_center() - least / 2.0, least)
	_cross.position = _cross.position.clamp(-Vector2(_half.x, _half.y), Vector2(_half.x, _half.y) - least)
	_pane.mesh = _quad(_room.size, _shade)
	_pane.position = Vector3(_room.get_center().x, _room.get_center().y, _half.z + I.tape_off)
	for child in _edge.get_children():
		child.queue_free()
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var bar := MeshInstance3D.new()
		bar.mesh = _quad(Vector2(I.tape_edge, _room.size.y) if side.x != 0.0 else Vector2(_room.size.x, I.tape_edge), _yellow)
		var at := _room.get_center() + side * _room.size / 2.0
		bar.position = Vector3(at.x, at.y, _half.z + I.tape_off * 1.2)
		_edge.add_child(bar)
	var ends := _ends()
	for k in 3:
		var along := ends[k * 2 + 1] - ends[k * 2]
		var strip := _strips[k]
		strip.mesh = _strip_mesh(along.length())
		var middle := (ends[k * 2] + ends[k * 2 + 1]) / 2.0
		strip.position = Vector3(middle.x, middle.y, _half.z + I.tape_off * (1.5 + k * 0.2))
		strip.rotation.z = along.angle()


## It is being put on: one strip, the other, then the end up the wall.
func stick() -> void:
	for k in 3:
		_strips[k].scale.x = 0.01
		var tween := create_tween()
		tween.tween_interval(I.tape_rip * k)
		tween.tween_property(_strips[k], ^"scale:x", 1.0, I.tape_rip)


## Its corners come loose: `far` is 0 while it holds and 1 when it falls.
func loosen(far: float) -> void:
	var ends := _ends()
	for k in 2:
		_strips[k].rotation.z = (ends[k * 2 + 1] - ends[k * 2]).angle() + sin(far * (9.0 + k * 4.0)) * far * I.tape_droop
		_strips[k].position.y = _cross.get_center().y - far * I.tape_droop


## Off: the light behind it goes on again.
func come_off() -> void:
	hot = false
	for strip in _strips:
		strip.visible = false
	var light := _yellow.duplicate() as StandardMaterial3D
	light.albedo_color = I.tape_light
	_pane.material_override = light
	var tween := create_tween()
	tween.tween_property(light, ^"albedo_color:a", 0.0, I.tape_light_seconds)
	tween.tween_callback(queue_free)


## Where the loose end leaves the wall, at the edge of the roof.
func roof_edge() -> Vector3:
	return to_global(Vector3(_riser_x(), _half.y, _half.z))


## The middles of the strips and of the end on the wall: from, to, from, to.
func lines() -> PackedVector3Array:
	var out := PackedVector3Array()
	for end in _ends():
		out.append(to_global(Vector3(end.x, end.y, _half.z + I.tape_off)))
	return out


## Does `from` look at the front of the house, so that the strips can be seen.
func is_seen_from(from: Vector3) -> bool:
	return to_local(from).z > _half.z


## The places of a room of `kind` the strips cross, from its corner: all of it when it is a
## plain rectangle, else its widest floor.
static func cells_of(kind: RoomKind) -> Rect2i:
	var box := RoomPictures.box_of(kind)
	if box.x * box.y == kind.cells.size():
		return Rect2i(Vector2i.ZERO, box)
	var row := FloorStrips.name_row(kind)
	return Rect2i(row.x, row.y, row.z, 1)


## The ends of the two strips and of the one up the wall, on the front.
func _ends() -> PackedVector2Array:
	var r := _cross.grow(I.tape_over)
	var up := _riser_x()
	return [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y),
			Vector2(up, _cross.end.y), Vector2(up, _half.y + I.tape_width * 0.5)]


func _riser_x() -> float:
	return minf(_cross.end.x, _half.x - I.tape_width)


static func _quad(size: Vector2, paint: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paint
	return quad


## A strip `long` metres of the printed tape, its words one after another.
static func _strip_mesh(long: float) -> ArrayMesh:
	var times := long / (I.tape_width * I.tape_print.get_width() / I.tape_print.get_height())
	var from := 0.5 - times / 2.0
	var half := Vector2(long, I.tape_width) / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		tool.set_uv(Vector2(from + times * (corner.x + 1.0) / 2.0, (1.0 - corner.y) / 2.0))
		tool.add_vertex(Vector3(corner.x * half.x, corner.y * half.y, 0.0))
	return tool.commit()


static func _make_paints() -> void:
	if _paint:
		return
	_paint = _flat(Color.WHITE)
	var picture := I.tape_print.get_image()   # printed words shimmer from far away without smaller copies
	if picture.is_compressed():
		picture.decompress()
	picture.generate_mipmaps()
	_paint.albedo_texture = ImageTexture.create_from_image(picture)
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_shade = _flat(I.tape_dark)
	_yellow = _flat(I.tape_hot)


static func _flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	if color.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.render_priority = ArtStyle.DOF_PRIORITY + 1
	return paint
