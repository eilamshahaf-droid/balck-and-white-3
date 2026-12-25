class_name EdictShow
extends Node3D
## Puts the god's decrees (Edicts) on the streets: one thing after another hops up, from the corner of the office round
## the block, and then the Secretary says something about it. The same decree again makes it bigger in every block that has it.
## Under the hand a card shows its ghost first (`offer`).

## The things of a decree stand up now, and the Secretary has had a word about them in so many seconds.
signal begun(seconds: float)

const Sfx := preload("res://scripts/sfx.gd")
const Pigeon := preload("res://scripts/pigeon.gd")
const GIANT := &"statue_giant"   # what is heard when it lands
## What stands there for each decree the first, the second and the third time: the parts of it.
const PARTS := {
	Edicts.Edict.STATUE: [[1], [2], [2, 3]],
	Edicts.Edict.STAMP: [[1], [1, 2], [1, 2, 3]],
	Edicts.Edict.QUEUE: [[1], [2], [3]],
}

@export var edicts: Edicts
@export var inspectors: Inspectors
@export var population: Population
@export var rig: GodCamera

var _s: EdictSettings
var _grounds: Dictionary[int, BlockGround] = {}
var _stands := {}                  # block -> part -> Array[Node3D]
var _ghosts: Array[Node3D] = []
var _sights: Dictionary[int, Sight] = {}
var _pointing: Array[Node3D] = []  # the hands that follow whoever looks
var _eye := Vector3.ZERO
var _still := 0.0                  # seconds the camera has been
var _marked: Dictionary[Node3D, Array] = {}   # building -> the stamps on its wall
var _wears_gold := false           # taxis and inspectors do


func _ready() -> void:
	_s = edicts.settings
	edicts.issued.connect(_on_issued)
	inspectors.sent.connect(func(inspector: Inspector, _from: Node3D) -> void:
		if _wears_gold:
			_stamp_coat(inspector))
	rig.glass.seen_through.connect(func(building: Node3D, on: bool) -> void:
		for mark: Node3D in _marked.get(building, []):
			mark.visible = not on)
	set_process(false)


## A ghost at `at`, for its model and shader to be there before they are needed (WarmUp).
func warm_up(at: Vector3) -> Node3D:
	var one := EdictThing.statue(_s, 0, EdictThing.How.GHOST)
	one.position = at
	return one


## The ghost of what `edict` would do in `block`.
func offer(block: int, edict: Edicts.Edict) -> void:
	offer_none()
	var level := mini(edicts.level(edict) + 1, Edicts.LEVELS)
	for part: int in PARTS[edict][level - 1]:
		_ghosts.append_array(_build(block, edict, part, true))


func offer_none() -> void:
	for ghost in _ghosts:
		ghost.queue_free()
	_ghosts.clear()


## Where the player looks at `block`'s decree from.
func sight_of(block: int, edict: Edicts.Edict) -> Sight:
	var ground := _ground(block)
	var spots: Array[Vector3] = []
	var level := mini(edicts.level(edict) + int(edicts.edict_of(block) < 0), Edicts.LEVELS)
	match edict:
		Edicts.Edict.STATUE:
			var at := _tall_place(block) if level == Edicts.LEVELS else _corners(block)[0]
			for share: float in [0.3, 0.6, 0.9]:
				spots.append(at + Vector3.UP * _s.statue_high[level - 1] * share)
		Edicts.Edict.STAMP:
			var first := BuildingBox.door_of(ground.house)
			for house in _houses(block):
				if first.distance_to(BuildingBox.door_of(house)) < _s.look_doors:
					spots.append(BuildingBox.door_of(house) + Vector3.UP * _s.stamp_up)
		Edicts.Edict.QUEUE:
			for k in 5:
				spots.append(ground.place(ground.door + _s.queue_begins + k * _s.queue_step * (level + 1.0)).origin + Vector3.UP)
	var middle := Vector3.ZERO
	for spot in spots:
		middle += spot / spots.size()
	middle.y = 0.0
	var sight := Sight.new(middle, spots, -ground.house.global_basis.z, _s.away(edict, level), _s.look_pitches)
	sight.caption = _s.caption(edict)
	add_child(sight)
	return sight


