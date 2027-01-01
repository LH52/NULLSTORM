extends Node
## Global signal bus. Anything may emit or listen. Never rename a signal.
@warning_ignore_start("unused_signal")
# combat
signal before_hit(target, hit: Hit)          ## change hit.damage / hit.crit here (upgrades)
signal hit_landed(target, hit: Hit)          ## after damage was applied
signal enemy_spawned(enemy)
signal enemy_killed(enemy, hit: Hit)
signal mite_killed(pos: Vector3, hit: Hit)
# player
signal player_hurt(amount: float, from_pos: Vector3)
signal player_healed(amount: float)
signal player_died
signal player_jumped(kind: String)            ## "jump" "double" "wall" "pad"
signal player_landed(speed: float)
signal player_dashed(pos: Vector3, dir: Vector3)
signal player_slid(started: bool)
signal player_wallran(started: bool)
signal player_slammed(pos: Vector3, power: float)
signal player_grappled(point: Vector3, target)
signal player_parried(pos: Vector3, count: int)
signal player_meleed(pos: Vector3)
signal focus_changed(on: bool)
signal weapon_fired(weapon, alt: bool)
signal weapon_changed(weapon)
signal pickup_taken(kind: String, amount: float)
# style
signal style_changed(rank: int, value: float)
signal style_event(text: String, points: float)
signal overdrive_started
signal overdrive_ended
# run
signal run_started
signal run_ended(won: bool)
signal sector_started(sector: int)
signal room_started(sector: int, room: int, kind: String)
signal wave_started(index: int, total: int)
signal room_cleared
signal boss_started(boss)
signal boss_phase(boss, phase: int)
signal boss_killed(boss)
signal upgrade_taken(id: String, stacks: int)
signal credits_changed(amount: int)
signal announce(text: String, sub: String, color: Color)
# music
signal beat(index: int)                       ## quarter notes
signal bar(index: int)
# requests from the UI to main
signal request_start_run(config: Dictionary)   ## {weapon:"pulse", core:"vanguard", collapse:0, seed:0}
signal request_resume
signal request_abandon
signal request_menu
signal settings_changed
