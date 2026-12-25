class_name StreetCafe
extends Node3D
## The cafe a free block opens on its pavement (StreetLife): beside the door of the house with the most room
## before it, tables, chairs, a parasol and a board, put down one after another; then the guests come out of the
## houses and sit down. What lay there is carried away first.

const Sfx := preload("res://scripts/sfx.gd")
const LitterBody := preload("res://scripts/litter.gd")
const BODY := Vector2(0.35, 1.8)   # radius, height
const HOPS := 0.12

@export var life: StreetLife

var _s: StreetLifeSettings


func _ready() -> void:
	_s = life.settings
	life.began.connect(func(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
		if thing == StreetLife.Thing.CAFE:
			_open(block, at_once))


func _open(block: int, at_once: bool) -> void:
	if at_once:   # the walls of a city just built can't be felt yet
		await get_tree().physics_frame
		await get_tree().physics_frame
	var place := _best_place(block)
	_clear(place, at_once)
	var cafe := Node3D.new()
	add_child(cafe)
	cafe.global_transform = place
	var things: Array[Node3D] = []
	var seats: Array[Transform3D] = []
	for n in _s.tables:
		var at := Vector3((n - (_s.tables - 1) / 2.0) * _s.table_gap, 0.0, 0.0)
		things.append(_stand(cafe, CafeModels.table(_s), Transform3D(Basis(), at)))
		for side: float in [-1.0, 1.0]:
			# Both a little toward the street, so that nobody shows it his back.
			var turn := Basis(Vector3.UP, side * PI / 2.0 + side * 0.35)
			var seat := Transform3D(turn, at + turn.z * _s.chair_out)
			seats.append(seat)
			things.append(_stand(cafe, CafeModels.chair(_s), seat))
	things.append(_stand(cafe, _board(), Transform3D(Basis(Vector3.UP, 0.3), Vector3(-(_s.tables / 2.0) * _s.table_gap, 0.0, -0.9))))
	things.append(_stand(cafe, CafeModels.parasol(_s), Transform3D(Basis(Vector3.UP, 0.2), Vector3(_s.table_gap / 2.0, 0.0, 0.35))))
	if not at_once:
		_put_down(things)
	for n in _s.guests:
		var seat := seats[(n * 2 + floori(n / 3.0)) % seats.size()]
		_seat(cafe, n, seat, at_once, _s.cafe_step * things.size() + _s.pop + 0.4 * n)
	var spots: Array[Vector3] = []
	for seat in seats:
		spots.append(place * seat.origin + Vector3.UP)
	life.set_sight(block, Sight.new(place.origin, spots, -place.basis.z, _s.look_from * 0.75, _s.look_pitches))


# --- Where ---

## The middle of the pavement for it, its street at -z: beside the door of the house where nothing but rubbish
## stands in the way, that looks to where the game began if there is one, and is wide.
func _best_place(block: int) -> Transform3D:
	var districts := life.districts
	var home := districts.start_building().global_position
	var best := Transform3D()
	var most := -INF
	for index in districts.block_members(block):
		var building := districts.buildings[index]
		var size := BuildingBox.size_of(building)
		var room := _room()
		for side: float in [-1.0, 1.0]:
			var place := building.global_transform * Transform3D(Basis(),
					Vector3(side * (_s.cafe_beside + room.x / 2.0 - 1.0), -size.y / 2.0, -size.z / 2.0 - _s.cafe_out))
			var out := -place.basis.z
			var good := out.dot((home - place.origin).normalized()) - 4.0 * _in_the_way(place)
			good += minf((size.x / 2.0 - _s.cafe_beside) / room.x, 1.0) - (0.5 if districts.is_office(index) else 0.0)
			if good > most:
				most = good
				best = place
	return best


func _room() -> Vector2:
	return Vector2(_s.cafe_room.x * _s.tables, _s.cafe_room.y)


## How much stands at `place` that nobody can carry away: walls, trees, doors, and the street itself.
func _in_the_way(place: Transform3D) -> float:
	var out := 0.0
	for hit in _bodies_at(place):
		out += float(not (hit is StreetProp or hit is Citizen or hit is Taxi or hit is LitterBody))
	for door: Node3D in get_tree().get_nodes_in_group(&"doors"):
		var at := place.affine_inverse() * door.global_position
		out += float(absf(at.x) < _room().x / 2.0 + 0.8 and absf(at.z) < _room().y)
	var plan := life.districts.city.plan
	for x: float in [-0.5, 0.0, 0.5]:
		var corner := place * Vector3(x * _room().x, 0.0, -_room().y / 2.0)
		var spot := Vector2(corner.x, corner.z)
		var near := plan.on_road(spot)
		out += float(plan.on_way(near.road, near.along).origin.distance_to(spot) < plan.roads[near.road].road / 2.0)
	return out


func _bodies_at(place: Transform3D) -> Array[Node3D]:
	var box := BoxShape3D.new()
	box.size = Vector3(_room().x, 2.0, _room().y)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = place.translated(Vector3.UP * 1.3)   # over the ground itself
	query.collision_mask = City.LAYER_WORLD | City.LAYER_PROPS
	var out: Array[Node3D] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 64):
		out.append(hit.collider)
	return out