## Where the largest of them is, the newest of those; null for none.
func best_sight() -> Sight:
	var best := -1
	for block in _sights:
		if best < 0 or edicts.level(edicts.edict_of(block)) >= edicts.level(edicts.edict_of(best)):
			best = block
	return _sights[best] if best >= 0 else null


func _on_issued(block: int, edict: Edicts.Edict, at_once: bool) -> void:
	offer_none()
	var level := edicts.level(edict)
	var new_ones: Array[Node3D] = []
	for other in edicts.blocks_with(edict):
		var things: Dictionary = _stands.get_or_add(other, {})
		for part: int in things.keys():
			if not part in PARTS[edict][level - 1]:
				_take_down(things[part])
				things.erase(part)
		for part: int in PARTS[edict][level - 1]:
			if not things.has(part):
				things[part] = _build(other, edict, part, false)
				if other == block:
					new_ones.append_array(things[part])
				elif not at_once:
					_hop(things[part], _s.seconds / maxf((things[part] as Array).size(), 1.0), [])
	if edict == Edicts.Edict.STAMP and level == Edicts.LEVELS and not _wears_gold:
		_stamp_everybody()
	if _sights.has(block):
		_sights[block].queue_free()
		_sights.erase(block)   # the newest comes last
	_sights[block] = sight_of(block, edict)
	if at_once:
		return
	var gap := _s.seconds / maxf(new_ones.size(), 1.0)
	_hop(new_ones, gap, _sounds_of(edict, level, new_ones.size()))
	var is_giant := edict == Edicts.Edict.STATUE and level == Edicts.LEVELS
	if is_giant:
		_let_land(new_ones[-1].get_node(^"Top"), _s.seconds - gap + _s.hop_seconds * 0.7 + _s.bird_lands)
	var words := _s.line(edict, edicts.blocks_with(edict).size())
	var speaks_in := _s.seconds + _s.hop_seconds + (_s.bird_lands + _s.bird_flies if is_giant else 0.0)
	begun.emit(speaks_in + (_s.word_seconds if words != "" else 0.0))
	if words != "":
		var tween := create_tween()
		tween.tween_interval(speaks_in)
		tween.tween_callback(func() -> void: Voice.say_about(population.priest.body, words, _sights[block]))


func _take_down(things: Array) -> void:
	for thing: Node3D in things:
		for building in _marked:
			_marked[building].erase(thing)
		if thing.has_node(^"Hand"):
			_pointing.erase(thing.get_node(^"Hand"))
		thing.queue_free()
	set_process(not _pointing.is_empty())


