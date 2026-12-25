class_name QueuePeople
extends MultiMeshInstance3D
## The people of a queue (EdictShow), all in one MultiMesh: every few seconds the first one goes in at the door, all the others move
## up, and somebody new joins at the end. In a queue that goes all the way round the block nobody ever goes in.

const TALL := 1.8
const HOPS := 0.1

var _s: EdictSettings
var _places: Array[Transform3D] = []
var _end := Transform3D()      # where the first one goes,
var _is_ring := false
var _clock := 0.0
var _first := 0                # how many have gone in


func _init(s: EdictSettings) -> void:
	_s = s


## They stand on `places`, the first of them first, and go in at `door`; round and round when it is a `ring`.
func stand(places: Array[Transform3D], door: Transform3D, ring: bool) -> void:
	_places = places
	_end = door
	_is_ring = ring
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	material_override = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = SharedMeshes.capsule(0.35, TALL)
	multimesh.instance_count = places.size() + (0 if ring else 1)
	_clock = randf() * _s.queue_turn * 0.5
	_paint_all()
	_put(0.0)


func _process(delta: float) -> void:
	_clock += delta
	if _clock < _s.queue_turn:
		return
	var share := (_clock - _s.queue_turn) / _s.queue_walk
	if share < 1.0:
		_put(share)
		return
	_clock = 0.0
	_first += 1
	_paint_all()
	_put(0.0)


## Everybody `share` of the way from his place to the next.
func _put(share: float) -> void:
	var count := multimesh.instance_count
	for k in count:
		var from := _places[mini(k, _places.size() - 1)]
		var to := _places[k - 1] if k > 0 else (_places[-1] if _is_ring else _end)
		var way := smoothstep(0.0, 1.0, share)
		var big := 1.0
		if not _is_ring:
			big = 1.0 - way if k == 0 else (way if k == count - 1 else 1.0)
		if k == count - 1 and not _is_ring:
			to = from
		var at := from.origin.lerp(to.origin, way)
		at.y = TALL / 2.0 * big + absf(sin(share * PI * 2.0)) * HOPS
		multimesh.set_instance_transform(k, Transform3D(from.basis * maxf(big, 0.001), at))


## Who stands where: they take their colours with them.
func _paint_all() -> void:
	for k in multimesh.instance_count:
		var who := (k + _first) % multimesh.instance_count if _is_ring else k + _first
		multimesh.set_instance_color(k, _s.queue_color((who * 7 + floori(who / 5.0)) % _s.queue_colors.size()))
