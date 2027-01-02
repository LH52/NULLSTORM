# NULLSTORM: guide for the agent

First-person movement shooter roguelite. Godot 4.8, GDScript, Forward+, Jolt. Exported for Windows. Version 2.2.0.
Read `DESIGN.md` for the game flow and the code rules. **This file wins where the two disagree**: DESIGN.md is older, its "when in doubt: more speed" is out of date, `Swarm` no longer exists, and its "Working together" section (one copy per part, `tools/sync.sh`) is not used anymore.

## What the owner wants

These come from the owner's own playtests. Don't undo them.

- **Calm by default.** 1.0 was too fast and too intense. Don't raise speed, enemy count or effects without being asked. `Game.PACES` holds CALM (default), FAST and INSANE.
- **You can always tell what an enemy is doing.** This was the main complaint. Enemies are concrete creatures and fighters, never abstract shapes. Each attack has a visible wind-up pose and a sign.
- **No small flying enemies**, and no small enemies in general. They were annoying and hard to hit.
- **Weapons work at once while the button is held.** TWIN PULSARS and TESLA CHOIR were the two the owner liked; they are the measure for the rest. Avoid lock-on waits, timing tricks and ammo that has to come back.
- **No free damage on a boss.** Whoever stays on one gets a warning, then is thrown off (`_cling` in `bosses/boss.gd`).
- **Bosses fight with structure.** The owner found 2.0's bosses random and chaotic. Attacks come in a fixed order with pauses, movement has weight, and big stays big. See "Changing a boss".
- **Enemies must live long enough to attack.** In 2.0 they melted. The bot log prints how long they lived after the first hit; about 1 to 4 seconds is the aim.
- **Dark neon design, no toys.** The owner liked the first Warden best, so everything follows it: dark forged plates, neon edges, glowing cores and cracks, in the enemy's own colour. No cartoon faces. The attack structure, signs and warnings are liked: change looks without touching them.
- **Mobs are tough enough, the Choir was too hard.** Don't raise mob health or damage. The Choir's blows need two beats of warning.
- **Normal hits don't move the player.** Only the BOXER and the bosses push.
- **Grapple:** it must never leave you stuck under a platform, and a dash must not cut the cable. Every arena has pillars to grapple.
- **Platforms stand out from the background.** They are pale and matt with near-white rims (`PLATE`/`LIP` in `world/shaders/arena.gdshaderinc`), and coloured lights may not dye them. Scenery you can't stand on goes through `back()` in `world/shaders/haze.gdshaderinc`.
- **Never a third hand.** With a pair of guns the left hand holds the left one, and lets go only to grapple, punch or parry (`in_left_hand()` in `weapons/weapon.gd`).
- **Icons look real.** Weapon and enemy pictures are photos of the 3D models, not line drawings.

Version 2.2 has only been tested by bots on Linux. Feel, Windows and gamepad are unconfirmed, so don't claim otherwise.

## Where things are

| Folder | Contents |
|---|---|
| `core/` | Run flow (`main.gd`), `game.gd`, spawning (`director.gd`), combat, shots, save, tutorial (`training.gd`), shader warm-up, test options (`dev.gd`) |
| `player/` | Movement, grapple, punch and parry |
| `enemies/` | `foe.gd` (base), `rig.gd` (two legs), `beast.gd` (four legs), `kit.gd` (mesh building), `enemy_db.gd`, `types/` |
| `bosses/` | `boss.gd` (base) and the five Wardens: ouroboros, king, choir, helios, null |
| `weapons/` | `weapon.gd` (base and helpers), `weapon_db.gd` (texts), `types/` |
| `upgrades/`, `ui/`, `world/`, `fx/`, `audio/` | As named |

Weapon and enemy ids are older than their titles: `husk` is the GHOUL, `razor` the MANTIS, `rail` the SPIKE OF GOD. Look them up in `enemy_db.gd` and `weapon_db.gd`. Don't rename ids: saves use the weapon ids.

## Adding or changing an enemy

1. Extend `Foe` and copy the structure of a similar type (`bumper.gd` is a short one): `_init` for numbers, `build` for the body, `ai` for the states, `pose` for the animation.
2. Start every attack with `wind(state, kind, seconds, pitch)` and strike when `st > due`. The kind is a promise to the player:
   - `PARRY` (yellow fist): punch it back. Set `parry_open = true` during the strike, after `go()`, because `go()` resets it.
   - `DODGE` (red !): can't be blocked.
   - `SHOT` (orange crosshair): it fires.
   - `HELP` (violet star): it helps others.
3. Add it to `LIST` in `enemy_db.gd`, `ACTS` in `test_enemies.gd` and `WHO` in `ui/screens/tutorial.gd`. Check `LIMIT` in `core/director.gd`.
4. Build the body with the helpers in `kit.gd`: `forged()` (dark plates), `neon()` (lamp in its own colour), `eyes()`, `core()`, `fins()`, `horns()`.
5. Take its portrait (see Pictures).

## Changing a boss