## What is heard as each of `count` things of a decree lands, only where the player chose it: thirty statues at once are noise.
## Of many alike every few are heard.
func _sounds_of(edict: Edicts.Edict, level: int, count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.resize(count)
	var every := maxi(ceili(count / 12.0), 1)
	for k in count:
		match edict:
			Edicts.Edict.STATUE:
				out[k] = StringName("statue_%d" % (k % 4 + 1))
			Edicts.Edict.STAMP:
				out[k] = &"gold_stamp" if k % every == 0 else &""
			Edicts.Edict.QUEUE:
				out[k] = &"queue_line" if k == 0 else &"queue_post" if level > 1 and k % every == 0 else &""
	if level == Edicts.LEVELS and edict != Edicts.Edict.STAMP:
		out[-1] = GIANT if edict == Edicts.Edict.STATUE else &"queue_round"
	return out


## One after another, `gap` seconds apart, they hop up out of the pavement, and are heard as they land.
func _hop(things: Array, gap: float, sounds: Array[StringName]) -> void:
	for k in things.size():
		var thing: Node3D = things[k]
		var whole := thing.scale
		thing.scale = Vector3.ONE * 0.01
		var tween := thing.create_tween()
		tween.tween_interval(gap * k)
		tween.tween_property(thing, ^"scale", whole * Vector3(0.9, _s.hop, 0.9), _s.hop_seconds * 0.3)
		tween.tween_property(thing, ^"scale", whole * Vector3(1.08, 0.9, 1.08), _s.hop_seconds * 0.4)
		if k < sounds.size() and sounds[k] != &"":
			tween.tween_callback(Sfx.ui.bind(get_tree(), sounds[k]) if sounds[k] == GIANT
					else Sfx.play.bind(get_tree(), thing.global_position, sounds[k]))   # its fanfare is for all to hear
		tween.tween_property(thing, ^"scale", whole, _s.hop_seconds * 0.3)


# --- The parts ---

func _build(block: int, edict: Edicts.Edict, part: int, ghost: bool) -> Array[Node3D]:
	match edict:
		Edicts.Edict.STATUE: return _statues(block, part, ghost)
		Edicts.Edict.STAMP: return _stamps(block, part, ghost)
	return _queue(block, part, ghost)


## One at the corner by the office; one at every corner, of which one points at whoever looks; one as tall as the houses.
func _statues(block: int, part: int, ghost: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var places := _corners(block)
	if part == 1:
		places = places.slice(0, 1)
	elif part == 3:
		places = [_tall_place(block)]
	for k in places.size():
		var at_you := part == 2 and k == mini(1, places.size() - 1)
		var statue := EdictThing.statue(_s, part - 1, _how(ghost), at_you)
		_stand(statue, places[k], -_ground(block).house.global_basis.z)
		out.append(statue)
		if ghost:
			continue
		if at_you:
			_pointing.append(statue.get_node(^"Hand"))
			set_process(true)
		if part == 3:
			_sit_on(statue)
	return out


## Over the doors; on the doors; before them.
func _stamps(block: int, part: int, ghost: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for house in _houses(block):
		var front := -house.global_basis.z
		var door := (house.get_meta(&"door") as Door).global_transform * (Vector3.RIGHT * Door.SIZE.x / 2.0)
		match part:
			1:
				var stamp := EdictThing.stamp(_s, _s.stamp_office if house == _ground(block).office else _s.stamp_house, _how(ghost, true), true)
				_stand(stamp, door + front * _s.stamp_out + Vector3.UP * _s.stamp_up, front)
				out.append(stamp)
				if not ghost:
					_marked.get_or_add(house, []).append(stamp)
			2:
				var small := EdictThing.stamp(_s, _s.stamp_door, _how(ghost))
				_stand(small, door + front * 0.16 + Vector3.UP * 1.45, front)
				out.append(small)
			3:
				var flat := EdictThing.stamp(_s, _s.stamp_ground, _how(ghost))
				_stand(flat, door + front * (BuildingBox.PAVEMENT + 0.4) + Vector3.UP * EdictThing.LIFT, front)
				flat.rotate_object_local(Vector3.RIGHT, PI / 2.0)
				out.append(flat)
	return out


## A line with a sign at its end, first along the office, then roped and round the corner, then all the way round the block.
func _queue(block: int, part: int, ghost: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var ground := _ground(block)
	var ring := part == 3
	var from := ground.door if ring else ground.door + _s.queue_begins
	var to := from + (ground.length if ring else minf(_s.queue_long[part - 1], ground.length - _s.queue_begins * 2.0))
	var stops := PackedFloat32Array([from])
	var bends := ground.bends(from, to)
	for bend in bends + PackedFloat32Array([to]):
		var steps := maxi(roundi((bend - stops[-1]) / _s.queue_step), 1)
		var begin := stops[-1]
		for k in steps:
			stops.append(lerpf(begin, bend, (k + 1.0) / steps))
	for k in stops.size() - 1:
		var a := ground.place(stops[k] + 0.01)
		if ground.is_on_lawn(Vector2(a.origin.x, a.origin.z), 0.0):
			continue
		var middle := ground.place((stops[k] + stops[k + 1]) / 2.0)
		var is_clear := part > 1 and not bends.has(stops[k + 1]) and _is_clear(ground, a.origin) \
				and _is_clear(ground, ground.place(stops[k + 1] - 0.01).origin)
		var piece := EdictThing.queue_piece(_s, stops[k + 1] - stops[k], part > 1 and _is_clear(ground, a.origin), is_clear, _how(ghost))
		add_child(piece)
		piece.global_transform = middle
		out.append(piece)
	var sign_at := ground.place(to - (_s.queue_step if ring else 0.0))
	var board := EdictThing.queue_sign(_s, _how(ghost))
	add_child(board)
	board.global_transform = sign_at.translated_local(Vector3(0.0, 0.0, 0.5))
	out.append(board)
	if ghost:
		return out
	var places: Array[Transform3D] = []
	var along := from + _s.queue_person * 0.5
	while along < to - _s.queue_person * 0.5:
		var there := ground.place(along)
		if _is_clear(ground, there.origin):
			places.append(there)
		along += _s.queue_person
	if places.size() > 1:
		var people := QueuePeople.new(_s)
		add_child(people)
		people.stand(places, Transform3D(Basis(), ground.place(ground.door).origin), ring)
		out.append(people)
	return out


func _is_clear(ground: BlockGround, at: Vector3) -> bool:
	return ground.has_room(Vector2(at.x, at.z), 0.5, _s.queue_free)


# --- Where ---

func _ground(block: int) -> BlockGround:
	if not _grounds.has(block):
		_grounds[block] = BlockGround.new(edicts.districts, block, _s.out)
	return _grounds[block]


## The houses of `block`, the one its way begins at first.
func _houses(block: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var first := _ground(block).house.global_position
	for index in edicts.districts.block_members(block):
		out.append(edicts.districts.buildings[index])
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(first) < b.global_position.distance_squared_to(first))
	return out


func _corners(block: int) -> Array[Vector3]:
	return _ground(block).corners(_s.statue_foot[1], _s.statue_apart).slice(0, _s.statues_most)


func _tall_place(block: int) -> Vector3:
	return _ground(block).tall_place(_s.statue_foot[2])


static func _how(ghost: bool, may_hide := false) -> EdictThing.How:
	return EdictThing.How.GHOST if ghost else EdictThing.How.ALONE if may_hide else EdictThing.How.TOGETHER


func _stand(thing: Node3D, at: Vector3, front: Vector3) -> void:
	add_child(thing)
	thing.global_transform = Transform3D(Basis.looking_at(front), at)


# --- The jokes ---

## Birds sit on it, and stay whatever the hand does.
func _sit_on(statue: Node3D) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.5, 0.52, 0.58)
	for k in _s.pigeons:
		var perch := Node3D.new()
		statue.add_child(perch)
		if k == 0:
			perch.name = "Top"
		var turn := TAU * k / _s.pigeons + 0.4
		perch.position = _s.bird_top if k == 0 \
				else Vector3(cos(turn) * _s.bird_ring.x, _s.bird_ring.y, sin(turn) * _s.bird_ring.x)
		var bird: Area3D = Pigeon.new()
		bird.collision_layer = 0
		bird.collision_mask = 0
		bird.city = edicts.districts.city
		bird.build(paint)
		bird.remove_from_group(&"wind_reactive")
		bird.rotation.y = turn
		perch.add_child(bird)
		perch.scale = Vector3.ONE * 1.6


## The bird on its head comes only once the fanfare is over: it is in `later` seconds that it sits.
func _let_land(perch: Node3D, later: float) -> void:
	var sits := perch.position
	var whole := perch.scale
	perch.scale = Vector3.ONE * 0.01
	var tween := perch.create_tween()
	tween.tween_interval(maxf(later - _s.bird_flies, 0.0))
	tween.tween_property(perch, ^"scale", whole, 0.05)
	tween.tween_property(perch, ^"position", sits, _s.bird_flies).from(sits + _s.bird_from) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func _stamp_everybody() -> void:
	_wears_gold = true
	for taxi: Node in get_tree().get_nodes_in_group(&"god_grabbable"):
		if taxi is Taxi:
			var stamp := EdictThing.stamp(_s, _s.stamp_taxi)
			taxi.add_child(stamp)
			stamp.position = Vector3(0.0, (taxi as Taxi).high / 2.0 + 0.04, 0.0)
			stamp.rotation.x = PI / 2.0
	for inspector in inspectors.out:
		_stamp_coat(inspector)


func _stamp_coat(inspector: Inspector) -> void:
	var stamp := EdictThing.stamp(_s, _s.stamp_coat, EdictThing.How.ALONE)
	inspector.wear(stamp)
	stamp.position = Vector3(0.0, 1.2, -0.37)


## One finger follows whoever looks, once they stand still.
func _process(delta: float) -> void:
	var eye := rig.camera.global_position
	_still = 0.0 if eye.distance_squared_to(_eye) > 0.01 else _still + delta
	_eye = eye
	if _still < _s.points_waits:
		return
	for hand in _pointing:
		var way := hand.global_position.direction_to(eye)
		hand.global_rotation.y = lerp_angle(hand.global_rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-_s.points_after * delta))
