class_name HouseArrival
extends Node
## The first seconds in a new district: the house comes round the corner on the hands of its people, is set down a
## little crooked, leaned on until it stands straight, and they all go in. Nothing is on the desk meanwhile, and the city isn't filed.
## A click skips it.

const S: AlongSettings = preload("res://data/along.tres")
const Sfx := preload("res://scripts/sfx.gd")

@export var districts: Districts
@export var along: Along
@export var rig: GodCamera
@export var screens: StageScreens
@export var desk: CanvasLayer

var _is_on := false
var _carriers: Carriers
var _show: Tween


func is_on() -> bool:
	return _is_on


## A new city that something came along to. Headless it all stands there at once.
func begin() -> void:
	if DisplayServer.get_name() == "headless" or districts.carried < 0:
		along.arrive()
		return
	_is_on = true
	desk.visible = false
	_carriers = Carriers.new(districts)
	districts.city.add_child(_carriers)
	_carriers.take(districts.carried, Carried.now().how, Carriers.Trip.COMES)
	var far := _carriers.to_street() + S.comes_from
	_carriers.gone = far
	_carriers.up = 1.0
	while screens.is_open() or get_tree().root.get_children().any(func(n: Node) -> bool: return n is LoadingScreen):
		await get_tree().process_frame
	if not _is_on:
		return
	rig.face_at(_carriers.lot(), BuildingBox.size_of(districts.buildings[districts.carried]), S.coming_away, S.asides, S.pitches_coming)
	_show = create_tween()
	_show.tween_interval(S.starts_after)
	_show.tween_property(_carriers, ^"gone", 0.0, far / S.speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_show.parallel().tween_property(_carriers, ^"crooked", 1.0, far / S.speed).set_ease(Tween.EASE_IN)
	_show.tween_property(_carriers, ^"up", 0.0, S.lets_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_show.tween_callback(func() -> void:
		Sfx.play(get_tree(), _carriers.stands(), &"room_placed")
		_carriers.leaning = true)
	_show.tween_interval(S.waits)
	_show.tween_property(_carriers, ^"crooked", 0.0, S.straightens).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_show.tween_callback(func() -> void:
		_carriers.leaning = false
		Voice.say_as(self, &"secretary", S.no_house if Carried.now().is_stray() else S.insisted)
		_carriers.go_in(S.goes_in))
	_show.tween_interval(S.goes_in)
	_show.tween_callback(end)


func _input(event: InputEvent) -> void:
	if _show and _is_on and event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		end()


## It stands, and the desk comes.
func end() -> void:
	if not _is_on:
		return
	_is_on = false
	if _show:
		_show.kill()
	_carriers.leave()
	_carriers.queue_free()
	desk.visible = true
	along.arrive()
