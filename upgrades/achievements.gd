class_name Achievements extends Node
## Listens during a run (child of the player). Each one pays stardust once.
const LIST := {
	"first": {"title": "HELLO, NULL", "text": "Kill something.", "dust": 10},
	"warden1": {"title": "WARDEN DOWN", "text": "Kill a Warden.", "dust": 30},
	"warden3": {"title": "THREE SKIES FELL", "text": "Kill 3 Wardens in one run.", "dust": 50},
	"win": {"title": "REALITY, RESTORED", "text": "Win a run.", "dust": 100},
	"collapse3": {"title": "WORSE, PLEASE", "text": "Win at Collapse 3 or higher.", "dust": 120},
	"speed": {"title": "TERMINAL VELOCITY", "text": "Move at 50 m/s.", "dust": 25},
	"rank": {"title": "NULLSTORM", "text": "Reach the highest style rank.", "dust": 40},
	"combo": {"title": "CHAIN OF EVENTS", "text": "Kill 60 in one combo.", "dust": 30},
	"parry": {"title": "TENNIS PRO", "text": "Parry 25 bullets in one run.", "dust": 30},
	"parry5": {"title": "GRAND SLAM", "text": "Parry 5 bullets at once.", "dust": 25},
	"clean": {"title": "UNTOUCHABLE", "text": "Clear a room without getting hurt.", "dust": 20},
	"cleanboss": {"title": "FLAWLESS", "text": "Kill a Warden without getting hurt.", "dust": 80},
	"synergy": {"title": "CHEMISTRY", "text": "Find a synergy.", "dust": 20},
	"synergy8": {"title": "MAD SCIENTIST", "text": "Find 8 different synergies, in any number of runs.", "dust": 60},
	"legends": {"title": "MYTHOLOGY", "text": "Hold 3 legendary upgrades.", "dust": 40},
	"hoard": {"title": "FULL STACK", "text": "Hold 30 upgrades.", "dust": 40},
	"corrupt": {"title": "WHAT COULD GO WRONG", "text": "Hold 3 corrupted upgrades.", "dust": 50},
	"rich": {"title": "MARKET LEADER", "text": "Carry 800 credits.", "dust": 25},
	"edge": {"title": "STILL COUNTS", "text": "Clear a room with less than 10 health.", "dust": 30},
	"mites": {"title": "PEST CONTROL", "text": "Kill 500 mites in one run.", "dust": 25},
	"bigboom": {"title": "GROUP PHOTO", "text": "Hit 20 enemies with one explosion.", "dust": 30},
	"air": {"title": "GROUND IS OPTIONAL", "text": "Stay in the air for 15 seconds.", "dust": 25},
	"slam": {"title": "MANHOLE COVER", "text": "Kill 4 enemies with one slam.", "dust": 25},
	"punch": {"title": "PERSONAL", "text": "Land the last hit on a Warden with your fist.", "dust": 60},
	"quick": {"title": "IN A HURRY", "text": "Clear a fight in under 40 seconds.", "dust": 25},
	"evolve": {"title": "FINAL FORM", "text": "Evolve a weapon.", "dust": 50},
	"loop": {"title": "AGAIN. AGAIN.", "text": "Enter the endless loop.", "dust": 60},
	"genocide": {"title": "TEN THOUSAND", "text": "Kill 10,000 enemies in total.", "dust": 80},
}
var _t := 0.0
var _hurt := false
var _wardens := 0
var _mites := 0
var _slam := 0
var _slam_t := 0.0
var _air := 0.0
var _room_t := 0.0
var _fight := false
func _ready() -> void:
	name = "Achievements"; process_mode = PROCESS_MODE_PAUSABLE
	Events.enemy_killed.connect(_kill); Events.mite_killed.connect(_mite); Events.player_hurt.connect(_was_hurt); Events.player_parried.connect(_parry); Events.room_started.connect(_room); Events.room_cleared.connect(_clear)
	Events.boss_killed.connect(_boss); Events.upgrade_taken.connect(_upgrade); Events.player_slammed.connect(_slammed); Events.run_ended.connect(_end)
static func has(id: String) -> bool: return Save.meta.achievements.has(id)
static func give(id: String) -> void:
	if has(id) or Game.run.get("training"): return
	Save.meta.achievements[id] = true; Save.meta.stardust += LIST[id].dust; Save.store()
	Events.announce.emit("", "%s   +%d STARDUST" % [LIST[id].title, LIST[id].dust], Color(0.7, 0.9, 1)); Audio.play("card_rare")
func _kill(e, h: Hit) -> void:
	give("first")
	if h and h.source == "slam":
		if Game.run.time - _slam_t > 0.6: _slam = 0
		_slam += 1; if _slam >= 4: give("slam")
	if e.is_boss and h and h.source == "melee": give("punch")
func _mite(_p: Vector3, _h: Hit) -> void: _mites += 1; if _mites == 500: give("mites")
func _was_hurt(_a: float, _p: Vector3) -> void: _hurt = true
func _parry(_p: Vector3, c: int) -> void: if c >= 5: give("parry5")
func _slammed(_p: Vector3, _k: float) -> void: _slam = 0; _slam_t = Game.run.time
func _room(_s: int, _r: int, kind: String) -> void:
	_hurt = false; _room_t = Game.run.time; _fight = kind != "shop"
	if Game.run.loop > 0: give("loop")
func _clear() -> void:
	if not _fight: return
	if not _hurt: give("clean")
	if get_parent().hp < 10.0: give("edge")
	if Game.run.time - _room_t < 40.0: give("quick")
func _boss(_b) -> void:
	_wardens += 1; give("warden1")
	if _wardens >= 3: give("warden3")
	if not _hurt: give("cleanboss")
func _upgrade(id: String, _n: int) -> void:
	if id.begins_with("evolve:"): give("evolve")
	var total := 0; var legends := 0; var bad := 0
	for k in Game.run.upgrades:
		total += Game.run.upgrades[k]
		if UpgradeDB.LIST.has(k): legends += int(UpgradeDB.LIST[k].rarity == 3); bad += int(UpgradeDB.LIST[k].rarity == 4)
	if total >= 30: give("hoard")
	if legends >= 3: give("legends")
	if bad >= 3: give("corrupt")
	var found: int = Save.meta.seen.keys().filter(func(k): return k.begins_with("syn:")).size()
	if found >= 1: give("synergy")
	if found >= 8: give("synergy8")
func _end(won: bool) -> void:
	if won:
		give("win")
		if Game.run.collapse >= 3: give("collapse3")
	if Save.meta.kills >= 10000: give("genocide")
func _physics_process(d: float) -> void:
	if not Game.playing(): return
	var p: Player = get_parent(); _air = 0.0 if p.is_on_floor() else _air + d; _t -= d
	if _air > 15.0 and not p.wallrunning and not Game.arena == null: give("air")
	if _t > 0.0: return
	_t = 0.5
	if p.velocity.length() >= 50.0: give("speed")
	if Style.rank >= 5: give("rank")
	if Style.combo >= 60: give("combo")
	if Game.run.parries >= 25: give("parry")
	if Game.run.credits >= 800: give("rich")
	if Effects.of(p).stat_best_boom >= 20: give("bigboom")
