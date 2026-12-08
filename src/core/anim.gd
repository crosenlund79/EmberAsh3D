class_name Anim
extends RefCounted
## Procedural animation library for the shared rig. A pose is bone -> Euler
## rotation (radians) plus "_bob" (hip height offset). Every pose is a small
## function of time and the character's proportions, so one set serves all
## builds (a halfling and a half-orc walk with the same code) in both styles.
## Conventions: limb bones hang down -Y; -x rotation swings a limb forward;
## +z moves the left arm outward, -z the right arm.

const BONES := ["hips", "spine", "head", "cape", "ua_l", "fa_l", "hand_l", "ua_r", "fa_r", "hand_r",
	"th_l", "sh_l", "ft_l", "th_r", "sh_r", "ft_r"]


static func base() -> Dictionary:
	var p := {}
	for b in BONES:
		p[b] = Vector3.ZERO
	p["_bob"] = 0.0
	p["ua_l"] = Vector3(0.05, 0, 0.08)
	p["ua_r"] = Vector3(0.05, 0, -0.08)
	p["fa_l"] = Vector3(-0.18, 0, 0)
	p["fa_r"] = Vector3(-0.18, 0, 0)
	p["cape"] = Vector3(0.06, 0, 0)
	return p


## a: actor (Sim.Actor); t: seconds in the current activity; ph: personal phase.
static func target(state: String, a, t: float) -> Dictionary:
	var p := base()
	var ph: float = a.phase
	match state:
		"walk":
			_walk(p, a.walk_phase)
		"hammer":
			_hammer(p, t)
		"heat":
			_heat(p, t, ph)
		"grind":
			_grind(p, t)
		"inspect":
			_inspect(p, t, ph)
		"try":
			_try(p, t, ph)
		"talk":
			_talk(p, t, ph)
		"watch":
			_watch(p, t, ph)
		_:
			_idle(p, t, ph)
	if state != "walk":
		# hands holding a weapon point it down-forward when not in use
		if a.holds_main and state in ["idle", "watch", "talk", "inspect"]:
			p["hand_r"] = Vector3(1.05, 0, 0)
			p["ua_r"] = Vector3(-0.05, 0, -0.12)
			p["fa_r"] = Vector3(-0.35, 0, 0)
		elif a.holds_main and state == "walk":
			p["hand_r"] = Vector3(1.1, 0, 0)
	elif a.holds_main:
		p["hand_r"] = Vector3(1.1, 0, 0)
	if a.upright_left and state in ["idle", "walk", "watch", "talk", "inspect"]:
		p["ua_l"] = Vector3(-0.15, 0, 0.12)
		p["fa_l"] = Vector3(-0.55, 0, 0)
		p["hand_l"] = Vector3(0.55, 0, 0)
	return p


static func _idle(p: Dictionary, t: float, ph: float) -> void:
	p["spine"] = Vector3(0.025 * sin(t * 1.7 + ph), 0.04 * sin(t * 0.3 + ph), 0)
	p["head"] = Vector3(0.05 * sin(t * 0.45 + ph), 0.35 * sin(t * 0.27 + ph * 2.0), 0)
	p["hips"] = Vector3(0, 0, 0.025 * sin(t * 0.4 + ph))
	p["th_l"] = Vector3(0, 0, 0.03 - 0.025 * sin(t * 0.4 + ph))
	p["th_r"] = Vector3(0, 0, -0.03 - 0.025 * sin(t * 0.4 + ph))
	p["ua_l"] = Vector3(0.04, 0, 0.09 + 0.02 * sin(t * 1.7 + ph))
	p["ua_r"] = Vector3(0.04, 0, -0.09 - 0.02 * sin(t * 1.7 + ph))
	p["_bob"] = -0.004 * (1.0 + sin(t * 1.7 + ph))


## Forward swing of a thigh over the walk cycle (radians, + = forward), for
## the left leg; the right leg is half a cycle later. Same extremes and timing
## as Pilot 001's 0.5 * sin(f), but the stance half moves the planted foot
## back at a CONSTANT rate relative to the hips (the body moves at constant
## speed, so the foot stays put), and the swing half eases forward. With the
## sine, the planted foot moved back slowly at heel strike and toe-off and
## about 1.6x the average speed mid-stance: it slid whatever the stride
## (Operation 003, the "gliding" playtest note).
const SWING := 0.5

static func leg_angle(f: float) -> float:
	var x := fposmod(f, TAU)
	var k := sin(SWING)
	if x >= PI * 0.5 and x < PI * 1.5:
		# stance: ankle position (about leg * sin(angle)) linear in phase
		var t := (x - PI * 0.5) / PI
		return asin(k * (1.0 - 2.0 * t))
	var t := fposmod(x + PI * 0.5, TAU) / PI
	return lerpf(-SWING, SWING, smoothstep(0.0, 1.0, t))


