# The desk's sounds

One set of effects for the interface and the events, by the Sound Designer (2026-12-22):
real desk objects (pegs, paper, a stamp, a bell) with a note or two of the hold music's key,
C major, all levelled alike. Made from the studio's own ElevenLabs generations and synthesis
and CC0 samples (VSCO 2 Community Edition, a Freesound typewriter pack, Kenney). They must
not be pitched up or down in play, or they fall out of tune with the music.

`../music/hold_organ.ogg`: the hold music, a 68.57 second seamless loop made with ElevenLabs
Music. `../music/hold_organ2.ogg`: its second song, 54.86 seconds, same tempo and key; they
take turns. `../music/city_hum.ogg` (2026-12-25): the street far off, 48 seconds without a seam. The six `appeal_*` are City Hall's appeal. `last_block`, `district_free` and `district_control` are the end of the district.
Check the plan's commercial terms before any paid release.

Which set plays is one line in `data/sounds.tres`: `use_desk_set`.

`pencil_*`, `pencil_rub_*` and `ticket` (2026-12-24) are the room planner's: a room drawn in the line, its drawing erased, its ticket moved to the front. They have no note on purpose; `room_placed` plays when the room is paid for and real.

`tape_on` and `tape_off` (2026-12-24) are City Hall's red tape on a room and the hand that rips it off. No note either. `seal_broken` and `seal_torn` (same day) are a sealed floor: the wax cracks over its papers, two quiet notes up; or the old paper comes off in one pull, and a last crumb of wax falls after it.

`grant_sent`, `grant_arrives` and `hatch_open` (2026-12-24): an application stapled and sent off, the envelope that comes back with its own coins, and the cellar hatch the Fixer looks out of.

`yawn_god`, `yawn_1` to `yawn_5` and `snore_1` to `snore_3` (2026-12-24) are the god's first miracle: the big yawn, for which the music and the city stop, the neighbours who catch it, and the inspectors who sleep.

`lifted_1` to `lifted_3` (2026-12-24): an inspector is lifted off the street.

The street's (2026-12-25): `door_painted_1` to `_6`, `cafe_*`, `parasol`, `cup_*`, `chalk_*` are what free blocks do to theirs, `statue_*`, `gold_stamp_*` and `queue_*` the god's decrees for the blocks taken. The doors, the statues and the lines (`line_thrown_*`, flags and all) are played in order, a note each. `roof_band` is one song and no loop, `door_drawn` the painting of a door and `door_stuck` the Secretary, who tries it.

The second district's ending (2026-12-25): `inside_roll` and `inside_stamp` are the clerk sealing himself in, `clerk_knock_*` his six knocks, `last_door_rattle_*` a click on the door, `paper_out_1` to `_12` the paper as the hand pulls it (a piece for each stretch, no loop; `paper_out_whole` when a click does it all), `wax_stuck` and `wax_plop` the seal in the crack, `clerk_window` his way out when nobody helps, and `seal_lands_*` the paper of every sealed floor on the pavement.

The knock on a neighbour's door (2026-12-25): `knock_*` two raps on eight doors, `window_up_*` the window, `called_*` twelve neighbours without words. Which voice goes with which line is in `data/sounds.tres` (`called_by_1` to `_5`, in the order of the lines in `data/knock.tres`).
The inspector's taxi (2026-12-25): `cab_stops_*` a friction motor that runs down and a small horn (it stands still after 0.80 s), `cab_door_*` open and shut, `cab_leaves_*` the motor wound up, all in the world; `cab_back` is his return, on the screen and always the same: horn twice, stop and door. Nothing for the ride, on purpose: it would lie over the song.
`hall_door_open` and `hall_door_shut` are City Hall's door in both endings; the shut one has fallen shut after 0.24 s.
