class_name StreetPieces
extends MultiMeshInstance3D
## Many small things of one shape and any colours, all in one MultiMesh, that spring up one after another, each at its
## second (StreetLines, PaintedDoor).

const POP := 0.3

var _places: Array[Transform3D] = []
var _colors: Array[Color] = []
var _when := PackedFloat32Array()


func _init(shape: Mesh) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	material_override = paint


## One more, at `place`, which is there from second `when` on.
func add(place: Transform3D, color: Color, when := 0.0) -> void:
	_places.append(place)
	_colors.append(color)
	_when.append(when)


## All that were added come, or are there already.
func come(at_once: bool) -> void:
	multimesh.instance_count = _places.size()
	for k in _places.size():
		multimesh.set_instance_color(k, _colors[k])
	var last := 0.0
	for when in _when:
		last = maxf(last, when)
	last += POP
	_show(last if at_once else 0.0)
	if not at_once:
		create_tween().tween_method(_show, 0.0, last, last)


func _show(clock: float) -> void:
	for k in _places.size():
		var share := clampf((clock - _when[k]) / POP, 0.0, 1.0)
		var big := maxf(ease(share, 0.4) * (1.0 + 0.25 * sin(share * PI)), 0.001)
		multimesh.set_instance_transform(k, Transform3D(_places[k].basis * big, _places[k].origin))
