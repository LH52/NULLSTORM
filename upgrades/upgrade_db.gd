class_name UpgradeDB
## Every upgrade: {title, text, rarity 0 common 1 rare 2 epic 3 legendary 4 corrupted, tags, max, icon, stats, needs}
## stats: [[add|pct|mul, key, amount]] per stack. Behavior: a class with the same name in upgrades/mods/*.gd
## Numbers written as "60 damage" grow with the depth (Effects.flat); card() shows the current number.
const RARITY_COLORS := [Color(0.55, 0.85, 1), Color(0.2, 0.5, 1), Color(0.95, 0.2, 1), Color(1, 0.75, 0.15), Color(1, 0.05, 0.3)]
const LIST := {
	# ---- plain numbers ----
	"damage": {"title": "RAW POWER", "text": "+18% damage.", "rarity": 0, "tags": ["damage"], "max": 99, "icon": "bullet", "stats": [["pct", "damage", 0.18]]},
	"firerate": {"title": "TRIGGER STORM", "text": "+14% fire rate.", "rarity": 0, "tags": ["damage", "heat"], "max": 99, "icon": "bullet", "stats": [["pct", "fire_rate", 0.14]]},
	"speed": {"title": "AFTERBURN", "text": "+12% movement speed.", "rarity": 0, "tags": ["move"], "max": 6, "icon": "boot", "stats": [["pct", "speed", 0.12]]},
	"crit": {"title": "DEADEYE", "text": "+9% critical chance.", "rarity": 0, "tags": ["crit"], "max": 8, "icon": "eye", "stats": [["add", "crit_chance", 0.09]]},
	"critdmg": {"title": "SKULLCRACKER", "text": "+45% critical damage.", "rarity": 0, "tags": ["crit"], "max": 8, "icon": "skull", "stats": [["add", "crit_mult", 0.45]]},
	"hp": {"title": "THICK SOUL", "text": "+25 max health, and heal 25.", "rarity": 0, "tags": ["guard"], "max": 8, "icon": "heart", "stats": [["add", "max_hp", 25.0]]},
	"armor": {"title": "CHROME SKIN", "text": "+20 armor: about 17% less damage taken.", "rarity": 0, "tags": ["guard"], "max": 5, "icon": "shield", "stats": [["add", "armor", 20.0]]},
	"regen": {"title": "NANO BLOOD", "text": "+1.2 health per second.", "rarity": 0, "tags": ["guard"], "max": 5, "icon": "heart", "stats": [["add", "regen", 1.2]]},
	"vampire": {"title": "VAMPIRE ROUNDS", "text": "+1% of your damage comes back as health.", "rarity": 1, "tags": ["guard", "blood"], "max": 4, "icon": "heart", "stats": [["add", "lifesteal", 0.01]]},
	"shield": {"title": "AEGIS LOOP", "text": "+30 shield that grows back.", "rarity": 1, "tags": ["guard"], "max": 4, "icon": "shield", "stats": [["add", "shield_max", 30.0]]},
	"area": {"title": "BIG BANG THEORY", "text": "+20% size of explosions, novas and suns.", "rarity": 0, "tags": ["boom"], "max": 6, "icon": "bomb", "stats": [["pct", "area", 0.2]]},
	"element": {"title": "BAD CHEMISTRY", "text": "+25% element damage, statuses last 20% longer.", "rarity": 0, "tags": ["fire", "ice", "shock", "void"], "max": 6, "icon": "flame", "stats": [["pct", "element_damage", 0.25], ["pct", "duration", 0.2]]},
	"cool": {"title": "COLD BARREL", "text": "-18% heat per shot.", "rarity": 0, "tags": ["heat"], "max": 4, "icon": "ice", "stats": [["mul", "heat", 0.82]]},
	"barrels": {"title": "ONE MORE BARREL", "text": "+1 projectile per shot, -10% damage.", "rarity": 2, "tags": ["bullets"], "max": 5, "icon": "bullet", "stats": [["add", "shot_count", 1.0], ["mul", "damage", 0.9]]},
	"pierce": {"title": "NEEDLEPOINT", "text": "Shots pierce 1 more enemy. +6% damage.", "rarity": 0, "tags": ["bullets"], "max": 5, "icon": "bullet", "stats": [["add", "pierce", 1.0], ["pct", "damage", 0.06]]},
	"bounce": {"title": "RUBBER REALITY", "text": "Projectiles bounce 2 more times. +8% damage.", "rarity": 0, "tags": ["bullets"], "max": 4, "icon": "bullet", "stats": [["add", "bounce", 2.0], ["pct", "damage", 0.08]]},
	"homing": {"title": "SMART BULLETS, DUMB TARGETS", "text": "Projectiles curve toward enemies.", "rarity": 1, "tags": ["bullets"], "max": 4, "icon": "eye", "stats": [["add", "homing", 1.8]]},
	"airjump": {"title": "MOON BOOTS", "text": "+1 air jump, +10% jump height.", "rarity": 0, "tags": ["move"], "max": 4, "icon": "boot", "stats": [["add", "air_jumps", 1.0], ["pct", "jump", 0.1]]},
	"dash": {"title": "THIRD STEP", "text": "+1 dash, +15% dash recharge.", "rarity": 1, "tags": ["move"], "max": 4, "icon": "boot", "stats": [["add", "dashes", 1.0], ["pct", "dash_recharge", 0.15]]},
	"focusmax": {"title": "DEEP BREATH", "text": "+35% Focus, and it refills 25% faster.", "rarity": 0, "tags": ["time"], "max": 4, "icon": "clock", "stats": [["pct", "focus_max", 0.35], ["pct", "focus_gain", 0.25]]},
	"luck": {"title": "FOUR-LEAF NEBULA", "text": "+1 luck: rarer upgrades, likelier effects.", "rarity": 1, "tags": ["luck"], "max": 5, "icon": "dice", "stats": [["add", "luck", 1.0], ["pct", "proc", 0.1]]},
	# ---- movement is violence ----
	"blackdash": {"title": "BLACK LIGHTNING", "text": "Dashes leave black lightning for 3 s: 24 damage, 4 times per second.", "rarity": 1, "tags": ["move", "shock", "void"], "max": 3, "icon": "bolt"},
	"kinetic": {"title": "SPEED KILLS", "text": "+1.3% damage for each m/s you move.", "rarity": 1, "tags": ["move", "damage"], "max": 4, "icon": "boot"},
	"inherit": {"title": "INHERITED SIN", "text": "Projectiles inherit your velocity. Moving at your target: up to +50% damage.", "rarity": 1, "tags": ["move", "bullets"], "max": 2, "icon": "bullet"},
	"wallcharge": {"title": "STATIC CLING", "text": "Wall-running charges you. Leaving the wall: nova of 70 damage per second charged.", "rarity": 1, "tags": ["move", "shock"], "max": 3, "icon": "bolt"},
	"crater": {"title": "METEOR BOOTS", "text": "Landing makes a shockwave: 40 damage, up to x3 with fall speed.", "rarity": 1, "tags": ["move", "slam", "boom"], "max": 4, "icon": "wave"},
	"hotsoles": {"title": "HOT SOLES", "text": "Sliding paints the floor with fire: 30 damage per second.", "rarity": 0, "tags": ["move", "fire"], "max": 3, "icon": "flame"},
	"decoy": {"title": "AFTERIMAGE", "text": "Each dash leaves a you that explodes after 1 s: 75 damage.", "rarity": 1, "tags": ["move", "boom", "clone"], "max": 3, "icon": "ghost"},
	"harpoon": {"title": "HARPOON HEART", "text": "Grappling drags enemies to the hook, then bursts: 90 damage.", "rarity": 1, "tags": ["move", "gravity"], "max": 3, "icon": "hook"},
	"airtime": {"title": "NO FLOOR, NO LAW", "text": "+9% damage per second in the air, up to 5 s.", "rarity": 0, "tags": ["move", "damage"], "max": 4, "icon": "wing"},
	"phase": {"title": "THROUGH, NOT AROUND", "text": "Dashing through enemies: 85 damage each, and the first gives the dash back.", "rarity": 2, "tags": ["move", "melee"], "max": 2, "icon": "ghost"},
	"bunny": {"title": "BUNNY APOCALYPSE", "text": "Every jump fires 6 homing stars: 14 damage each.", "rarity": 1, "tags": ["move", "bullets"], "max": 3, "icon": "star"},
	"redline": {"title": "REDLINE", "text": "Faster than 24 m/s: no heat and +35% fire rate.", "rarity": 2, "tags": ["move", "heat"], "max": 1, "icon": "boot"},
	"sonic": {"title": "SONIC BOOM", "text": "Breaking 26 m/s releases a boom: 90 damage in 12 m. Every 2 s.", "rarity": 2, "tags": ["move", "boom"], "max": 3, "icon": "wave"},
	# ---- elements and reactions ----
	"ignite": {"title": "ARSON", "text": "30% chance to burn for 40% of the hit, per second, 3 s. Stacks.", "rarity": 0, "tags": ["fire"], "max": 4, "icon": "flame"},
	"frost": {"title": "ABSOLUTE ZERO", "text": "25% chance to chill. 3 chills freeze solid for 1.6 s.", "rarity": 0, "tags": ["ice"], "max": 4, "icon": "ice"},
	"shatter": {"title": "SHATTERPOINT", "text": "Chilled enemies burst on death: 10 ice shards, 22 damage each.", "rarity": 1, "tags": ["ice", "boom"], "max": 3, "icon": "ice", "needs": ["frost", "prism"]},
	"livewire": {"title": "LIVEWIRE", "text": "20% chance: lightning jumps to 3 more enemies for 45% of the hit.", "rarity": 0, "tags": ["shock"], "max": 5, "icon": "bolt"},
	"voidmark": {"title": "KISS OF THE VOID", "text": "Hits mark: +12% damage taken. Every 5th mark detonates for 250%.", "rarity": 1, "tags": ["void"], "max": 3, "icon": "hole"},
	"steam": {"title": "THERMAL SHOCK", "text": "An enemy that burns and is chilled explodes: 110 damage. Uses up both.", "rarity": 1, "tags": ["fire", "ice", "boom"], "max": 3, "icon": "bomb", "needs": ["ignite", "frost", "prism", "bleedall", "hotsoles"]},
	"plasma": {"title": "PLASMA STORM", "text": "Lightning sets enemies on fire. If they already burn: explosion for 80% of it.", "rarity": 2, "tags": ["fire", "shock", "boom"], "max": 2, "icon": "bolt", "needs": ["livewire", "wallcharge", "teslacoffin"]},
	"superconduct": {"title": "SUPERCONDUCTOR", "text": "Lightning can chill. On chilled enemies: double damage and 3 more jumps.", "rarity": 2, "tags": ["ice", "shock"], "max": 2, "icon": "bolt", "needs": ["livewire", "wallcharge"]},
	"wildfire": {"title": "WILDFIRE", "text": "Burning enemies pass their whole fire to 3 others when they die.", "rarity": 1, "tags": ["fire"], "max": 2, "icon": "flame", "needs": ["ignite", "prism", "bleedall", "hotsoles", "meltdown", "vent"]},
	"prism": {"title": "PRISM CORE", "text": "Every shot picks a random element and applies its status at 20%.", "rarity": 2, "tags": ["fire", "ice", "shock", "void"], "max": 1, "icon": "star", "stats": [["pct", "element_damage", 0.15]]},
	"entropy": {"title": "ENTROPY", "text": "+15% damage for each different status on the target.", "rarity": 1, "tags": ["fire", "ice", "shock", "void"], "max": 4, "icon": "hole"},
	# ---- explosions ----
	"volatile": {"title": "VOLATILE CORPSES", "text": "30% of kills explode for 35% of the victim's health.", "rarity": 0, "tags": ["boom"], "max": 3, "icon": "bomb"},
	"cluster": {"title": "CLUSTER HEARTS", "text": "Explosions throw 3 bomblets: 25% damage each.", "rarity": 2, "tags": ["boom"], "max": 2, "icon": "bomb", "needs": ["volatile", "allbomb", "sticky", "rocketround", "steam", "plasma", "decoy", "harpoon", "knuckle", "maw", "onepunch", "thundergod", "solarsystem", "weapon:blast"]},
	"aftershock": {"title": "SAY IT TWICE", "text": "Explosions happen again 0.4 s later at 50% damage.", "rarity": 2, "tags": ["boom"], "max": 2, "icon": "bomb", "needs": ["volatile", "allbomb", "sticky", "rocketround", "steam", "plasma", "decoy", "harpoon", "knuckle", "maw", "onepunch", "thundergod", "solarsystem", "weapon:blast"]},
	"rocketround": {"title": "WRONG AMMUNITION", "text": "Every 9th shot is also a rocket: 60 damage.", "rarity": 1, "tags": ["boom", "bullets"], "max": 3, "icon": "bomb"},
	"sticky": {"title": "STICKY SITUATION", "text": "Criticals plant a charge. 1 s later: 90% of that hit, in 5 m.", "rarity": 1, "tags": ["crit", "boom"], "max": 3, "icon": "bomb"},
	"chainletter": {"title": "CHAIN LETTER", "text": "Each explosion within 2 s of another: +6% explosion size and damage, up to +60%.", "rarity": 1, "tags": ["boom"], "max": 2, "icon": "bomb", "needs": ["volatile", "allbomb", "sticky", "rocketround", "steam", "plasma", "decoy", "harpoon", "knuckle", "maw", "onepunch", "thundergod", "solarsystem", "weapon:blast"]},
	# ---- bullets with opinions ----
	"split": {"title": "MITOSIS", "text": "Hits split off 2 shards that seek others: 30% damage.", "rarity": 1, "tags": ["bullets"], "max": 3, "icon": "bullet"},
	"boomerang": {"title": "COME BACK", "text": "Hits send back a disc that cuts through up to 4 more enemies: 45% damage.", "rarity": 1, "tags": ["bullets"], "max": 2, "icon": "bullet"},
	"holding": {"title": "HOLDING PATTERN", "text": "20% of shots leave a copy in your orbit. After 3 s it goes hunting.", "rarity": 2, "tags": ["bullets", "moon"], "max": 3, "icon": "moon"},
	"pinball": {"title": "PINBALL WIZARD", "text": "+2 bounces. Each bounce seeks an enemy and adds 40% damage.", "rarity": 2, "tags": ["bullets"], "max": 2, "icon": "bullet", "stats": [["add", "bounce", 2.0]]},
	"snowball": {"title": "SNOWBALL EFFECT", "text": "The farther the target, the harder the hit: +1.5% per metre, up to +90%.", "rarity": 0, "tags": ["bullets", "ice"], "max": 3, "icon": "bullet"},
	"holeround": {"title": "EVENT ROUNDS", "text": "Every 30th hit opens a small black hole for 2 s.", "rarity": 2, "tags": ["bullets", "gravity", "void"], "max": 3, "icon": "hole"},
	# ---- friends ----
	"echo": {"title": "ECHO", "text": "Your ghost repeats your last 3 seconds of shooting at 45% damage.", "rarity": 2, "tags": ["clone", "bullets", "time"], "max": 3, "icon": "ghost"},
	"moon": {"title": "LITTLE MOON", "text": "A moon orbits you and hits for 34 damage.", "rarity": 1, "tags": ["moon", "gravity"], "max": 6, "icon": "moon"},
	"tidal": {"title": "TIDAL LOCK", "text": "Moons spin twice as fast, and eat enemy bullets.", "rarity": 2, "tags": ["moon", "guard"], "max": 1, "icon": "moon", "needs": ["moon", "solarsystem"]},
	"deathstar": {"title": "THAT'S NO MOON", "text": "Each moon fires a laser every 2 s: 45 damage.", "rarity": 2, "tags": ["moon"], "max": 2, "icon": "moon", "needs": ["moon", "solarsystem"]},
	"turncoat": {"title": "TURNCOAT", "text": "15% of kills rise as your ghosts and fight for 10 s.", "rarity": 2, "tags": ["summon", "void"], "max": 3, "icon": "ghost"},
	"virus": {"title": "MIND VIRUS", "text": "4% chance to infect: for 7 s its bullets hunt its own friends.", "rarity": 2, "tags": ["summon"], "max": 3, "icon": "bug"},
	"pets": {"title": "PET SWARM", "text": "Kills hatch a pet mite, up to 14. They bite for 9 damage.", "rarity": 1, "tags": ["summon"], "max": 4, "icon": "bug"},
	"wingman": {"title": "WINGMAN", "text": "A drone shoots what you look at: 13 damage, twice per second.", "rarity": 1, "tags": ["summon", "bullets"], "max": 4, "icon": "wing"},
	# ---- gravity ----
	"tinyhole": {"title": "TINY APOCALYPSE", "text": "10% of kills open a black hole: 40 damage per second for 2.5 s.", "rarity": 2, "tags": ["gravity", "void"], "max": 3, "icon": "hole"},
	"liftoff": {"title": "LIFTOFF", "text": "20% of hits toss walkers into the air. +35% damage to anything airborne.", "rarity": 1, "tags": ["gravity"], "max": 2, "icon": "wing"},
	"lens": {"title": "GRAVITY LENS", "text": "Enemy bullets within 9 m bend away from you.", "rarity": 1, "tags": ["gravity", "guard"], "max": 2, "icon": "hole"},
	# ---- time ----
	"nottoday": {"title": "NOT TODAY", "text": "Focus freezes bullets within 20 m. When it ends they turn around: x3 damage.", "rarity": 2, "tags": ["time", "parry"], "max": 2, "icon": "clock"},
	"stolen": {"title": "STOLEN SECONDS", "text": "Kills refill 6% Focus. +20% damage in Focus.", "rarity": 0, "tags": ["time"], "max": 3, "icon": "clock"},
	"ctrlz": {"title": "CTRL+Z", "text": "A deadly hit rewinds you 3 s instead, with at least 40 health. Once per room.", "rarity": 2, "tags": ["time", "guard"], "max": 1, "icon": "clock"},
	"graze": {"title": "GRAZE", "text": "Bullets that barely miss you: +3% Focus and +5% damage for 4 s, up to 8 times.", "rarity": 1, "tags": ["time", "style"], "max": 3, "icon": "clock"},
	"borrowed": {"title": "BORROWED BULLETS", "text": "Shots fired in Focus hang in the air, then all strike your aim: +70% damage.", "rarity": 2, "tags": ["time", "bullets"], "max": 2, "icon": "clock"},
	# ---- parry, slam, fists ----
	"interest": {"title": "WITH INTEREST", "text": "Parried bullets bring 2 friends each.", "rarity": 1, "tags": ["parry", "bullets"], "max": 3, "icon": "shield"},
	"nope": {"title": "NOPE", "text": "A parry releases a shock nova: 110 damage in 11 m.", "rarity": 1, "tags": ["parry", "shock"], "max": 3, "icon": "shield"},
	"riposte": {"title": "RIPOSTE", "text": "+45% damage for 5 s after a parry.", "rarity": 0, "tags": ["parry", "damage"], "max": 3, "icon": "shield"},
	"guardian": {"title": "GUARDIAN REFLEX", "text": "Every 6 s, a bullet about to hit you parries itself.", "rarity": 2, "tags": ["parry", "guard"], "max": 3, "icon": "shield"},
	"tectonic": {"title": "TECTONIC", "text": "Slams send out 2 more waves, each wider: 34 damage.", "rarity": 1, "tags": ["slam", "boom"], "max": 3, "icon": "wave"},
	"gravedigger": {"title": "GRAVEDIGGER", "text": "Slam and melee kills give back a dash and 4 health.", "rarity": 1, "tags": ["slam", "melee", "guard"], "max": 2, "icon": "skull"},
	"knuckle": {"title": "KNUCKLE NOVA", "text": "+30% melee damage. Punches explode: 70 damage.", "rarity": 1, "tags": ["melee", "boom"], "max": 3, "icon": "fist", "stats": [["pct", "melee_damage", 0.3]]},
	"homerun": {"title": "HOME RUN", "text": "Punched enemies fly and hit everything on the way: 60 damage.", "rarity": 1, "tags": ["melee"], "max": 2, "icon": "fist"},
	"execute": {"title": "EXECUTIONER", "text": "Melee and slams kill anything under 30% health. +25% slam damage.", "rarity": 2, "tags": ["melee", "slam"], "max": 2, "icon": "skull", "stats": [["pct", "slam_damage", 0.25]]},
	# ---- heat ----
	"meltdown": {"title": "MELTDOWN", "text": "Overheating explodes around you: 180 damage in 13 m.", "rarity": 1, "tags": ["heat", "boom", "fire"], "max": 3, "icon": "flame"},
	"hothands": {"title": "HOT HANDS", "text": "Up to +45% damage, the hotter your weapon.", "rarity": 0, "tags": ["heat", "damage"], "max": 3, "icon": "flame"},
	"vent": {"title": "EXHAUST PORT", "text": "Dashing vents your heat as a fire cone: up to 120 damage.", "rarity": 1, "tags": ["heat", "move", "fire"], "max": 2, "icon": "flame"},
	# ---- blood ----
	"lastlight": {"title": "LAST LIGHT", "text": "Up to +80% damage, the less health you have.", "rarity": 1, "tags": ["blood", "damage"], "max": 3, "icon": "heart"},
	"redmist": {"title": "RED MIST", "text": "Under 40% health: +30% speed and fire rate.", "rarity": 1, "tags": ["blood", "move"], "max": 2, "icon": "heart"},
	"invoice": {"title": "BLOOD INVOICE", "text": "Getting hurt fires 14 homing blood shards: 30 damage each.", "rarity": 0, "tags": ["blood", "bullets"], "max": 3, "icon": "heart"},
	"secondwind": {"title": "SECOND WIND", "text": "Kills under 40% health heal 3.", "rarity": 0, "tags": ["blood", "guard"], "max": 3, "icon": "heart"},
	# ---- money ----
	"goldgun": {"title": "GOLDEN GUN", "text": "+1% damage per 8 credits you carry, up to +100%.", "rarity": 2, "tags": ["money", "damage"], "max": 2, "icon": "coin"},
	"makeitrain": {"title": "MAKE IT RAIN", "text": "Kills toss 4 homing coins: 14 damage. +15% credits.", "rarity": 1, "tags": ["money", "bullets"], "max": 3, "icon": "coin", "stats": [["pct", "credits", 0.15]]},
	"insurance": {"title": "LIFE INSURANCE", "text": "Your credits pay 60% of any damage. 2 credits per health.", "rarity": 1, "tags": ["money", "guard"], "max": 1, "icon": "coin"},
	"greed": {"title": "COMPOUND INTEREST", "text": "+20% credits. Cleared rooms pay 15% of what you carry, up to 80.", "rarity": 0, "tags": ["money"], "max": 3, "icon": "coin", "stats": [["pct", "credits", 0.2], ["pct", "pickup_range", 0.4]]},
	# ---- criticals ----
	"cascade": {"title": "CRITICAL CASCADE", "text": "Criticals have a 50% chance to hit again for 70%. Repeats up to 5 times.", "rarity": 2, "tags": ["crit"], "max": 2, "icon": "eye"},
	"beyond": {"title": "BEYOND PERFECT", "text": "+8% critical chance. Each 1% above 40% adds 2.5% critical damage.", "rarity": 2, "tags": ["crit"], "max": 2, "icon": "eye", "stats": [["add", "crit_chance", 0.08]]},
	"meanstreak": {"title": "MEAN STREAK", "text": "Each kill: +1.5% critical chance, up to 24%. Getting hurt resets it.", "rarity": 1, "tags": ["crit"], "max": 2, "icon": "skull"},
	# ---- style and music ----
	"applause": {"title": "APPLAUSE", "text": "A new style rank heals 5 and releases a nova: 35 damage x rank.", "rarity": 1, "tags": ["style", "boom"], "max": 3, "icon": "crown"},
	"showoff": {"title": "SHOWOFF", "text": "+6% damage per style rank. Style grows 15% faster.", "rarity": 0, "tags": ["style", "damage"], "max": 4, "icon": "crown", "stats": [["pct", "style_gain", 0.15]]},
	"encore": {"title": "ENCORE", "text": "Kills in Overdrive extend it by 0.3 s, up to +10 s. It charges 25% faster.", "rarity": 2, "tags": ["style"], "max": 2, "icon": "crown", "stats": [["pct", "overdrive_gain", 0.25]]},
	"stormshow": {"title": "STORM OF THE CENTURY", "text": "In Overdrive lightning hits 5 enemies on each beat: 50 damage.", "rarity": 2, "tags": ["style", "shock", "music"], "max": 2, "icon": "bolt"},
	"metronome": {"title": "ON THE BEAT", "text": "Hits on the beat deal +60% damage.", "rarity": 1, "tags": ["music", "damage"], "max": 3, "icon": "note"},
	"bassdrop": {"title": "BASS DROP", "text": "Every bar of the music, a shockwave leaves you: 50 damage in 14 m.", "rarity": 1, "tags": ["music", "boom"], "max": 4, "icon": "note"},
	# ---- luck ----
	"jackpot": {"title": "JACKPOT", "text": "2% of hits deal 777% damage and pay 7 credits.", "rarity": 1, "tags": ["luck", "money", "crit"], "max": 3, "icon": "dice"},
	"roulette": {"title": "ROULETTE", "text": "Each room, something random about you is 50% better.", "rarity": 0, "tags": ["luck"], "max": 3, "icon": "dice"},
	"mystery": {"title": "MYSTERY BOX", "text": "2 random upgrades, rare or better. No refunds.", "rarity": 2, "tags": ["luck"], "max": 3, "icon": "dice"},
	# ---- legendary: the run is now about this ----
	"allbomb": {"title": "EVERYTHING IS A BOMB", "text": "Everything you kill explodes for 50% of its health. Yes, mites too.", "rarity": 3, "tags": ["boom"], "max": 1, "icon": "bomb"},
	"twosuns": {"title": "TWO SUNS", "text": "Two suns orbit you: 50 damage per second within 7 m. Kills make them grow.", "rarity": 3, "tags": ["fire", "moon", "gravity"], "max": 1, "icon": "sun"},
	"youbullet": {"title": "YOU ARE THE BULLET", "text": "Over 18 m/s your body hits for 7x your speed, and enemies can't touch you.", "rarity": 3, "tags": ["move", "melee"], "max": 1, "icon": "boot", "stats": [["pct", "speed", 0.15]]},
	"timedebt": {"title": "TIME DEBT", "text": "Damage you take is paid over 8 s instead. Each kill deletes 15% of the debt.", "rarity": 3, "tags": ["time", "guard", "blood"], "max": 1, "icon": "clock"},
	"necrostorm": {"title": "NECROSTORM", "text": "Every kill rises as your ghost for 12 s. Up to 14 of them.", "rarity": 3, "tags": ["summon", "void"], "max": 1, "icon": "ghost"},
	"mirrors": {"title": "INFINITE MIRROR", "text": "4 copies of you fly beside you and fire everything you fire: 30% damage.", "rarity": 3, "tags": ["clone", "bullets"], "max": 1, "icon": "ghost"},
	"worldstop": {"title": "THE WORLD STOPS", "text": "Overdrive stops time for everyone else. At the end, 50% of your damage hits again.", "rarity": 3, "tags": ["time", "style"], "max": 1, "icon": "clock", "stats": [["pct", "overdrive_gain", 0.3]]},
	"maw": {"title": "SINGULARITY SLAM", "text": "Slams open a huge black hole for 3.5 s, then it explodes: 400 damage.", "rarity": 3, "tags": ["slam", "gravity", "void"], "max": 1, "icon": "hole"},
	"onepunch": {"title": "ONE PUNCH", "text": "Every 3 s your punch deals x12 and the air behind the target explodes for 40 m.", "rarity": 3, "tags": ["melee", "boom"], "max": 1, "icon": "fist"},
	"perpetual": {"title": "PERPETUAL MOTION", "text": "+8 bounces, projectiles live 3x longer, +20% damage per bounce.", "rarity": 3, "tags": ["bullets"], "max": 1, "icon": "bullet", "stats": [["add", "bounce", 8.0]]},
	"thundergod": {"title": "THUNDERGOD", "text": "25% of hits call lightning from the sky: 140% damage in 4 m.", "rarity": 3, "tags": ["shock", "boom"], "max": 1, "icon": "bolt"},
	"midas": {"title": "MIDAS PROTOCOL", "text": "+50% credits. Every 100 you earn from now on: +8% damage forever.", "rarity": 3, "tags": ["money", "damage"], "max": 1, "icon": "coin", "stats": [["pct", "credits", 0.5]]},
	"fractal": {"title": "FRACTAL GUN", "text": "+2 projectiles. Projectiles split in two right away: 60% damage each.", "rarity": 3, "tags": ["bullets"], "max": 1, "icon": "star", "stats": [["add", "shot_count", 2.0]]},
	"supernova": {"title": "DIE LOUDER", "text": "Death makes you explode: 900 damage to all, full health, +50% damage. Once.", "rarity": 3, "tags": ["blood", "boom", "guard"], "max": 1, "icon": "sun"},
	"solarsystem": {"title": "SOLAR SYSTEM", "text": "+8 moons. Moons explode when they hit: 45 damage in 4 m.", "rarity": 3, "tags": ["moon", "gravity", "boom"], "max": 1, "icon": "moon"},
	# ---- corrupted: only from trials ----
	"glassgod": {"title": "GLASS GOD", "text": "x2.5 fire rate. Half your max health.", "rarity": 4, "tags": ["damage", "blood"], "max": 1, "icon": "skull", "stats": [["mul", "fire_rate", 2.5], ["mul", "max_hp", 0.5]]},
	"upsidedown": {"title": "UPSIDE DOWN", "text": "+90% damage. Every 11 s gravity flips for 1.5 s.", "rarity": 4, "tags": ["gravity", "damage"], "max": 1, "icon": "hole", "stats": [["pct", "damage", 0.9]]},
	"hyperhell": {"title": "OVERCLOCKED HELL", "text": "Double credits, +2 luck, +40% speed. Enemies are 40% faster.", "rarity": 4, "tags": ["luck", "money", "move"], "max": 1, "icon": "clock", "stats": [["mul", "credits", 2.0], ["add", "luck", 2.0], ["pct", "speed", 0.4]]},
	"friendlyfire": {"title": "FRIENDLY FIRE", "text": "Explosions deal x2.5 damage. They hurt you too.", "rarity": 4, "tags": ["boom"], "max": 1, "icon": "bomb", "needs": ["volatile", "allbomb", "sticky", "rocketround", "steam", "plasma", "decoy", "harpoon", "knuckle", "maw", "onepunch", "thundergod", "solarsystem", "weapon:blast"]},
	"bloodammo": {"title": "BLOOD FOR BULLETS", "text": "No heat, +60% fire rate. Firing drains 4 health per second.", "rarity": 4, "tags": ["blood", "heat"], "max": 1, "icon": "heart", "stats": [["mul", "heat", 0.0], ["pct", "fire_rate", 0.6]]},
	"skulldice": {"title": "SKULL DICE", "text": "Every hit deals between 0% and 400% damage. So does every hit on you, up to 250%.", "rarity": 4, "tags": ["luck", "crit"], "max": 1, "icon": "dice"},
	"leadsoul": {"title": "LEAD SOUL", "text": "x2.2 damage, +40 armor. -35% speed, one dash less.", "rarity": 4, "tags": ["damage", "slam", "guard"], "max": 1, "icon": "fist", "stats": [["mul", "damage", 2.2], ["add", "armor", 40.0], ["mul", "speed", 0.65], ["add", "dashes", -1.0]]},
	"hunted": {"title": "WANTED: YOU", "text": "Each wave brings an elite hunter. The first hunter killed per room drops an upgrade.", "rarity": 4, "tags": ["luck", "money"], "max": 1, "icon": "skull"},
	"halflife": {"title": "HALF-LIFE", "text": "Each room: +14% damage, -5% max health. Forever.", "rarity": 4, "tags": ["damage", "blood"], "max": 1, "icon": "clock"},
	"payday": {"title": "PAYDAY LOAN", "text": "+400 credits now. Fights cost 3 credits per second. Broke? Then 3 health.", "rarity": 4, "tags": ["money"], "max": 1, "icon": "coin"},
	"bleedall": {"title": "EVERYTHING BLEEDS", "text": "Kills heal 5, hits burn. In fights you lose 2.5 health per second.", "rarity": 4, "tags": ["blood", "fire"], "max": 1, "icon": "heart"},
	"jetrecoil": {"title": "JET RECOIL", "text": "x1.9 fire rate and +40% damage. Your gun throws you backwards.", "rarity": 4, "tags": ["move", "damage"], "max": 1, "icon": "boot", "stats": [["mul", "fire_rate", 1.9], ["pct", "damage", 0.4]]},
	"multiply": {"title": "THEY MULTIPLY", "text": "Kills release 3 mites. Mite kills: +1% damage until the room ends, up to +150%.", "rarity": 4, "tags": ["summon", "damage"], "max": 1, "icon": "bug"},
	"soulfoundry": {"title": "SOUL FOUNDRY", "text": "2 random legendary upgrades. -40% max health.", "rarity": 4, "tags": ["luck"], "max": 1, "icon": "skull", "stats": [["mul", "max_hp", 0.6]]},
	"lavafloor": {"title": "THE FLOOR IS HATE", "text": "x2 damage in the air. After 0.6 s on the floor you burn: 8 health per second.", "rarity": 4, "tags": ["move"], "max": 1, "icon": "flame"},
	"machone": {"title": "MACH ONE", "text": "+60% speed, +2 dashes, +40% damage. You take 75% more damage.", "rarity": 4, "tags": ["move", "damage"], "max": 1, "icon": "boot", "stats": [["pct", "speed", 0.6], ["add", "dashes", 2.0], ["pct", "damage", 0.4], ["mul", "damage_taken", 1.75]]},
}
## Hidden combos. needs: all of these ids ("a|b": one of them)
const SYNERGIES := {
	"teslacoffin": {"title": "TESLA COFFIN", "text": "Black lightning jumps to 3 more enemies.", "needs": ["blackdash", "livewire"], "color": Color(0.6, 0.3, 1)},
	"accretion": {"title": "ACCRETION DISC", "text": "Moons are twice as big. 1 in 25 moon hits opens a black hole.", "needs": ["moon|solarsystem", "tinyhole|holeround|maw"], "color": Color(0.7, 0.2, 1)},
	"frostfire": {"title": "FROSTFIRE", "text": "Burn hurts chilled enemies twice, and thermal explosions no longer use up the statuses.", "needs": ["ignite", "frost", "steam"], "color": Color(0.5, 0.9, 1)},
	"fractalloop": {"title": "STRANGE LOOP", "text": "Returning bullets leave seeking shards behind.", "needs": ["split", "boomerang"], "color": Color(0.2, 1, 0.8)},
	"paradox": {"title": "PARADOX", "text": "A second ghost, 1.5 s behind you.", "needs": ["echo", "ctrlz|nottoday|borrowed|timedebt"], "color": Color(0.5, 0.8, 1)},
	"asteroid": {"title": "HUMAN ASTEROID", "text": "Landings deal triple damage and set the crater on fire.", "needs": ["crater", "youbullet|sonic"], "color": Color(1, 0.5, 0.1)},
	"heatdeath": {"title": "HEAT DEATH", "text": "The suns flare every 3 s and blow up everything near them.", "needs": ["twosuns", "allbomb|meltdown|volatile"], "color": Color(1, 0.4, 0)},
	"capitalism": {"title": "LATE CAPITALISM", "text": "Coins explode.", "needs": ["makeitrain", "goldgun|midas"], "color": Color(1, 0.85, 0.1)},
	"badpets": {"title": "BAD DOG", "text": "Pet mites explode when they bite. Then a new one hatches.", "needs": ["pets", "volatile|allbomb|cluster"], "color": Color(0.7, 1, 0.1)},
	"nou": {"title": "NO U", "text": "Bullets you turn around come in threes.", "needs": ["nottoday", "interest|nope"], "color": Color(1, 0.9, 0.3)},
	"onehpclub": {"title": "ONE HP CLUB", "text": "Under 30% health: +25% critical chance, and hits leave you untouchable for 1.2 s.", "needs": ["lastlight", "redmist|glassgod|invoice"], "color": Color(1, 0, 0.2)},
	"reactor": {"title": "REACTOR 4", "text": "Meltdowns happen twice, leave fire and cool the weapon at once.", "needs": ["meltdown", "hothands"], "color": Color(0.6, 1, 0.2)},
	"overkill": {"title": "OVERKILL ENGINE", "text": "Critical kills throw 80% of the hit at the 2 nearest enemies.", "needs": ["cascade", "critdmg"], "color": Color(1, 0.2, 0.4)},
	"cult": {"title": "CULT LEADER", "text": "Your ghosts last twice as long and shoot twice as fast.", "needs": ["turncoat|necrostorm", "virus|pets"], "color": Color(0.8, 0.3, 1)},
	"periodic": {"title": "PERIODIC TABLE", "text": "An enemy with 3 statuses detonates: 200 damage.", "needs": ["entropy", "prism"], "color": Color(0.9, 0.9, 1)},
	"dropplanet": {"title": "DROP THE PLANET", "text": "Every 4th bass drop is 3x as strong and lifts everything off the floor.", "needs": ["bassdrop", "metronome"], "color": Color(1, 0, 0.7)},
	"machten": {"title": "MACH TEN", "text": "Sonic booms come every 0.7 s while you stay fast.", "needs": ["sonic", "kinetic"], "color": Color(0, 1, 1)},
	"airforce": {"title": "AIR FORCE", "text": "Drones fire rockets every third shot.", "needs": ["wingman", "rocketround"], "color": Color(1, 0.6, 0.2)},
}

