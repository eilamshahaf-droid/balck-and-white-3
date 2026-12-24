class_name SealSettings
extends Resource
## The sealed floors of a district (StageProfile.sealed): what opening one costs, what stands behind
## it, and how paper and wax look in the planner and on the street.

@export_group("Opening one")
## Paperwork for the first floor opened with papers, and so much more for each one after it.
@export var paper_first := 60.0
@export var paper_more := 60.0
## What tearing the paper off adds to the exposure, and from where on they are watching.
@export_range(0.0, 1.0) var tear_exposure := 0.3
@export_range(0.0, 1.0) var tear_gate := 0.7

@export_group("What is sealed")
## So many houses, the first to sign over, have it above the ground floor.
@export var above_ground := 2
## The room behind it on the ground floor of an ordinary building, on any other floor, and where
## that one has no place.
@export var behind_shop := &"stationery"
@export var behind_home := &"row_apartment"
@export var behind_small := &"small_apartment"

@export_group("On the street")
## The paper stands so far off the wall, in metres; it is a sheet for about so many metres.
@export var street_off := 0.55
@export var street_sheet := 5.0
@export var street_paper := Color("8c7a62")
@export var street_paper_dark := Color("7f6d56")
## The windows behind it: how much of a sheet and of the floor they are.
@export var street_window := Color("594b3a")
@export var street_window_size := Vector2(0.62, 0.56)
@export var street_seam := Color("4b3e2f")
## City Hall's wax in the middle of the front: how high, in floors, and how thick, in metres.
@export var street_wax_floors := 1.5
@export var street_wax_deep := 0.35
@export var wax := Color("701c1d")
@export var wax_dark := Color("571517")
@export var wax_light := Color("a9393b")
