class_name RoofPosts
extends Node
## All that hangs over the roof of a house hangs on one post: the most urgent on top, the others below, none
## over another. Whoever has something there says where it would hang alone (`at`) and, as it is drawn, where it does
## (`begin`, `hang`); with others at the same house it goes onto the post. A board the hand is near stands still, and a click
## on the place one has only just left still means it (`left_at`; for a man's sign the hand is wide enough itself). The
## pins of two offices never touch: the one behind makes way.

## From the lowest board to the top one.
enum Rank { RING, WANTS, HOLDS, WISH, JOINS, KEY, CLERK, MAN }

const S: UiSettings = preload("res://data/ui.tres")
## What hangs on City Hall's offices to be clicked.
const PINS: Array[Rank] = [Rank.HOLDS, Rank.WISH, Rank.KEY]

## Where a board was until a moment ago.
class Trace:
	var house: Node3D
	var place: Rect2
	var left := 0.0

var frame: DeskFrame

var _hung: Dictionary[Node3D, Dictionary] = {}   # house -> Rank -> its Rect2
var _before: Dictionary[int, Dictionary] = {}    # Rank -> house -> its Rect2 in the round before
var _seen: Dictionary[int, Transform3D] = {}     # Rank -> the camera at that round
var _kept: Dictionary[Node3D, Dictionary] = {}   # house -> Rank -> whether it was folded
var _traces: Array[Trace] = []
var _sizes := 0   # a sum of who hangs where, to know when that changes


func _process(delta: float) -> void:
	for k in range(_traces.size() - 1, -1, -1):
		_traces[k].left -= delta
		if _traces[k].left <= 0.0:
			_traces.remove_at(k)
	var sizes := 0
	for house in _hung:
		if _hung[house].size() > 1:
			for rank: Rank in _hung[house]:
				sizes += hash([house, rank, (_hung[house][rank] as Rect2).size])
	if sizes != _sizes:
		_sizes = sizes
		frame.turned.emit()   # the others at that house move up or down


## Those of `rank` are about to be drawn, all of them.
func begin(rank: Rank) -> void:
	_before[rank] = {}
	for house in _hung.keys():
		if _hung[house].has(rank):
			_before[rank][house] = _hung[house][rank]
			_hung[house].erase(rank)
			if _hung[house].is_empty():
				_hung.erase(house)


## The board of `rank` at `house` is drawn at `place`.
func hang(house: Node3D, rank: Rank, place: Rect2) -> void:
	if not _hung.has(house):
		_hung[house] = {}
	_hung[house][rank] = place
	var camera := _camera()
	var was: Rect2 = _before.get(rank, {}).get(house, Rect2())
	if rank != Rank.MAN and was.has_area() and not was.is_equal_approx(place) and _seen.get(rank) == camera:
		var trace := Trace.new()
		trace.house = house
		trace.place = was
		trace.left = S.post_trace
		_traces.append(trace)
	_seen[rank] = camera


## Where the board of `rank` at `house` hangs that would be at `alone` if it were the only one there.
func at(house: Node3D, rank: Rank, alone: Rect2, roof: Vector2) -> Rect2:
	var hung: Dictionary = _hung.get(house, {})
	if hung.has(rank) and _seen.get(rank) == _camera() and _is_near(hung[rank]) and (hung[rank] as Rect2).size.is_equal_approx(alone.size):
		return hung[rank]
	if not shares(house, rank):
		return _off_others(house, alone) if PINS.has(rank) else alone
	var sizes: Dictionary[int, Vector2] = {rank: alone.size}
	var room := alone.size
	for other: Rank in hung:
		if other != rank:
			sizes[other] = (hung[other] as Rect2).size
			room = Vector2(maxf(room.x, sizes[other].x), room.y + sizes[other].y + S.post_gap)
	var post := _kept_in(Rect2(roof - Vector2(room.x / 2.0, S.pin_string + room.y), room))
	if PINS.has(rank):
		post = _off_others(house, post)
	var foot := post.end.y
	for other: Rank in Rank.values():
		if other == rank:
			break
		if sizes.has(other):
			foot -= sizes[other].y + S.post_gap
	return Rect2(Vector2(post.get_center().x - alone.size.x / 2.0, foot - alone.size.y), alone.size)


