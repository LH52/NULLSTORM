class_name Mod extends RefCounted
## One upgrade at work. Subclasses (upgrades/mods/*.gd, the class is named like the upgrade id) just write the hooks they need:
## taken() first() before(t, h) hit(t, h) kill(e, h) mite(pos, h) fire(w, alt) volley(w, alt, shots) shot(s) tick(d) draw(d) hurt(amount, from)
## dash(pos, dir) land(speed) jump(kind) slam(pos, power) parry(pos, n) melee(pos) hook(point, target) wall(on) slide(on) focus(on) od() od_end() rank(r)
## beat(i) bar(i) room(kind) clear() wave(i) spawn(e) boom(pos, radius, dmg, color, depth, id) foeshot(s, dist) credits(n) arc(t, dmg, depth) gone()
var m: Effects
var p: Player
var s: Stats
var id := ""
var n := 0                    ## stacks
var prio := 0                 ## order inside a hook, low first