static func _walk(p: Dictionary, f: float) -> void:
	var s := sin(f)
	var c := cos(f)
	p["th_l"] = Vector3(-leg_angle(f), 0, 0.02)
	p["th_r"] = Vector3(-leg_angle(f + PI), 0, -0.02)
	p["sh_l"] = Vector3(0.08 + 0.75 * maxf(0.0, c), 0, 0)
	p["sh_r"] = Vector3(0.08 + 0.75 * maxf(0.0, -c), 0, 0)
	p["ft_l"] = Vector3(-0.2 * s + 0.1, 0, 0)
	p["ft_r"] = Vector3(0.2 * s + 0.1, 0, 0)
	p["ua_l"] = Vector3(0.42 * s, 0, 0.08)
	p["ua_r"] = Vector3(-0.42 * s, 0, -0.08)
	p["fa_l"] = Vector3(-0.35 - 0.15 * maxf(0.0, -s), 0, 0)
	p["fa_r"] = Vector3(-0.35 - 0.15 * maxf(0.0, s), 0, 0)
	p["spine"] = Vector3(0.07, 0.09 * s, 0)
	p["hips"] = Vector3(0, -0.07 * s, 0.025 * c)
	p["head"] = Vector3(-0.04, -0.06 * s, 0)
	p["cape"] = Vector3(0.28 + 0.06 * sin(f * 2.0), 0, 0)
	p["_bob"] = -0.035 + 0.035 * absf(c)


static func _hammer(p: Dictionary, t: float) -> void:
	var T := 1.2
	var x := fposmod(t, T) / T
	var ua := 0.0
	var fa := 0.0
	var hd := 0.0
	var sp := 0.0
	if x < 0.58:
		var k := smoothstep(0.0, 0.58, x)
		ua = lerpf(-0.55, -2.35, k)
		fa = lerpf(-1.0, -1.15, k)
		hd = lerpf(0.45, -0.35, k)
		sp = lerpf(0.22, 0.02, k)
	elif x < 0.68:
		var k := (x - 0.58) / 0.1
		k = k * k
		ua = lerpf(-2.35, -0.5, k)
		fa = lerpf(-1.15, -1.0, k)
		hd = lerpf(-0.35, 0.5, k)
		sp = lerpf(0.02, 0.26, k)
	else:
		var k := smoothstep(0.68, 1.0, x)
		ua = lerpf(-0.5, -0.55, k) + 0.04 * sin(k * PI)
		fa = -1.0
		hd = lerpf(0.5, 0.45, k)
		sp = lerpf(0.26, 0.22, k)
	p["ua_r"] = Vector3(ua, 0.1, -0.12)
	p["fa_r"] = Vector3(fa, 0, 0)
	p["hand_r"] = Vector3(hd, 0, 0)
	p["spine"] = Vector3(sp, -0.1, 0)
	p["head"] = Vector3(0.32 - sp * 0.4, 0.1, 0)
	p["ua_l"] = Vector3(-0.72, 0, -0.18)
	p["fa_l"] = Vector3(-0.8, 0, 0)
	p["hand_l"] = Vector3(0.75, 0, 0)
	p["th_l"] = Vector3(-0.08, 0, 0.09)
	p["th_r"] = Vector3(0.12, 0, -0.09)
	p["sh_l"] = Vector3(0.12, 0, 0)
	p["sh_r"] = Vector3(0.1, 0, 0)
	p["_bob"] = -0.02 - 0.012 * sp


static func strike_phase(t: float) -> float:
	return fposmod(t, 1.2) / 1.2


static func _heat(p: Dictionary, t: float, ph: float) -> void:
	p["spine"] = Vector3(0.2, 0.05, 0)
	p["head"] = Vector3(0.25, 0.05 * sin(t * 0.7), 0)
	p["ua_l"] = Vector3(-0.95 + 0.05 * sin(t * 1.3), 0, -0.1)
	p["fa_l"] = Vector3(-0.5, 0, 0)
	p["hand_l"] = Vector3(0.9, 0, 0)
	p["ua_r"] = Vector3(0.1, 0, -0.15)
	p["fa_r"] = Vector3(-0.4, 0, 0)
	p["hand_r"] = Vector3(1.0, 0, 0)
	p["th_l"] = Vector3(-0.25, 0, 0.05)
	p["sh_l"] = Vector3(0.3, 0, 0)
	p["th_r"] = Vector3(0.1, 0, -0.05)
	p["_bob"] = -0.02


