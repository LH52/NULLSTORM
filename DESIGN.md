# NULLSTORM: design and team rules

First-person movement shooter roguelite. Neon cosmic chaos. Solo, Windows gaming PC (mouse and keyboard first, gamepad works).
The player asked for one thing: **an insane, fun game**. Every part must feel excessive, loud, juicy and fast, yet readable. When in doubt: more speed, more reaction, more surprise. Never generic.

Pitch: reality is collapsing into the Null. You are a storm in human shape: wall-run, grapple, air-dash and slam through arenas that move with the music, tear apart hordes with absurd weapons, stack upgrades until each run breaks the game, and kill five world-sized Wardens.

## Flow (core/main.gd)
Menu > run: 5 sectors, each 3 rooms + boss > choose 1 of 3 upgrades after a room > fly into one of 3 portals (kind of the next room) > boss > win > endless loop if wanted. A full win takes about 30 to 40 minutes. Death: stardust buys permanent unlocks (weapons, cores, collapse levels = difficulty).
Sectors: 0 NEON ABYSS (cyan/magenta, endless neon city over a void), 1 SHATTERED ORBIT (gold/violet, broken moon, asteroids, low sky debris), 2 CHROME HIVE (acid green/white chrome, living hexagons), 3 BLEEDING SUN (orange/crimson/black, a dying star fills the sky), 4 EVENT HORIZON (white/ultraviolet, huge black hole, physics falling apart).
Style rank (core/style.gd: DRIFT, CHARGED, BLAZING, ATOMIC, SUPERNOVA, NULLSTORM) drives music layers, colors and world reaction. Overdrive: 8 seconds of no heat, faster fire, everything glows.

## Code rules
- Godot 4.8, GDScript, Forward+, Jolt. Everything is made in code and shaders: no downloaded assets, no fonts or models from outside, no copied code with a license problem. Meshes: primitives, ArrayMesh, MultiMesh, SurfaceTool, CSG only baked. 
- READ core/*.gd, and the stubs of the other parts, before writing. The public functions in the stubs are a contract: keep every name, argument and meaning. You may add functions and optional arguments.
- Core autoloads: Events (signals), Save, Game, Audio, FX, Swarm, Shots, Combat, Style, Dev.
- All damage goes through Combat (damage, blast, shoot) or Shots. All numbers of the player come from player.stats.v("key") (core/stats.gd).
- Up is `Game.up`, which can be DOWN during the gravity flip event. Use it for everything that stands, falls, jumps or aims up. Never write Vector3.UP for gameplay.
- Engine.time_scale changes (slow motion, hitstop). Gameplay uses delta. UI and menus must work while paused and not slow down: PROCESS_MODE_ALWAYS and real time (delta / Engine.time_scale, or tweens with set_ignore_time_scale).
- Physics interpolation is on: after you teleport or spawn a moving Node3D call reset_physics_interpolation(). Nodes you move in _process need physics_interpolation_mode = OFF.
- Physics layers: 1 world, 2 player, 3 (bit value 4) enemies, 4 (value 8) pickups. Static world is layer 1. A collider of a boss part has meta "hurt" = the node with take_hit, and optional meta "weak" = damage multiplier.
- Shader globals, free to use in any shader (`global uniform float beat;`): beat (1 on each beat, falls to 0), intensity (0..1 style), overdrive (0..1), world_time (s), player_pos, accent_a, accent_b (colors of the sector, `global uniform vec4 accent_a : source_color`).
- Settings: Save.setting(k); listen to Events.settings_changed. "flash" (0..1) scales full screen flashes and strobing, "shake" scales camera shake. quality 0..3 (low, medium, high, insane): scale particle counts, lights, fog. Default 2.
- Speed: target 120+ fps on a gaming PC with 45 enemies, 400 mites, 400 shots. No per-frame allocations in big loops, no find_child each frame, pool effects, MultiMesh for anything repeated, at most about 12 dynamic shadowless lights. Compile shaders once (share materials); warm up what would hitch.
- Typed GDScript where it is easy (`var x := ...` fails when the type is unknown: write the type). Compact code, short comments that say why. No placeholder left behind, no TODO.
- English text in the game: short, punchy, no lorem ipsum.

## Working together
Each part has its own working copy /home/claude/nullwork/<part> and owns only its own folder(s). Never edit core/ or the folders of others: if you need a change there, work around it, and list it in your final report.
- `tools/sync.sh <part>` in your copy: pulls the newest version of everybody else's folders, and then publishes yours if the check passes. Do this early (as soon as something works) and after each milestone, and at the end.
- `tools/check.sh`: parse check. Must print only "CHECK n files, 0 bad".
- `tools/play.sh <seconds> <WxH> <options>`: runs the game invisibly and prints errors and a REPORT line; options are in core/dev.gd (`--start --bot --god --sector= --kind= --weapon= --upgrades= --event= --shots=8,15 --out=dir --quit=20`, and `--scene=res://<part>/test_x.gd` for your own test scene). Then LOOK at the pictures with Read and judge them like an art director. This PC is small with a weak graphics chip (Intel UHD): use 640x360 to 960x540, runs of at most about 40 seconds, and remember that 20 fps here is fine for the gaming PC. Only 2 runs at once on the machine, others queue; give the Bash call a timeout of 200+ seconds. For logic tests use `/home/claude/godot/godot --headless --path . -- --fresh ...` (no queue needed).
- Put pictures in /tmp/claude-1001/o/<part>/ and delete them when done. Never stop processes that are not yours. Nothing outside your copy may be changed. No internet downloads, no installs.
