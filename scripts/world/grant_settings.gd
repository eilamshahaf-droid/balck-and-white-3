class_name GrantSettings
extends Resource
## City Hall takes applications (Grants): what a grant costs, gives and takes, and how its tag, its
## form and its envelope look (GrantTag).

@export var paperwork := 150.0
@export var money := 200.0
@export var seconds := 120.0
## The envelope is open so many seconds after it falls; then so many coins come, one after another.
@export var pays_after := 0.8
@export var coins := 5
@export var coin_every := 0.16
## The slip points to it once, for so long.
@export var urged_seconds := 25.0

@export_group("The tag")
@export var title := "Apply for a grant"
@export var words := "{paper}%d {arrow} {coin}$%d"
@export var takes := " in %s"
@export var tag_size := Vector2(292.0, 88.0)
@export var peak := 14.0
@export var string := 26.0
@export var title_font := 22
@export var words_font := 18
## The first time it swings so many times, so wide (degrees).
@export var swings := 2
@export var swing := 7.0
@export var swing_seconds := 1.8

@export_group("The form")
@export var form_size := Vector2(150.0, 170.0)
@export var form_tilt := 2.0
@export var form_title: Array[String] = ["FORM 12-B", "GRANT"]
@export var form_purpose: Array[String] = ["PURPOSE:", "see purpose"]
@export var form_takes := "TAKES"

@export_group("The scrap and the envelope")
@export var scrap_size := Vector2(256.0, 72.0)
@export var scrap_words := "Grant {coin}"
@export var envelope_size := Vector2(300.0, 176.0)
@export var envelope_seconds := 4.0
@export var falls := 0.18
@export var opens_at := 0.55
@export var opens := 0.2
@export var from_whom := "CITY HALL"
## By turns.
@export var approved: Array[String] = ["Approved. Nobody\nknows by whom.", "Approved. Please\ndon't tell the others."]


func approval(count: int) -> String:
	return approved[count % approved.size()]
