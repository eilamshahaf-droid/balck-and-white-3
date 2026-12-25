class_name Shrine
extends Node
## Faith, in candles. In a district with a GiftHouse somebody leaves you a house once the first block is
## won (ShrineHouse shows it): in it is a statue nobody could find an address for. Everybody whose home there is
## full lights a candle a minute, and for so many of them the statue's hand opens with a yawn in it (Yawns).

signal changed
## The house stands there for the first time.
signal came
## The first candle was lit.
signal lit

const S: ShrineSettings = preload("res://data/shrine.tres")

@export var districts: Districts
@export var rooms: Rooms
@export var economy: Economy
@export var party: BlockParty
@export var hand: GodHand
@export var frame: DeskFrame

var candles := 0.0
## Candles the people there light in a minute now.
var a_minute := 0.0
## Somebody there has lit one: from then on the strip has them.
var is_lit := false
## The player hasn't been inside yet.
var is_news := false

var _wait := S.after_seconds
var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or districts.gift < 0:
		return
	var passed := S.tick - _timer
	_timer = S.tick
	if not is_here():
		_wait = _wait - passed if _is_time() else S.after_seconds
		if _wait <= 0.0:
			is_news = true
			districts.bring_gift()
			came.emit()
		return
	_burn(passed)


## Does the house stand there.
func is_here() -> bool:
	return districts.plans(districts.gift)


## The house, or null while it isn't there.
func house() -> Node3D:
	return districts.buildings[districts.gift] if is_here() else null


## How many yawns the candles come to.
func yawns() -> int:
	return floori(candles / S.yawn_cost)


## Which look the statue has.
func look() -> int:
	return S.look(candles)


## Put out what a yawn costs. False when there isn't enough.
func pay() -> bool:
	if candles < S.yawn_cost:
		return false
	candles -= S.yawn_cost
	changed.emit()
	return true


## The player was in the house.
func look_in() -> void:
	is_news = false


func _is_time() -> bool:
	return districts.settled_count() >= S.from_blocks and economy.in_city and not party.is_on() \
			and hand.held == null and hand.carried == null and not frame.is_taken()   # its film would tear the player from it


func _burn(seconds: float) -> void:
	var people := 0
	for piece in rooms.layout_of(districts.gift).pieces:
		if piece.kind.residents > 0 and piece.runs() and piece.is_full():
			people += piece.living
	var was := a_minute
	a_minute = people * S.a_minute_each
	var before := candles
	candles = minf(candles + a_minute / 60.0 * seconds, S.most)
	if people > 0 and not is_lit:
		is_lit = true
		lit.emit()
	if floori(before) != floori(candles) or was != a_minute:
		changed.emit()


## What a saved city keeps of this (Saving); that the house is there Districts keeps.
func to_save() -> Dictionary:
	return {"candles": candles, "lit": is_lit, "news": is_news}


func from_save(saved: Dictionary) -> void:
	candles = saved.get("candles", 0.0)
	is_lit = saved.get("lit", false)
	is_news = saved.get("news", false)
	changed.emit()