const BLASTERS := ["swarm", "singularity", "shatter"]

static func roll(count: int, opts := {}) -> Array:       ## ids for a choice. opts: {min_rarity, tags, kind: "upgrade"|"corrupted"|"boss"}
	var kind: String = opts.get("kind", "upgrade"); var lowest: int = opts.get("min_rarity", 0); var out := []
	var tags := build_tags()
	if kind != "corrupted":
		var ev := evolutions()
		if ev and Game.rng.randf() < (1.0 if kind == "boss" else 0.6): out.append(ev[Game.rng.randi() % ev.size()])
	var fit := not tags.is_empty() and Game.rng.randf() < 0.8      # one card continues the current build
	while out.size() < count:
		var id := _pick(kind, lowest, out, opts.get("tags", []), tags if fit else {})
		if id == "": id = _pick(kind, lowest, out, [], {})
		if id == "" and lowest > 0: lowest -= 1; continue
		if id == "": break
		out.append(id); fit = false
	for i in range(out.size() - 1, 0, -1):
		var j := Game.rng.randi() % (i + 1); var x = out[i]; out[i] = out[j]; out[j] = x
	return out
static func _pick(kind: String, lowest: int, skip: Array, tags: Array, build: Dictionary) -> String:
	var luck: float = Game.player.stats.v("luck") if is_instance_valid(Game.player) else 0.0
	var d := Game.depth(); var w := [60.0, 30.0 + 4.0 * luck, 9.0 + 3.5 * luck + 0.45 * d, 1.3 + 1.1 * luck + 0.12 * d]
	if kind == "boss": w = [0.0, 0.0, 10.0, 6.0 + luck]
	var pools := [[], [], [], []]; var total := 0.0
	for id: String in LIST:
		var c: Dictionary = LIST[id]
		if (c.rarity == 4) != (kind == "corrupted") or (c.rarity < lowest and kind != "corrupted") or id in skip or not allowed(id): continue
		if tags and not c.tags.any(func(t): return t in tags): continue
		if build and not c.tags.any(func(t): return build.has(t)): continue
		pools[0 if c.rarity == 4 else c.rarity].append(id)
	for r in 4: if pools[r]: total += w[r]
	var x := Game.rng.randf() * total
	for r in 4:
		if pools[r].is_empty(): continue
		x -= w[r]
		if x > 0.0: continue
		if build:                                                # the more you have of a tag, the likelier
			var sum := 0.0; var ws := []
			for id in pools[r]:
				var q := 0.0
				for t in LIST[id].tags: q = maxf(q, build.get(t, 0.0))
				ws.append(q); sum += q
			var y := Game.rng.randf() * sum
			for i in ws.size():
				y -= ws[i]
				if y <= 0.0: return pools[r][i]
		return pools[r][Game.rng.randi() % pools[r].size()]
	for r in 4: if pools[r]: return pools[r][0]
	return ""
