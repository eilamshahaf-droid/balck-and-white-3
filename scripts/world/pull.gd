class_name Pull
extends Node
## Winning a block over without taking it: every full home adds points, and all of them
## are aimed at a closed block the player chose, next to yours or to a free one, and once a few
## blocks are settled at two (`targets`), which share them (`share_of`). Its
## buildings come over one at a time, the nearest to your headquarters first and the office
## last, each asking for more points than the one before; for paperwork the god fills in the
## form for the next one, and it comes at once (`fill_form`). Nobody dares while an inspector
## is looking around at a building of yours. With the papers full the form of one whom the pull doesn't reach yet
## can be paid ahead (`sign_ahead`): that house signs the moment it does. When all have come the block is free. The Fixer
## may be at work on the same block meanwhile: whichever way is done first wins it, and every part
## of his bar has one more house sign at once. Where half of a block waits for its wish (Wishes)
## the pull goes to the other block; once that is true they sign one soon after another.
## Where an order the player paid for was done, the last name waits until they say whether it may be
## written or the block is to be taken (`waits_last`, LastName): nobody loses a block to themselves.

## The blocks the homes pull at changed.
signal targets_changed
## Building `index` signed because the Fixer filled the `part`-th part of its office's bar.
signal heard_a_word(index: int, part: int)
## The form for a house of `block` is paid.
signal form_paid(block: int)
## The last house of the district is ready to join, but the player is in a house: it waits till they come out.
signal last_waits

const OFFICE_LAST := 1e30   # "how far" the office is
const S: PullSettings = preload("res://data/pull.tres")
const UI: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var economy: Economy
@export var inspectors: Inspectors
@export var faith: Faith
@export var plots: Plots
@export var wishes: Wishes
@export var breaches: Breaches

## The closed blocks the homes pull at, in the order they were chosen.
var targets: Array[int] = []
## Of those the one nearer its end that waits for nothing, or -1.
var target: int:
	get:
		var awake := _awake(targets)
		return _first_of(targets if awake.is_empty() else awake, economy.points)

## Can a name be paid before the pull is there; not while the pen signs (Pen).
var is_ahead_open := true

var _orders: Dictionary[int, Array] = {}   # target -> its buildings, the next one to join first
var _done: Dictionary[int, float] = {}   # building -> how far it has come over, 0..1
var _kept: Dictionary[int, float] = {}   # block -> what a building asked when the first one signed
var _answered: Dictionary[int, bool] = {}   # blocks whose last name may be written (a set)
var _form := -1   # the building whose form is being filled in; -1 for none
var _ahead := -1  # the building that signs as soon as the pull reaches it, paid for; -1 for none
var _timer := 0.0
var _has_knocked := false


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)
	breaches.part_filled.connect(sign_another)
	districts.building_joined.connect(_keep_price)
	districts.building_joined.connect(func(index: int) -> void:
		if index == _ahead:   # without its papers
			_give_back())


func _physics_process(delta: float) -> void:
	if _form >= 0:
		_go_on(_form, delta / S.form_seconds)
		return
	_timer -= delta
	if _timer > 0.0 or targets.is_empty():
		return
	_timer = S.tick
	if inspectors.is_watching():
		return
	if _ahead >= 0 and is_pulling(districts.block_of(_ahead)):
		if asks_last(districts.block_of(_ahead)):   # that is asked for by itself
			_give_back()
		else:
			_form = _ahead
			_ahead = -1
			return
	# Decided for both first: a house that joins changes what its block asks, and so the shares.
	var steps: Dictionary[int, float] = {}
	for block in targets:
		if is_pulling(block):
			steps[next_building(block)] = S.tick / join_seconds(block)
	for index in steps:
		_go_on(index, steps[index])


## Building `index` comes over by `share` more; when that is all of it, it joins.
func _go_on(index: int, share: float) -> void:
	_done[index] = minf(progress_of(index) + share, 1.0)
	if _done[index] < 1.0 or index != _form and waits_last(districts.block_of(index)):
		return
	if not economy.in_city and _is_last(index):
		if not _has_knocked:
			_has_knocked = true
			last_waits.emit()
		return
	_done.erase(index)
	if index == _form:
		_form = -1
	districts.join(index)


## One house of `block` is missing, and a Fixer's paid work there would be lost with its name.
func asks_last(block: int) -> bool:
	return not _answered.has(block) and districts.state_of(block) == Districts.State.CLOSED \
			and not districts.is_partly_yours(block) \
			and districts.block_members(block).size() - districts.joined_in(block) == 1 \
			and breaches.has_worked(districts.buildings[districts.office_of(block)])


