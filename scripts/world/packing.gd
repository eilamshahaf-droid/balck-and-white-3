class_name Packing
extends RefCounted
## Packs up what a won district sends along to the next one (Carried).


## What would come along from this city with building `index`; -1: no house.
static func carry(index: int, districts: Districts, kinds: Rooms, fixer: bool) -> Carried:
	var out := Carried.new()
	out.from = StageProfile.now().id
	out.how = how_it_ended(districts)
	out.had_fixer = fixer
	out.home = kinds.layout_of(districts.headquarters).to_save()
	for kind in kinds.settings.kinds:
		if not kinds.is_locked(kind):
			out.rooms.append(kind.id)
	for building in districts.planned_buildings():
		var i := districts.index_of(building)
		var layout := kinds.layout_of(i)
		if i != index and not layout.is_untouched() and not districts.is_guest(i):
			var plan := layout.to_save()
			plan.office = districts.is_office(i)
			out.plans.append(plan)
	if index >= 0:
		out.house = _packed(index, districts, kinds)
	return out


static func how_it_ended(districts: Districts) -> Carried.How:
	return Carried.How.FREEDOM if districts.freed_count() >= StageProfile.now().free_to_win else Carried.How.CONTROL


static func _packed(index: int, districts: Districts, kinds: Rooms) -> Dictionary:
	var plan := districts.city.plan.buildings[index]
	var building := districts.buildings[index]
	var layout := kinds.layout_of(index).to_save()
	for room: Dictionary in layout.rooms:
		room.merge({"open": true, "closed_for": &"", "paid": 0.0, "paid_paperwork": 0.0, "taped": 0.0, "shut_off": 0.0,
				"moved_in": 1.0, "age": maxf(room.age, Carried.AGED), "came": true}, true)
	return {"box": Vector3(plan.size.x, plan.storey, plan.size.y), "kind": plan.kind, "facade": plan.facade,
			"look": PlanBuilder.look_of(building), "address": districts.city.address_of(index), "layout": layout,
			"tenant": index if StageProfile.now().tenants.has(index) else -1}