## What lies about there is carried away.
func _clear(place: Transform3D, at_once: bool) -> void:
	for body in _bodies_at(place):
		if not body is StreetProp:
			continue
		if at_once:
			body.queue_free()
			continue
		var tween := create_tween()
		tween.tween_interval(randf() * 0.4)
		tween.tween_property(body, ^"scale", Vector3.ONE * 0.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(body.queue_free)


# --- What stands there ---

func _stand(cafe: Node3D, thing: Node3D, at: Transform3D) -> Node3D:
	thing.transform = at
	cafe.add_child(thing)
	return thing


## One after another they are put down, and last the parasol opens.
func _put_down(things: Array[Node3D]) -> void:
	var parasol := things[-1]
	for k in things.size():
		var thing := things[k]
		var whole := thing.scale
		thing.scale = Vector3.ONE * 0.01
		var tween := create_tween()
		tween.tween_interval(_s.cafe_step * k)
		tween.tween_callback(Sfx.play.bind(get_tree(), thing.global_position, _sound_of(k, things.size())))
		tween.tween_property(thing, ^"scale", whole, _s.pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shade := parasol.get_node(^"Shade") as Node3D
	shade.scale = Vector3(0.12, 2.2, 0.12)
	var opens := create_tween()
	opens.tween_interval(_s.cafe_step * (things.size() - 1) + _s.pop)
	opens.tween_property(shade, ^"scale", Vector3.ONE, _s.pop * 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A table and its two chairs, and so on; then the board and the parasol.
func _sound_of(k: int, count: int) -> StringName:
	if k == count - 1:
		return &"parasol"
	return &"cafe_table" if k % 3 == 0 else &"cafe_chair"


## Guest `n` comes out of the door and sits down on `seat`.
func _seat(cafe: Node3D, n: int, seat: Transform3D, at_once: bool, later: float) -> void:
	var guest := BatchedMesh.new()
	guest.mesh = SharedMeshes.capsule(BODY.x, BODY.y)
	guest.material_override = CafeModels.paint(_s.guest_color(n))
	var sits := seat.origin + Vector3.UP * (BODY.y / 2.0 - _s.guest_sinks)
	guest.position = sits
	cafe.add_child(guest)
	if at_once:
		return
	var from := Vector3(signf(seat.origin.x) * 0.0 - _room().x, BODY.y / 2.0, _s.cafe_out - 0.4)
	var seconds := from.distance_to(sits) / _s.guest_speed
	guest.scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_interval(later)
	tween.tween_property(guest, ^"scale", Vector3.ONE, 0.2)
	tween.tween_method(func(share: float) -> void:
		var at := from.lerp(sits, share)
		at.y = lerpf(from.y, sits.y, smoothstep(0.9, 1.0, share)) + absf(sin(share * seconds * PI * 2.0)) * HOPS * (1.0 - share)
		guest.position = at, 0.0, 1.0, seconds)
	tween.tween_callback(func() -> void: Sfx.play(get_tree(), guest.global_position, &"cup"))


## A board with two feet that says what there is.
func _board() -> Node3D:
	var out := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var leaf := MeshInstance3D.new()
		leaf.mesh = SharedMeshes.box(Vector3(0.95, 1.35, 0.06))
		leaf.material_override = CafeModels.paint(_s.iron)
		leaf.position = Vector3(0.0, 0.66, side * 0.2)
		leaf.rotation.x = -side * 0.28
		out.add_child(leaf)
		var words := Label3D.new()
		words.text = _s.board_words
		words.font = _s.board_font
		words.font_size = 64
		words.outline_size = 0
		words.pixel_size = 0.82 / _s.board_font.get_string_size(_s.board_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 64).x
		words.position = Vector3(0.0, 0.15, side * 0.04)
		words.rotation.y = 0.0 if side > 0.0 else PI
		leaf.add_child(words)
	return out
