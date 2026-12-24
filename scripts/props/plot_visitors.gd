class_name PlotVisitors
extends MultiMeshInstance3D
## The people of one special plot: while it is empty and yours, five neighbours stand on the lawn
## and ask what goes there; then its visitors, eight for a full piece and fewer in the same share.
## They come on foot along the streets, from the doors of the houses they live in (every free
## block, or only this one), stand round their piece, and now and then one goes home and
## another comes. Only a sight: Plots has the numbers.

const HEIGHT := 1.8
const RADIUS := 0.35

## One body: where it walks, and how far it has come.
class Walker:
	var place := -1               # the piece, -1 for a neighbour who asks
	var spot := 0                 # and where round it
	var path := PackedVector3Array()
	var along := 0.0
	var long := 0.0
	var leaving := false
	var at := Vector3.INF


var lawn: PlotLawn
var districts: Districts
var plots: Plots
var s: PlotSettings

var _walkers: Array[Walker] = []
var _timer := 0.0
var _change := 0.0
var _dirty := false


func _init(of: PlotLawn, d: Districts) -> void:
	lawn = of
	districts = d
	plots = of.plots
	s = of.s


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = SharedMeshes.capsule(RADIUS, HEIGHT)
	material_override = paint
	custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 1000, 8000))
	plots.changed.connect(func(k: int) -> void:
		if k == lawn.k:
			_timer = 0.0)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.25
		_count()
	_change += delta
	if _change >= s.change_seconds:
		_change = 0.0
		_send_one_home()
	for w in _walkers:
		if w.along < w.long:
			w.along = minf(w.along + s.walk_speed * delta, w.long)
			w.at = _on_path(w)
			_dirty = true
	for n in range(_walkers.size() - 1, -1, -1):
		if _walkers[n].leaving and _walkers[n].along >= _walkers[n].long:
			_walkers.remove_at(n)
			_dirty = true
	if _dirty:
		_dirty = false
		_stand()


## How many of them there should be now, and how many there are.
func _count() -> void:
	var plot := plots.all[lawn.k]
	_fit(-1, s.askers if plots.asks(lawn.k) and not lawn.is_tried() else 0)
	for place in Plots.PLACES:
		var piece := plot.pieces[place]
		_fit(place, roundi(float(s.bodies * piece.visitors) / s.visitors) if piece else 0)


func _fit(place: int, wanted: int) -> void:
	var here := _walkers.filter(func(w: Walker) -> bool: return w.place == place and not w.leaving)
	while here.size() > wanted:
		_go_home(here.pop_back())
	var taken := here.map(func(w: Walker) -> int: return w.spot)
	for spot in s.bodies:
		if here.size() >= wanted:
			return
		if not taken.has(spot):
			here.append(_come(place, spot))


## Somebody sets out from a door for `spot` at `place`; or stands there already, asking.
func _come(place: int, spot: int) -> Walker:
	var w := Walker.new()
	w.place = place
	w.spot = spot
	var end := _spot(place, spot)
	w.path = PackedVector3Array([end]) if place < 0 else _way_from(_door(), end)
	_measure(w)
	_walkers.append(w)
	_dirty = true
	return w


func _go_home(w: Walker) -> void:
	w.leaving = true
	if w.place >= 0:
		w.path = _way_from(_door(), w.at)
		w.path.reverse()
	_measure(w)


func _send_one_home() -> void:
	var here := _walkers.filter(func(w: Walker) -> bool:
		return w.place >= 0 and not w.leaving and w.along >= w.long)
	if not here.is_empty():
		_go_home(here.pick_random())
		_timer = 0.0


func _measure(w: Walker) -> void:
	w.along = 0.0
	w.long = 0.0
	for n in range(1, w.path.size()):
		w.long += w.path[n].distance_to(w.path[n - 1])
	w.at = w.path[0]


func _on_path(w: Walker) -> Vector3:
	var left := w.along
	for n in range(1, w.path.size()):
		var step := w.path[n].distance_to(w.path[n - 1])
		if left <= step:
			return w.path[n - 1].lerp(w.path[n], left / maxf(step, 0.001))
		left -= step
	return w.path[w.path.size() - 1]


## Round the middle of a piece; a neighbour who asks round the middle of the lawn.
func _spot(place: int, spot: int) -> Vector3:
	if place < 0:
		var turn := TAU * (spot + 0.3) / s.askers
		return lawn.to_global(Vector3(cos(turn) * s.ask_ring.x, 0.0, sin(turn) * s.ask_ring.y))
	# A little off the even circle, so they are no clockwork.
	var angle := TAU * (spot + 0.18 * sin(spot * 2.4 + place)) / s.bodies
	return lawn.to_global(lawn.part_middle(place) + Vector3(cos(angle) * s.ring.x, 0.0, sin(angle) * s.ring.y))


## A door they may come from.
func _door() -> Node3D:
	var block := plots.all[lawn.k].block
	var blocks: Array[int] = [block]
	if districts.state_of(block) == Districts.State.FREE:
		blocks.assign(range(districts.block_count()).filter(func(b: int) -> bool:
			return districts.state_of(b) == Districts.State.FREE))
	return districts.buildings[Array(districts.block_members(blocks.pick_random())).pick_random()]


## Along the streets from the door of `house` to `end` on the lawn.
func _way_from(house: Node3D, end: Vector3) -> PackedVector3Array:
	var city := districts.city
	var door := BuildingBox.door_of(house)
	var gate := lawn.to_global(Vector3(0.0, 0.0, -plots.all[lawn.k].size.y / 2.0))
	var out := PackedVector3Array([door])
	for node in city.route(city.nearest_node(door), city.nearest_node(gate)):
		out.append(city.node_position(node))
	out.append(gate)
	out.append(end)
	return out


func _stand() -> void:
	if multimesh.instance_count < _walkers.size():
		multimesh.instance_count = _walkers.size() + s.bodies
	multimesh.visible_instance_count = _walkers.size()
	for n in _walkers.size():
		var w := _walkers[n]
		var hop := absf(sin(w.along * PI * 0.5)) * s.walk_hop if w.along < w.long else 0.0
		multimesh.set_instance_transform(n, Transform3D(Basis(), w.at + Vector3.UP * (HEIGHT / 2.0 + hop)))
		multimesh.set_instance_color(n, s.shirt(w.spot + maxi(w.place, 0)))