## The last name of `block` is ready to be written and waits for the player's word.
func waits_last(block: int) -> bool:
	return targets.has(block) and asks_last(block) and progress_of(next_building(block)) >= 1.0


## The block whose last name waits, or -1.
func asking() -> int:
	for block in targets:
		if waits_last(block):
			return block
	return -1


## The last name of `block` may be written: the block is free.
func let_sign(block: int) -> bool:
	if not waits_last(block):
		return false
	_answered[block] = true
	if not inspectors.is_watching():   # else as soon as he has gone
		_go_on(next_building(block), 0.0)
	return true


## Is the district won once `index` joins.
func _is_last(index: int) -> bool:
	var block := districts.block_of(index)
	return districts.settled_count() + 1 == StageProfile.now().blocks_to_win \
			and districts.joined_in(block) + 1 == districts.block_members(block).size()


## How many blocks the homes can pull at at once.
func most() -> int:
	return 2 if districts.settled_count() >= S.two_from else 1


## Can one more block be chosen without another having to wait.
func can_choose() -> bool:
	return targets.size() < most()


## Points `block` has of `points` (what the homes give now), as one of those chosen, or if it
## were: with two, half each while that is enough for the next building of both, and otherwise
## all of it for the one nearer its end. A block that waits for its wish has none.
func share_of(block: int, points := economy.points) -> float:
	return 0.0 if wishes.holds_back(block) else share_once_true(block, points)


## The same once the wish of `block` is true.
func share_once_true(block: int, points := economy.points) -> float:
	if waits_last(block):
		return points
	var all := _awake(targets if targets.has(block) else _with(block), block)
	if all.size() < 2:
		return points
	if all.all(func(b: int) -> bool: return points / 2.0 >= needed_for(b)):
		return points / 2.0
	return points if _first_of(all, points) == block else 0.0


## Those of `blocks` that wait for nothing, a wish or the player's word, and `but`.
func _awake(blocks: Array[int], but := -1) -> Array[int]:
	var out: Array[int] = []
	for block in blocks:
		if block == but or not wishes.holds_back(block) and not waits_last(block):
			out.append(block)
	return out


## The one of `blocks` the pull goes to when it isn't enough for all: whose next building
## `points` can reach, and of two such the one with less still to come; -1 for no blocks.
func _first_of(blocks: Array[int], points: float) -> int:
	var best := -1
	for block in blocks:
		if best < 0:
			best = block
			continue
		var reached := points >= needed_for(block)
		if reached != (points >= needed_for(best)):
			best = block if reached else best
		elif won_share(block) > won_share(best):
			best = block
	return best


## Those chosen once `block` is one of them.
func _with(block: int) -> Array[int]:
	var out := targets.duplicate()
	out.erase(leaves_for(block))
	out.append(block)
	return out


## The one that waits when the homes turn to `block`: one that waits for its wish anyway, or the
## farther from its end; -1 for none.
func leaves_for(block: int) -> int:
	if targets.size() < most() or targets.has(block):
		return -1
	var least := targets[0]
	for other in targets:
		if wishes.holds_back(other) != wishes.holds_back(least):
			least = other if wishes.holds_back(other) else least
		elif won_share(other) < won_share(least):
			least = other
	return least


## Why the god can't fill in the next form of `block`; "" when he can.
func why_not_form(block := target) -> String:
	return "needs %d paperwork" % roundi(S.form_paperwork) if lacks_paper(block) else _why_not_sign(block)


## Only the paperwork is missing for it.
func lacks_paper(block := target) -> bool:
	return _why_not_sign(block) == "" and faith.belief_pool < S.form_paperwork


func _why_not_sign(block: int) -> String:
	if is_ahead(block):
		return "paid, joins at %d pull" % roundi(needed_for(block))
	if wishes.holds_back(block):
		return "they want %s" % wishes.says(block).wanted
	if waits_last(block):
		return "waits for your word"
	if not is_pulling(block):
		return "not enough pull yet"
	if inspectors.is_watching():
		return "an inspector is watching"
	if _form >= 0:
		return "signing already"
	return ""


## Fill in the form for the next building of `block`: it joins as soon as it is written.
func fill_form(block := target) -> bool:
	if not S.form_on or why_not_form(block) != "" or not faith.spend(S.form_paperwork, &"form"):
		return false
	if asks_last(block):
		_answered[block] = true
	_form = next_building(block)
	form_paid.emit(block)
	return true


