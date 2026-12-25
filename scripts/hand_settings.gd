class_name HandSettings
extends Resource
## Every tunable number for the god's hand and camera.
## Open data/hand_settings.tres in Godot and change values in the Inspector.

@export_group("Camera")
@export var pan_key_speed := 60.0           # WASD, metres per second per 100 m of zoom
@export var rotate_key_speed := 1.5         # Q/E, radians per second
@export var tilt_key_speed := 1.0           # R/F, radians per second
## With somebody on the hand the map moves on where the mouse is so near the edge of the screen (pixels), after so many
## seconds there, as fast as the keys move it.
@export var edge_px := 40.0
@export var edge_after := 0.25
@export var orbit_sensitivity := 0.005      # middle-drag, radians per pixel
## The opening view: this far from the base, looking in toward the district.
@export var start_distance := 135.0
## The view is centred this far in from the base, so the district fills the screen.
@export var start_lead := 55.0
## Then it backs off a step at a time until the first house to join is no lower on the screen than
## this share of its height.
@export var start_lowest := 0.86
@export var start_step := 2.0
@export var start_steps := 20
@export var zoom_step := 1.15               # per wheel notch
@export var zoom_drag_sensitivity := 0.01   # both buttons + mouse, per pixel
@export var distance_min := 8.0
@export var distance_max := 290.0
## What is nearer the camera than this share of its distance is cut off. Any smaller, and
## from high up the streets flicker through the ground a few centimetres under them.
@export var near_share := 0.012
@export_range(5, 89) var pitch_min_deg := 15.0   # degrees below the horizon
@export_range(5, 89) var pitch_max_deg := 80.0
@export var min_clearance := 3.0            # metres above whatever is below the camera
@export var smoothing := 10.0               # how fast the camera catches up with its target
@export var fly_duration := 1.5
@export var fly_distance_ground := 70.0
@export var fly_distance_least := 45.0      # to a building, however near the camera was: never into it
@export var fly_distance_object := 20.0
@export var bounds_margin := 60.0           # how far past the city edge the camera may go
@export var bounds_free := 120.0            # from farther away that shrinks,
@export var bounds_far := 0.6               # to this share of it at distance_max; zooming out turns to the middle
## Shown something, the camera looks at spots so high over the street, tries so many yaws and these pitches
## (degrees), and counts buildings within that share of its distance as in the way.
@export var show_spot := 1.2
@export var show_turns := 12
@export var show_pitch := 48.0
@export var show_pitch_high := 62.0
@export var show_near := 0.55
@export var show_near_harm := 2.0
@export var show_turn_harm := 0.35
@export var fade_radius := 1.4              # how wide a tube between camera and hand clears buildings
@export_range(0.0, 1.0) var fade_amount := 0.6   # how see-through a faded building gets
@export_range(0.0, 1.0) var fade_shown := 0.9    # and one that hides the last office as it gives up
@export var fade_speed := 8.0
@export var fade_look_every := 0.08         # seconds between looks for what is in the way
@export var fade_near_camera := 6.0         # buildings this close to the camera fade too
@export var fade_max_distance := 40.0         # only buildings this close to the camera ever fade
@export var near_miss_px := 40.0           # a press this near somebody who can be lifted takes him, not the ground
@export var own_behind_px := 18.0          # of two in reach it is City Hall's man, unless one of yours is so much nearer
@export var missed_px := 110.0             # one this near closes the fingers on air for so long
@export var snatch_seconds := 0.22
@export var near_house_px := 26.0          # a click this near a building of yours is on it
@export var glass_reach_px := 170.0         # what hides an inspector this near the hand on screen turns to glass
@export var fade_keep_radius := 6.0         # buildings this close to the centre of the view never fade

@export_group("Building menus")

@export_group("Hand")
@export var hover_height := 1.5
@export var hold_height := 5.0
@export var follow_rate := 40.0
## Where the camera stands before a single door the glove is this far from it at most (metres).
@export var close_lift := 1.0
@export var hand_scale := 1.6
@export var tap_max_time := 0.2             # a press shorter than this, without moving, is a tap
@export var hold_frames := 3              # a press seen for fewer frames is never holding
@export var drag_threshold_px := 8.0
@export var pull_px := 40.0                 # what hangs by a loose end is off after a pull this long
@export var tap_impulse := 3.0
@export var pick_assist_px := 30.0          # least grab reach on screen; the whole drawn hand counts when it is bigger
@export var least_pick_px := 8.0             # what is drawn smaller than this (its radius) has to be hit itself
@export var grab_reach := 1.0                # one dial for how forgiving grabbing is, for everything
@export_range(0.0, 1.0) var magnet_strength := 0.3   # how far the hand leans toward an assisted target
@export var knock_radius := 5.0              # a tap on a wall opens a door this close
@export var notice_radius := 15.0            # people this close turn toward a knock

@export_group("Saying no")
## The finger wags this long, this far to each side (radians), this many times.
@export var wag_seconds := 0.4
@export var wag_angle := 0.3
@export var wag_swings := 2.0

@export_group("Tool wheels")
@export var wheel_hold_time := 0.5           # left button held still this long opens a wheel (signs on a building, miracles elsewhere)
@export var wheel_dead_zone_px := 50.0       # the hand sits in this hole; releasing inside it chooses nothing

@export_group("Wind")
@export var wind_full_radius := 5.0          # full effect inside this distance, sharper when closer
@export var wind_fade_radius := 10.0         # fades out smoothly up to this distance
@export_range(0.0, 1.0) var wind_idle := 0.3 # strength of a still hand compared to a moving one
@export var wind_speed_full := 15.0          # hand speed (m/s) that gives full wind
@export var wind_force := 30.0               # push on light things such as newspapers

@export_group("Holding and throwing")
@export var spring_stiffness := 200.0       # for each kilogram, so that light and heavy hang alike
@export_range(0.0, 2.0) var spring_damping := 0.6   # 1 = no wobble, lower = more wobble
## How much of the hand's own speed the thing on it has at once: 0 hangs far behind, 1 not at all.
@export_range(0.0, 1.0) var spring_lead := 0.65
@export var throw_window := 0.1             # seconds of hand motion averaged for a throw
@export var throw_multiplier := 1.0
@export var throw_max_speed := 100.0           # a wild swing: across the river
@export var throw_lob := 0.25               # at most so much up for each metre along
@export var thrown_weight := 3.0            # what flies falls so much faster than a thing that is put down
@export var thrown_drag := 0.9              # the air: it leaves as fast as the hand was and comes down a street away
@export var tumble_share := 0.2             # radians a second it turns for each metre a second it flies
@export var tumble_max := 9.0
@export var place_max_speed := 2.0          # slower than this on release = put down, not throw
@export var place_max_mouse_speed := 150.0  # mouse slower than this (pixels/s) on release = put down
@export var show_arc := true
@export var arc_min_speed := 8.0