static func _grind(p: Dictionary, t: float) -> void:
	var w := sin(t * 3.4)
	p["spine"] = Vector3(0.3, 0, 0)
	p["head"] = Vector3(0.32, 0, 0)
	p["ua_l"] = Vector3(-0.85 + 0.06 * w, 0, -0.32)
	p["ua_r"] = Vector3(-0.85 + 0.06 * w, 0, 0.32)
	p["fa_l"] = Vector3(-0.7, 0, 0)
	p["fa_r"] = Vector3(-0.7, 0, 0)
	p["hand_r"] = Vector3(0.95, 0, 0)
	p["hand_l"] = Vector3(0.6, 0, 0)
	var tr := sin(t * 4.2)
	p["th_r"] = Vector3(-0.35 + 0.18 * tr, 0, -0.04)
	p["sh_r"] = Vector3(0.45 + 0.15 * tr, 0, 0)
	p["th_l"] = Vector3(0.05, 0, 0.05)
	p["_bob"] = -0.01


static func _inspect(p: Dictionary, t: float, ph: float) -> void:
	_idle(p, t, ph)
	p["spine"] = Vector3(0.12, 0.05 * sin(t * 0.5 + ph), 0)
	p["head"] = Vector3(0.22, 0.28 * sin(t * 0.55 + ph), 0.06)
	p["ua_r"] = Vector3(-0.45, 0, 0.12)
	p["fa_r"] = Vector3(-2.05, 0, 0)
	p["hand_r"] = Vector3(0.3, 0, 0)
	p["ua_l"] = Vector3(-0.3, 0, -0.22)
	p["fa_l"] = Vector3(-1.45, 0, 0)


static func _try(p: Dictionary, t: float, ph: float) -> void:
	_idle(p, t, ph)
	var x := fposmod(t, 7.0)
	if x < 3.0:
		# hold the weapon up and look it over
		p["ua_r"] = Vector3(-0.55, 0, -0.05)
		p["fa_r"] = Vector3(-1.25 + 0.1 * sin(t * 1.5), 0, 0)
		p["hand_r"] = Vector3(-0.1 + 0.25 * sin(t * 0.9), 0.3 * sin(t * 1.3), 0)
		p["head"] = Vector3(0.1, -0.2, 0)
	else:
		# a couple of test swings
		var s := fposmod(x - 3.0, 2.0) / 2.0
		var k := smoothstep(0.35, 0.55, s) - smoothstep(0.75, 1.0, s)
		p["ua_r"] = Vector3(lerpf(-2.0, -0.6, k), 0, lerpf(-0.7, 0.25, k))
		p["fa_r"] = Vector3(lerpf(-0.9, -0.3, k), 0, 0)
		p["hand_r"] = Vector3(lerpf(-0.6, 0.4, k), 0, 0)
		p["spine"] = Vector3(0.1, lerpf(-0.35, 0.35, k), 0)
		p["th_l"] = Vector3(-0.3, 0, 0.08)
		p["sh_l"] = Vector3(0.2, 0, 0)
		p["th_r"] = Vector3(0.2, 0, -0.08)


static func _talk(p: Dictionary, t: float, ph: float) -> void:
	_idle(p, t, ph)
	p["ua_r"] = Vector3(-0.35 - 0.25 * sin(t * 2.1 + ph), 0, -0.18)
	p["fa_r"] = Vector3(-1.1 - 0.35 * sin(t * 2.9 + ph), 0, 0)
	p["hand_r"] = Vector3(-0.2, 0, 0.3 * sin(t * 2.0))
	p["ua_l"] = Vector3(-0.15 - 0.12 * sin(t * 1.6 + ph + 1.0), 0, 0.15)
	p["fa_l"] = Vector3(-0.8, 0, 0)
	p["head"] = Vector3(0.05 * sin(t * 3.0), 0.1 * sin(t * 0.8 + ph), 0.05 * sin(t * 1.1))


static func _watch(p: Dictionary, t: float, ph: float) -> void:
	_idle(p, t, ph)
	p["ua_l"] = Vector3(-0.38, 0, -0.06)
	p["ua_r"] = Vector3(-0.38, 0, 0.06)
	p["fa_l"] = Vector3(-1.75, -0.35, 0)
	p["fa_r"] = Vector3(-1.75, 0.35, 0)
	p["hips"] = Vector3(0, 0, 0.045)
	p["th_l"] = Vector3(-0.05, 0, 0.0)
	p["th_r"] = Vector3(0.0, 0, -0.1)
	p["head"] = Vector3(0.06, 0.12 * sin(t * 0.4 + ph), -0.04)