## Can the form for the next building of `block` be paid before the pull reaches it: only where nothing else is the
## matter, and with papers nobody could keep more of, so that none are missed.
func can_sign_ahead(block := target) -> bool:
	return S.form_on and is_ahead_open and _ahead < 0 and _form < 0 and targets.has(block) and not is_pulling(block) and not asks_last(block) \
			and not wishes.holds_back(block) and faith.belief_pool >= Economy.S.paperwork_cap - 0.5


## Pay it: that building joins the moment there is pull enough. The papers come back when it joins without them or
## the homes turn away.
func sign_ahead(block := target) -> bool:
	if not can_sign_ahead(block) or not faith.spend(S.form_paperwork, &"form"):
		return false
	_ahead = next_building(block)
	form_paid.emit(block)
	return true


## Is the next building of `block` paid for, and waits for the pull.
func is_ahead(block := target) -> bool:
	return _ahead >= 0 and districts.block_of(_ahead) == block


func _give_back() -> void:
	_ahead = -1
	faith.give(S.form_paperwork)


## The glove is writing, in `block`.
func is_signing(block := target) -> bool:
	return _form >= 0 and districts.block_of(_form) == block


## Why `block` can't be won over now; "" when it can.
func why_not(block: int) -> String:
	match districts.state_of(block):
		Districts.State.FREE: return "free already"
		Districts.State.OPEN, Districts.State.TAKEN: return "already yours"
		Districts.State.LEFT: return "nobody runs it any more"
	if districts.is_partly_yours(block):
		return "only its office is missing: send the Fixer"
	return districts.why_not_yet(block)


## Aim the homes at `block` too, or instead of `leaves_for` it; the same again stops.
func aim(block: int) -> bool:
	if _form >= 0:
		_go_on(_form, 1.0)   # it is paid for
	if targets.has(block):
		_drop(block)
	elif why_not(block) != "":
		return false
	else:
		_set_targets(_with(block))
	return true


## The building of `block` that comes over next, or -1.
func next_building(block := target) -> int:
	for i: int in _orders.get(block, []):
		if not districts.is_joined(i):
			return i
	return -1


## The buildings of `block` in the order they come over.
func order_of(block: int) -> Array[int]:
	var from := districts.start_building().global_position
	var office := districts.office_of(block)
	var far := func(i: int) -> float:
		if i == districts.heard:   # it has what it wanted already
			return INF
		return OFFICE_LAST if i == office else districts.buildings[i].global_position.distance_squared_to(from)
	var out: Array[int] = []
	out.assign(districts.block_members(block))
	out.sort_custom(func(a: int, b: int) -> bool: return far.call(a) < far.call(b))
	return out


## Points a building asks now where nobody has signed and there is no lawn to win, with so many
## more blocks free than now.
func full_price(more_free := 0) -> float:
	return StageProfile.now().price + StageProfile.now().price_step * (districts.freed_count() + more_free)


## Points one building more of `block` asks now, or will ask with so many more blocks free. A
## petition that somebody has signed keeps its price.
func price(block := target, more_free := 0) -> float:
	var whole: float = _kept.get(block, full_price(more_free))
	return whole * S.plot_share if block >= 0 and districts.has_plot(block) else whole


## Points the last building of `block` asks: what the whole block takes.
func whole_price(block := target, more_free := 0) -> float:
	return price(block, more_free) * districts.block_members(block).size()


## The nearest price in `block` its pull hasn't reached, 0 when it is enough for all.
func next_price(block := target) -> float:
	var next := price(block) * maxi(floori(share_of(block) / price(block)) + 1, districts.joined_in(block) + 1)
	return next if next <= whole_price(block) else 0.0


## Points the next building of `block` asks.
func needed_for(block: int) -> float:
	return price(block) * (districts.joined_in(block) + 1)


## How much of `block` has come over, 0..1.
func won_share(block := target) -> float:
	if block < 0:
		return 0.0
	var next := next_building(block)
	return (districts.joined_in(block) + (progress_of(next) if next >= 0 else 0.0)) \
			/ districts.block_members(block).size()


## What the pull `block` has would bring in the end, 0..1.
func reached_share(block := target) -> float:
	return clampf(share_of(block) / whole_price(block), 0.0, 1.0) if block >= 0 else 0.0


## The pull at `block` against what its next building asks, in words: "20 of 40", and with
## enough of it "120, next 40" and a tick.
func words(block: int) -> String:
	if wishes.holds_back(block):
		return UI.pull_wish % wishes.says(block).wanted
	var share := share_of(block)
	return (UI.pull_short if share < needed_for(block) else UI.pull_enough_next) \
			% [roundi(share), roundi(needed_for(block))]


