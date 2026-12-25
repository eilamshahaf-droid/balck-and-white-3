class_name PlotPictures
extends StudioPictures
## Photographs of the special plots for the papers about them: the empty lawn, a lawn with all of one kind on it, and a
## single piece.

const ALL := -1

var settings: PlotSettings

var _kinds: Dictionary[StringName, PlotKind] = {}


func _init(s: PlotSettings) -> void:
	super(s.picture, s.picture_street, s.picture_ambient, s.picture_sun)
	settings = s


## All of `kind` on a lawn, or only the piece for `place`; the empty lawn without a kind. Null
## while it is being taken.
func picture(kind: PlotKind, place := ALL) -> Texture2D:
	var id := kind.id if kind else &""
	_kinds[id] = kind
	return _ask([id, place])


func _build(what: Variant, stage: Node3D) -> void:
	var kind := _kinds[what[0]]
	var place: int = what[1]
	var size := settings.picture_plot
	var part := (size - Vector2.ONE * settings.path_width * 3.0) / 2.0
	var middle := Vector3.ZERO
	var far := settings.picture_from
	if place == ALL:
		_put(stage, PlotLawn.path_mesh(size, settings), _flat(settings.path_color), middle)
	else:
		far *= 0.5
		size = part * 1.6
	_put(stage, SharedMeshes.box(Vector3(size.x, 0.02, size.y)), _flat(settings.grass), middle)
	for n in Plots.PLACES:
		if kind and place in [ALL, n]:
			var off := (part + Vector2.ONE * settings.path_width) / 2.0
			var at := PlotLawn.place_offset(n, off) if place == ALL else Vector3.ZERO
			_put(stage, PlotModels.mesh(kind.id, n), PlotModels.paint(kind.id, n), at)
	_camera.position = Vector3(-0.45, 1.0, -1.0).normalized() * far
	_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.6, 0.0))
