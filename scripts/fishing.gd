extends RefCounted
# Keep the 100-point progress scale, but require only 65 old points of effort.
const RATE=.84*100.0/65.0
# The gauge gives the actual probability for the next one-second roll.
const ODDS=[0,0,2,4,7,10,15,22,30,40,55,70,85,100]
const MULTIPLIERS=[1.0,1.4,1.8,2.4,3.0]
const TURNS={"feint":[.5,1.0],"normal":[.6,.9],"quick":[.35,.5],"snap":[.16,.22]}
const EPS=0.000001

static func start(seed_value:int) -> Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	return {"key":"fish","phase":"away","left":1.0,"elapsed":0.0,"score":0.0,
		"chain":0.0,"best":0.0,"checks":0,"step":0,"rng":rng.state,"result":"",
		"kind":"","turn_time":0.0,"feints":0}

static func open_phase(phase:String) -> bool:
	return phase in ["away","suspect"]

static func valid(a:Dictionary) -> bool:
	var schema=start(1)
	for k in schema:
		if not a.has("kind") and k in ["kind","turn_time","feints"]: continue
		if not a.has(k) or typeof(a[k])!=typeof(schema[k]): return false
	if a.key!="fish" or a.result!="" or a.phase not in ["away","suspect","turn","watch"]: return false
	if a.step not in range(ODDS.size()) or a.checks<0: return false
	if not (is_finite(a.elapsed) and a.elapsed>=0 and a.score>=0 and a.score<100): return false
	# Consecutive feints can carry a streak past an entire probability cycle.
	if not (a.chain>=0 and a.best>=a.chain and a.best<=a.elapsed+EPS): return false
	if not a.has("kind"):
		return a.left>0 and a.left<=({"away":1.0,"turn":1.5,"watch":4.0}.get(a.phase,0.0))
	if a.feints<0: return false
	if a.phase=="turn":
		if not TURNS.has(a.kind): return false
		var bounds=TURNS[a.kind]
		return a.left>0 and a.left<=a.turn_time and a.turn_time>=bounds[0] and a.turn_time<=bounds[1]
	if a.kind!="" or a.turn_time!=0.0: return false
	if a.phase=="watch": return a.step==0 and a.left>0 and a.left<=2.0
	return a.left>0 and a.left<=1.0

static func upgrade(a:Dictionary):
	# Existing 0.8 saves resume paused, without redrawing a pending check.
	if a.has("kind"): return
	a.erase("exposure")
	a.merge({"kind":"","turn_time":0.0,"feints":0})
	if a.phase=="turn":
		a.step=0
		a.kind="normal"
		a.turn_time=.9
		a.left=minf(a.left,.9)
	elif a.phase=="watch":
		a.step=0
		a.left=minf(a.left,2.0)
	elif a.step>=4: a.phase="suspect"

static func chance(a:Dictionary) -> int:
	# Freeze the gauge through every head turn. Dropping it sooner would give away a feint.
	return 0 if a.phase=="watch" else ODDS[a.step]

# Conditional share of turns, in basis points. Replace ordinary checks only,
# so the gauge remains accurate and the initial safe window stays intact.
static func snap_weight(elapsed:float) -> int:
	return roundi(lerpf(180.0,400.0,clampf(elapsed/100.0,0.0,1.0)))

static func turn_kind(roll:int,elapsed:float) -> String:
	if roll<=3000: return "feint"
	if roll>8000: return "quick"
	if roll<=3000+snap_weight(elapsed): return "snap"
	return "normal"

static func tier(a:Dictionary) -> int:
	return mini(MULTIPLIERS.size()-1,floori((a.chain+EPS)/2.0))

static func combo(a:Dictionary) -> float:
	return MULTIPLIERS[tier(a)]

# The current gauge also gives the bonus percentage, including during a turn.
static func points_per_second(a:Dictionary) -> float:
	return RATE*combo(a)*(1.0+chance(a)/100.0)

static func transition(a:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.state=a.rng
	match a.phase:
		"away","suspect":
			if rng.randi_range(1,100)<=chance(a):
				a.kind=turn_kind(rng.randi_range(1,10000),a.elapsed)
				var bounds=TURNS[a.kind]
				a.turn_time=clampf(rng.randf_range(bounds[0],bounds[1]),bounds[0],bounds[1])
				a.phase="turn"
				a.left=a.turn_time
			else:
				a.step+=1
				if a.step>=4: a.phase="suspect"
				a.left=1.0
		"turn":
			if a.kind=="feint":
				a.feints+=1
				a.phase="suspect" if a.step>=4 else "away"
				a.left=1.0
			else:
				a.phase="watch"
				a.step=0
				a.left=rng.randf_range(1.2,2.0)
				a.checks+=1
			a.kind=""
			a.turn_time=0.0
		"watch":
			a.phase="away"
			a.left=1.0
	a.rng=rng.state

# A press while watched must fail even when press and release share a frame.
# Until the gaze lands, a held streak keeps scoring through the turn.
static func tick(a:Dictionary,dt:float,held:bool):
	if a.result: return
	if not held: a.chain=0.0
	elif a.phase=="watch":
		a.result="caught"
		return
	while dt>EPS and not a.result:
		var span=minf(dt,a.left)
		if held:
			var rate=points_per_second(a)
			if tier(a)<MULTIPLIERS.size()-1:
				span=minf(span,(tier(a)+1)*2.0-a.chain)
			span=minf(span,(100.0-a.score)/rate)
			a.score+=span*rate
			a.chain+=span
			a.best=maxf(a.best,a.chain)
		dt-=span
		a.elapsed+=span
		a.left-=span
		if a.left<=EPS:
			var was_snap=a.kind=="snap"
			transition(a)
			if held and a.phase=="watch":
				a.result="caught"
				a.snap_caught=was_snap
				return
		if a.score>=100.0-EPS:
			a.score=100.0
			a.result="win"
