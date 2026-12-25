class_name StreetLines
extends Node3D
## Lines with washing and paper flags that a free block hangs across its street (StreetLife), from its houses to those
## on the other side, as high as nobody's door, sign or taxi is.

const Sfx := preload("res://scripts/sfx.gd")
const THIN := 0.05
const LEANS := 0.16   # radians: no two hang quite the same


## From one wall to another.
class Span:
	var from: Vector3
	var to: Vector3

	func length() -> float:
		return from.distance_to(to)

	func middle() -> Vector3:
		return (from + to) / 2.0

	## The place `share` of the way over, on a line that sags by `sag`: over there at x.
	func place(share: float, sag: float) -> Transform3D:
		var on := (to - from).normalized()
		var at := from.lerp(to, share) + Vector3.DOWN * 4.0 * sag * share * (1.0 - share)
		return Transform3D(Basis(on, Vector3.UP, on.cross(Vector3.UP)), at)


@export var life: StreetLife

var _s: StreetLifeSettings


func _ready() -> void:
	_s = life.settings
	life.began.connect(func(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
		if thing == StreetLife.Thing.LINES:
			_hang(block, at_once))


func _hang(block: int, at_once: bool) -> void:
	var spans := spans_of(block)
	if spans.is_empty():
		return
	var ropes := StreetPieces.new(SharedMeshes.box(Vector3.ONE))
	var flags := StreetPieces.new(_cut(_s.flag_shape, _s.flag_size))
	var clothes: Array[StreetPieces] = [StreetPieces.new(_cut(_s.shirt_shape, _s.cloth_size)),
			StreetPieces.new(_cut(_s.trousers_shape, _s.cloth_size)), StreetPieces.new(_cut(_s.sheet_shape, _s.cloth_size))]
	var middle := Vector3.ZERO
	var spots: Array[Vector3] = []
	for n in spans.size():
		var begins := _s.line_gap * n
		_string(ropes, spans[n], begins)
		if n % 2 == 0:
			_fill(spans[n], _s.flag_apart, begins, func(k: int, place: Transform3D, when: float) -> void:
				flags.add(place, _s.flag_colors[k % _s.flag_colors.size()], when))
		else:
			_fill(spans[n], _s.cloth_apart, begins, func(k: int, place: Transform3D, when: float) -> void:
				clothes[(k * 2 + n) % clothes.size()].add(place, _s.cloth_colors[(k + n) % _s.cloth_colors.size()], when))
		middle += spans[n].middle() / spans.size()
		spots.append(spans[n].middle())
		if not at_once:
			var tween := create_tween()
			tween.tween_interval(begins)
			tween.tween_callback(Sfx.play.bind(get_tree(), spots[-1], &"line_thrown"))
	for pieces: StreetPieces in [ropes, flags] + clothes:
		add_child(pieces)
		pieces.come(at_once)
	middle.y = 0.0
	# Along the street: the lines are seen from the side, and all of them one behind another.
	var along := (spans[0].to - spans[0].from).cross(Vector3.UP).normalized()
	var home := life.districts.start_building().global_position
	if along.dot(home - middle) < 0.0:
		along = -along
	life.set_sight(block, Sight.new(middle, spots, along, _s.lines_from, _s.lines_pitches))


## Where they go: straight out from a house of `block` to the wall across, not two too near each other.
func spans_of(block: int) -> Array[Span]:
	var all: Array[Span] = []
	var districts := life.districts
	for index in districts.block_members(block):
		var house := districts.buildings[index]
		var size := BuildingBox.size_of(house)
		for side: float in [0.0, -0.35, 0.35]:
			var out := -house.global_basis.z
			var wall := house.global_transform * Vector3(size.x * side, -size.y / 2.0, -size.z / 2.0)
			var other: Node3D = null
			var far := _s.line_longest
			for building in districts.buildings:
				if building == house or not building.visible:
					continue
				var gap := _reach(building, wall + out * 0.05, out)
				if gap < far:
					far = gap
					other = building
			if other == null or far < _s.line_shortest:
				continue
			var span := Span.new()
			var high := minf(minf(size.y, BuildingBox.size_of(other).y) * 0.8, _s.line_high)
			if high < _s.line_low:
				continue
			span.from = wall + Vector3.UP * high
			span.to = span.from + out * far
			all.append(span)
	# Together over one stretch of street: the one that holds most of them.
	var best: Array[Span] = []
	for first in all:
		var middle := first.middle()
		var near := all.filter(func(span: Span) -> bool: return span.middle().distance_to(middle) < _s.lines_within)
		near.sort_custom(func(a: Span, b: Span) -> bool: return a.middle().distance_to(middle) < b.middle().distance_to(middle))
		var kept: Array[Span] = []
		for span: Span in near:
			if kept.size() < _s.lines_most and kept.all(func(other: Span) -> bool: return _apart(span, other) >= _s.lines_apart):
				kept.append(span)
		if kept.size() > best.size():
			best = kept
	return best


## How far from `at` the way `out` meets a wall of `building`; INF when it goes past.
static func _reach(building: Node3D, at: Vector3, out: Vector3) -> float:
	var half := BuildingBox.size_of(building) / 2.0
	var into := building.global_transform.affine_inverse()
	var from := into * at
	var way := into.basis * out
	var enters := 0.0
	var leaves := INF
	for axis: int in [0, 2]:
		if is_zero_approx(way[axis]):
			if absf(from[axis]) > half[axis]:
				return INF
			continue
		var a := (-half[axis] - from[axis]) / way[axis]
		var b := (half[axis] - from[axis]) / way[axis]
		enters = maxf(enters, minf(a, b))
		leaves = minf(leaves, maxf(a, b))
	return enters if enters < leaves else INF


static func _apart(a: Span, b: Span) -> float:
	var closest := Geometry3D.get_closest_points_between_segments(a.from, a.to, b.from, b.to)
	return closest[0].distance_to(closest[1])


## The line itself, thrown across.
func _string(ropes: StreetPieces, span: Span, begins: float) -> void:
	var sag := span.length() * _s.line_sags
	var parts := 12
	for k in parts:
		var a := span.place(float(k) / parts, sag).origin
		var b := span.place((k + 1.0) / parts, sag).origin
		var on := (b - a).normalized()
		var turned := Basis(on, on.cross(Vector3.UP).cross(on).normalized(), on.cross(Vector3.UP).normalized())
		ropes.add(Transform3D(turned * Basis.from_scale(Vector3(a.distance_to(b) + 0.02, THIN, THIN)), (a + b) / 2.0), _s.line_color, begins + 0.03 * k)


## `put` something every `apart` metres of `span`.
func _fill(span: Span, apart: float, begins: float, put: Callable) -> void:
	var count := floori((span.length() - apart) / apart)
	for k in count:
		var place := span.place((k + 1.0) / (count + 1.0), span.length() * _s.line_sags)
		place.basis = place.basis * Basis(Vector3.RIGHT, LEANS * sin(k * 2.7 + span.from.x))
		put.call(k, place, begins + 0.35 + 0.05 * k)


## Cut out of cloth or paper: `outline` (its line at y 0, down is positive), `size` metres, seen from both sides.
static func _cut(outline: PackedVector2Array, size: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := Geometry2D.triangulate_polygon(outline)
	for side: float in [1.0, -1.0]:
		tool.set_normal(Vector3(0.0, 0.0, side))
		for k in corners.size():
			var corner := outline[corners[k if side > 0.0 else corners.size() - 1 - k]]
			tool.add_vertex(Vector3((corner.x - 0.5) * size.x, -corner.y * size.y, side * 0.01))
	return tool.commit()