## What `block` asks now and, where nobody has signed yet, after the next one is won over, while one
## is being won; or that it stays so. "" when there is nothing to say.
func price_words(block: int) -> String:
	if targets.has(block) or targets.is_empty() and not _kept.has(block):
		return ""
	if _kept.has(block):
		return UI.price_stays % [roundi(whole_price(block)), districts.joined_in(block), districts.block_members(block).size(),
				roundi(whole_price(block))]
	return UI.price_ahead % [roundi(whole_price(block)), roundi(whole_price(block, 1))]


## Has `block` points enough for its next building.
func is_pulling(block := target) -> bool:
	return targets.has(block) and share_of(block) >= needed_for(block)


## Is somebody of `block` coming over right now, by themselves.
func is_joining(block: int) -> bool:
	return is_pulling(block) and not waits_last(block) and not is_signing(block)


## A share of what is left at building `index` is done at once.
func hurry(index: int, share: float) -> void:
	_done[index] = lerpf(progress_of(index), 1.0, share)


## `block` is one of two, and all of the pull is at the other one now.
func is_waiting(block: int) -> bool:
	return targets.has(block) and not wishes.holds_back(block) and share_of(block) == 0.0 and economy.points > 0.0


## How far building `index` has come over, 0..1.
func progress_of(index: int) -> float:
	return _done.get(index, 0.0)


## Seconds a building of `block` takes now.
func join_seconds(block := target) -> float:
	if wishes.is_glad(block):
		return wishes.settings.join_gap
	var share := share_of(block) / whole_price(block)
	var seconds := lerpf(S.seconds, S.fastest_seconds, clampf(share - 1.0, 0.0, 1.0)) / plots.haste()
	return seconds / S.enough_speed if share >= 1.0 else seconds


func _set_targets(blocks: Array[int]) -> void:
	targets = blocks
	_orders.clear()
	for block in blocks:
		_orders[block] = order_of(block)
	if _ahead >= 0 and not blocks.has(districts.block_of(_ahead)):
		_give_back()
	targets_changed.emit()


func _drop(block: int) -> void:
	var left := targets.duplicate()
	left.erase(block)
	_set_targets(left)


## Building `index` signed, the first of its block: what is agreed is agreed.
func _keep_price(index: int) -> void:
	var block := districts.block_of(index)
	if not _kept.has(block):
		_kept[block] = full_price()


func _on_block_changed(block: int, _state: Districts.State) -> void:
	_kept.erase(block)
	_answered.erase(block)
	for i in districts.block_members(block):
		_done.erase(i)
	if targets.has(block):
		if is_signing(block):
			_form = -1
		_drop(block)


## Somebody in the block of `office` heard of something there: one more house signs, whatever the others
## want. Not where they are yours and only the office is missing, nor the last one once he was paid. `part` of the Fixer's bar was full, or 0.
func sign_another(office: Node3D, part := 0) -> void:
	var block := districts.block_of(districts.index_of(office))
	if districts.is_partly_yours(block) or asks_last(block):
		return
	for index in order_of(block):
		if not districts.is_joined(index) and index != _form:
			heard_a_word.emit(index, part)
			_done.erase(index)
			districts.join(index)
			return


## How many houses would sign there for the rest of the Fixer's bar: all but the last.
func would_sign(office: Node3D) -> int:
	var block := districts.block_of(districts.index_of(office))
	if districts.is_partly_yours(block):
		return 0
	return mini(breaches.wishes.settings.bar_parts - breaches.parts_full(office),
			districts.block_members(block).size() - districts.joined_in(block) - 1)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"targets": targets, "done": _done, "form": _form, "kept": _kept, "answered": _answered.keys(), "ahead": _ahead}


## Back to a saved city: after Districts, whose blocks would call the pull off.
func from_save(saved: Dictionary) -> void:
	var blocks: Array[int] = []
	if saved.has("targets"):
		blocks.assign(saved.targets)
	elif saved.target >= 0:   # filed before there could be two
		blocks.append(saved.target)
	_set_targets(blocks)
	_done.assign(saved.done)
	if saved.has("kept"):   # else what today's price is, for a city filed before that
		_kept.assign(saved.kept)
	for block: int in saved.get("answered", []):
		_answered[block] = true
	_ahead = saved.get("ahead", -1)
	_form = -1
	if saved.get("form") is int:
		_form = saved.form
	elif saved.get("form", false):
		_form = next_building()