## `post` at `house` moved the shortest way off the pins of offices nearer to the camera.
func _off_others(house: Node3D, post: Rect2) -> Rect2:
	var eye := _camera().origin
	var far := house.global_position.distance_squared_to(eye)
	var others: Array[Rect2] = []
	for rank in PINS:
		var before: Dictionary = _before.get(rank, {})
		for other: Node3D in _hung.keys() + before.keys():
			if other != house and other.global_position.distance_squared_to(eye) < far:
				var pin: Rect2 = _hung.get(other, {}).get(rank, before.get(other, Rect2()))
				if pin.has_area():
					others.append(pin.grow(S.post_apart))
	if not _is_on(post, others):
		return post
	var best := post
	var least := INF
	for pin in others:
		for corner: Vector2 in [Vector2(post.position.x, pin.position.y - post.size.y), Vector2(pin.position.x - post.size.x, post.position.y),
				Vector2(pin.end.x, post.position.y)]:
			var there := Rect2(corner, post.size)
			var way := corner.distance_squared_to(post.position)
			if way < least and there.position.y >= frame.top_over(there) and not _is_on(there, others):
				least = way
				best = there
	return best


static func _is_on(r: Rect2, others: Array[Rect2]) -> bool:
	return others.any(func(other: Rect2) -> bool: return other.intersects(r))


## The office with a pin at `there`, or null.
func office_at(there: Vector2) -> Node3D:
	for house in _hung:
		for rank in PINS:
			if (_hung[house].get(rank, Rect2()) as Rect2).has_point(there):
				return house
	return null


## The board of `house` at `there`, or an empty one.
func board_at(house: Node3D, there: Vector2) -> Rect2:
	for board: Rect2 in _hung.get(house, {}).values():
		if board.has_point(there):
			return board
	return Rect2()


## The top one of the pins of office `house`.
func pin_of(house: Node3D) -> Rect2:
	for rank: Rank in [Rank.KEY, Rank.WISH, Rank.HOLDS]:
		if _hung.get(house, {}).has(rank):
			return _hung[house][rank]
	return Rect2()


## Does anything else hang at `house`.
func shares(house: Node3D, rank: Rank) -> bool:
	var hung: Dictionary = _hung.get(house, {})
	return hung.size() > int(hung.has(rank))


## Where the stick of the board of `rank` at `house` ends: at the next one below, or on the `roof`.
func foot_of(house: Node3D, rank: Rank, roof: Vector2) -> Vector2:
	var hung: Dictionary = _hung.get(house, {})
	for other: int in range(rank - 1, -1, -1):
		if hung.has(other):
			var below: Rect2 = hung[other]
			return Vector2(below.get_center().x, below.position.y)
	return roof


## Is it folded: `now`, or as it was while the hand is near it.
func stays(house: Node3D, rank: Rank, now: bool) -> bool:
	if not _kept.has(house):
		_kept[house] = {}
	var hung: Dictionary = _hung.get(house, {})
	if not (_kept[house].has(rank) and hung.has(rank) and _is_near(hung[rank])):
		_kept[house][rank] = now
	return _kept[house][rank]


## The house whose board was at `there` a moment ago, or null.
func left_at(there: Vector2) -> Node3D:
	for trace in _traces:
		if trace.place.has_point(there) and is_instance_valid(trace.house):
			return trace.house
	return null


## Does `r` lie on a board of any house.
func is_on_one(r: Rect2) -> bool:
	return _hung.values().any(func(boards: Dictionary) -> bool:
		return boards.values().any(func(board: Rect2) -> bool: return board.intersects(r)))


## Board `r` of something that stands in the street, lifted over the boards on roofs it would lie on.
func clear(r: Rect2) -> Rect2:
	for house in _hung:
		for rank: Rank in _hung[house]:
			var board: Rect2 = _hung[house][rank]
			if board.intersects(r):
				r.position.y = board.position.y - S.post_gap * 2.0 - r.size.y
	return r


func _is_near(board: Rect2) -> bool:
	return board.grow(S.post_near).has_point(frame.outline.get_local_mouse_position())


func _camera() -> Transform3D:
	return frame.outline.camera.global_transform


## The whole post inside the screen, off the petition and off the house that joins next.
func _kept_in(post: Rect2) -> Rect2:
	post.position.y = maxf(post.position.y, frame.top_over(post))
	if frame.petition.visible and post.intersects(frame.petition.get_rect()):
		var paper := frame.petition.get_rect()
		post.position.x = paper.end.x + S.frame_gap if post.get_center().x > paper.get_center().x \
				else paper.position.x - S.frame_gap - post.size.x
	var furthest := frame.forms.clear_to(post.position.y, post.end.y) - S.frame_edge - post.size.x
	post.position.x = clampf(post.position.x, S.frame_edge, maxf(S.frame_edge, furthest))
	return frame.outline.off(post)