- `rounds()` lists the attacks of each phase in order. After the last one the boss is spent for `OPEN_TIME` seconds. `GUARD` and `OPEN` in `boss.gd` are the damage shares while it fights and while it is spent.
- `atk_<name>()` must return a time that covers everything it plans with `after()` and `during()`. If it is too short, attacks overlap and look chaotic.
- Each attack needs a name and a hint in `texts()`; the health bar shows them.
- `settle()` is the resting pose between attacks, `tire(true)` the spent pose. In it, the weak point must be visible from the ground.
- Move big things with `glide()`, never by setting a position.
- Helpers appear only when a phase starts.
- Faces come from `mask()` in `boss_face.gd` (King, Helios, Null).

## Keep in step

- Healing numbers changed: update `HEAL` in `ui/screens/tutorial.gd`.
- Weapon behaviour changed: update its texts in `weapon_db.gd`.
- Weapon model changed: take its picture again.
- Enemy or upgrade count changed: update `README.md`.

## Traps

- Use `Game.up`, never `Vector3.UP`, for gameplay. Gravity can flip.
- All damage goes through `Combat` or `Shots`. Player numbers come from `player.stats.v("key")`.
- In a one-line `if x: a; b`, **b also belongs to the if**. This has caused several bugs here.
- `var x := ...` fails when the type is unknown, for example with values from `Game.pace`. Write `var x: float = ...`.
- New `class_name` scripts are unknown until the project is imported. Run `--import` first, or you get many false errors.
- Don't name a shader constant `RIM`; it clashes with a Godot built-in.
- Enemies and other freed objects: check `is_instance_valid(e)` and `e.dead` after anything that deals damage.

## Testing

The scripts in `tools/` contain fixed paths of the server they were written on. Godot is at `/home/claude/godot/godot`.

```
tools/check.sh            # parse check; prints nothing when all is well
tools/fork.sh             # copies the project to /home/claude/nullwork/sim, imports, checks
```

Run the tests in that copy (`cd /home/claude/nullwork/sim`), and run `fork.sh` again after every change.

```
tools/sim.sh 300 --weapon=saw --seed=3        # headless run with the bot (seconds of game time); add --god to get further
tools/play.sh 60 1280x720 --bot --god --start --sector=1 --shots=10,15 --out=DIR --quit=20     # real graphics, saves pictures
```

**Only one graphics test at a time.** Several at once hung the graphics chip, and only a reboot fixed it. `play.sh` queues by itself; always use it instead of starting Godot with a window. Headless tests may run three at a time.

Test scenes run headless like this (the picture modes need `play.sh` instead):
`/home/claude/godot/godot --headless --fixed-fps 60 --path . -- --fresh --scene=res://... <options>`

| Scene | Options |
|---|---|
| `enemies/test_enemies.gd` | `--battle [--mortal] [--flip] --each=7 --n=3 --only=husk,knight`, `--load=45`; pictures: `tools/sheet.sh DIR ids` |
| `weapons/test_weapons.gd` | `--mode=dps` or `crash`, `--only=`, `--evolved`; pictures: `--mode=look` |
| `bosses/test_boss.gd` | `--boss=0..4 --phase=0..2 --atk=name --next=25`, `--ride` (a player who keeps climbing on), `--atk=open` (the spent pose), `--bosslog`, `--bot --sting` (damage the bot takes per minute and per attack), `--seed` |
| `player/test_move.gd` | `--pace=2`; must report 0 failed |
| `player/test_hands.gd` | `--weapon=pulse --evolved --out=DIR`, pictures of the left hand at rest, grappling, punching |
| `upgrades/test_upgrades.gd` | none needed |
| `ui/test_ui.gd` | `--page=weapons,tutsigns,ready,... --out=DIR`, pictures only |

The tutorial: `--training=move|fight|range --bot --quit=100`. Always pass `--fresh`, so the save file is not touched. Look at the pictures yourself before calling visual work done. About 15 to 20 fps on the server's weak chip is normal.

## Pictures

```
tools/play.sh 90 640x400 --scene=res://weapons/test_icons.gd --only=pulse --out=DIR      # then: python3 tools/icons.py DIR
tools/play.sh 90 640x400 --scene=res://enemies/test_enemies.gd --portraits --only=husk --out=DIR2      # then: python3 tools/icons.py DIR2 enemies
```

DIR must exist. Run `play.sh` in the copy and `icons.py` in the main project. For a new picture, run `--import` and set `mipmaps/generate=true` in its `.import` file, or it looks ragged when small.

## Releasing

1. Raise the version in `project.godot`, `export_presets.cfg` (two lines), the README's "State" section and the top of this file.
2. Run `tools/check.sh`, the tests for what you changed, and at least one full bot run.
3. Export to a new name: `godot --headless --path . --export-release Windows build/NEW.exe`.
4. Test that file: `godot --headless --main-pack <full path>/build/NEW.exe --fixed-fps 60 -- --fresh --start --bot --log --quit=300`.
5. `mv build/NEW.exe build/NULLSTORM.exe`. **This is live at once**: the owner's download page serves that file.
6. Commit. `build/` is not in git. A job on the server pushes every commit to GitHub within 10 minutes (the owner's wish), so commit only what is finished and may be public.

**The GitHub repository is public.** Before each commit, read the diff for names, email addresses, network addresses, passwords and links to the owner's server. Use only what is made in code here: no downloaded models, sounds or fonts.
