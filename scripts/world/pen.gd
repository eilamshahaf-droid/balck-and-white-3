class_name Pen
extends Node
## The pen the player may leave in the petitions of the second district (`StageProfile.pen`), once they signed a few
## names by hand: from then on the Secretary signs for the next neighbour whenever the papers have been full for a
## while. It costs what it costs by hand. Below full nobody touches the papers, so whatever the player saves for
## stays theirs; nor is anything signed while they stand before a sealed floor that papers would open. The last name
## of a block that has to be asked for is never the pen's, nor any where the Fixer carries out an order. While the pen
## lies there nobody signs ahead of the pull. The petition (Petition) shows it and has its buttons.

## It signed for house `index` by itself.
signal signed(index: int)

const S: PullSettings = preload("res://data/pull.tres")

@export var pull: Pull
@export var faith: Faith
@export var districts: Districts
@export var breaches: Breaches
@export var economy: Economy
@export var seals: Seals
@export var editor: RoomEditor

## It lies in the petitions.
var is_left := false:
	set(value):
		is_left = value
		pull.is_ahead_open = not value
		_full_for = 0.0
## The Secretary said what they do with it.
var is_known := false

var _by_hand := 0      # names the player signed
var _full_for := 0.0   # seconds the papers have been full
var _writes := false   # it is the pen that signs


func _ready() -> void:
	pull.form_paid.connect(func(_block: int) -> void: _by_hand += int(not _writes))
	set_physics_process(StageProfile.now().pen)


func _physics_process(delta: float) -> void:
	if not is_left:
		return
	_full_for = _full_for + delta if economy.in_city and faith.belief_pool >= Economy.S.paperwork_cap - 0.5 else 0.0
	if _full_for < S.pen_waits or _is_before_seal():
		return
	var block := next_block()
	if block >= 0:
		_writes = true
		var index := pull.next_building(block)
		if pull.fill_form(block):
			signed.emit(index)
		_writes = false
		_full_for = 0.0


## May the player leave it in the petition.
func is_offered() -> bool:
	return StageProfile.now().pen and not is_left and _by_hand >= S.pen_after


## Does it sign in `block`; the last name that is asked for is the player's.
func signs_in(block: int) -> bool:
	return is_left and not pull.asks_last(block)


## Is the Fixer busy at the office of `block`: a name now might take his work from him.
func waits_for_fixer(block: int) -> bool:
	return breaches.doing_at(districts.buildings[districts.office_of(block)]) != null


## Seconds until it signs, as things are.
func signs_in_seconds() -> float:
	return maxf(S.pen_waits - _full_for, 0.0)


## Where it would sign now: of the blocks the homes pull at the one nearer its end; -1 for nowhere.
func next_block() -> int:
	var best := -1
	for block in pull.targets:
		if signs_in(block) and not waits_for_fixer(block) and pull.why_not_form(block) == "" \
				and (best < 0 or pull.won_share(block) > pull.won_share(best)):
			best = block
	return best


## Does the player look at a house whose sealed floor papers would open.
func _is_before_seal() -> bool:
	return editor.visible and seals.on.keys().any(func(index: int) -> bool: return editor.is_in(districts.buildings[index]))


func to_save() -> Dictionary:
	return {"left": is_left, "known": is_known, "by_hand": _by_hand}


## Back to a saved city, after Pull.
func from_save(saved: Dictionary) -> void:
	is_left = saved.get("left", false)
	is_known = saved.get("known", false)
	_by_hand = saved.get("by_hand", 0)