static func allowed(id: String) -> bool:
	var c: Dictionary = LIST[id]; var have: Dictionary = Game.run.get("upgrades", {})
	return have.get(id, 0) < c.max and (not c.has("needs") or c.needs.any(func(n): return have.has(n) or (n == "weapon:blast" and _blaster())))
static func _blaster() -> bool:                          # does a carried weapon make explosions?
	return is_instance_valid(Game.player) and Game.player.weapons.any(func(w): return BLASTERS.has(w.id))
static func build_tags() -> Dictionary:
	var out := {}
	for id in Game.run.get("upgrades", {}):
		if not LIST.has(id): continue
		for t in LIST[id].tags: out[t] = out.get(t, 0.0) + (1.0 + LIST[id].rarity) * Game.run.upgrades[id]
	return out
static func evolutions() -> Array:
	var out := []
	if is_instance_valid(Game.player):
		for w in Game.player.weapons:
			if w.level >= 5 and not w.evolved and w.has_method("evolve"): out.append("evolve:" + w.id)
	return out

static func card(id: String) -> Dictionary:               ## what the UI shows: {id,title,text,rarity,tags,stacks,max,icon,color}
	if id.begins_with("evolve:"):
		var k := id.get_slice(":", 1); var w: Dictionary = WeaponDB.LIST.get(k, {}); var e = w.get("evolve", {})
		if not e is Dictionary: e = {"text": str(e)}
		return {"id": id, "title": "EVOLVE: " + str(e.get("title", w.get("evolve_title", w.get("title", k.to_upper())))), "text": e.get("text", w.get("evolve_text", "Your weapon becomes what it always wanted to be.")), "rarity": 3, "tags": ["weapon"], "stacks": 0, "max": 1, "icon": "weapon:" + k, "color": RARITY_COLORS[3]}
	var c: Dictionary = LIST[id].duplicate(); c.id = id; c.stacks = Game.run.get("upgrades", {}).get(id, 0); c.color = RARITY_COLORS[c.rarity]
	var m := _num.search(c.text)
	if m: c.text = c.text.replace(m.get_string(), "%d damage" % roundi(float(m.get_string(1)) * Effects.scale_now()))
	return c
static var _num := RegEx.create_from_string("(?<![+%x\\d])(\\d+) damage")
static func take(id: String) -> void:
	if not is_instance_valid(Game.player): return
	var fx := Effects.of(Game.player)
	if id.begins_with("evolve:"):
		for w in Game.player.weapons:
			if w.id == id.get_slice(":", 1) and not w.evolved and w.has_method("evolve"):
				w.evolve(); w.evolved = true
				Audio.play("evolve"); FX.flash(w.color, 0.5, 0.5); Events.announce.emit(card(id).title, "", w.color)
	Game.run.upgrades[id] = Game.run.upgrades.get(id, 0) + 1
	if LIST.has(id): fx.take(id)
	Events.upgrade_taken.emit(id, Game.run.upgrades[id])
