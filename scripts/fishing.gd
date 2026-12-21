extends RefCounted
# A roll happens at the end of each away second. No wall-clock deadline.
const RATE=1.2
const ODDS=[0,0,4,8,14,22,32,45,60,76,91,100]
const MULTIPLIERS=[1.0,1.4,1.8,2.4,3.0]
const TAP_GRACE=0.45
const EPS=0.000001

static func start(seed_value:int) -> Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	return {"key":"fish","phase":"away","left":1.0,"elapsed":0.0,"score":0.0,
		"chain":0.0,"best":0.0,"checks":0,"step":0,"rng":rng.state,"result":"","exposure":0.0}

static func valid(a:Dictionary) -> bool:
	var schema=start(1)
	for k in schema:
		if k=="exposure" and not a.has(k): continue # v0.8.0 in-flight saves
		if not a.has(k) or typeof(a[k])!=typeof(schema[k]): return false
	if a.key!="fish" or a.result!="" or a.phase not in ["away","turn","watch"]: return false
	if a.step not in range(ODDS.size()) or a.checks<0: return false
	if not (is_finite(a.elapsed) and a.elapsed>=0 and a.score>=0 and a.score<100): return false
	if not (a.chain>=0 and a.best>=a.chain and a.best<=13): return false
	return a.left>0 and a.left<=({"away":1.0,"turn":1.5,"watch":4.0}[a.phase])

static func chance(a:Dictionary) -> int:
	return ODDS[a.step] if a.phase=="away" else 0

static func tier(a:Dictionary) -> int:
	return mini(MULTIPLIERS.size()-1,floori((a.chain+EPS)/2.0))

static func combo(a:Dictionary) -> float:
	return MULTIPLIERS[tier(a)]

static func transition(a:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.state=a.rng
	match a.phase:
		"away":
			var risk=chance(a)
			if rng.randi_range(1,100)<=risk:
				a.phase="turn"
				a.left=1.5-0.003*risk
				a.step=0
			else:
				a.step+=1
				a.left=1.0
		"turn":
			a.phase="watch"
			a.left=rng.randf_range(1.5,2.2)
			a.checks+=1
		"watch":
			a.phase="away"
			a.step=0
			a.exposure=0.0
			a.chain=0.0
			a.left=1.0
	a.rng=rng.state

# Never award points during a turn or inspection. A tap near either edge gets
# the same grace period. Holding throughout the warning still loses on sight.
static func tick(a:Dictionary,dt:float,held:bool):
	if a.result: return
	if not held:
		a.chain=0.0
		a.exposure=0.0
	while dt>EPS and not a.result:
		var span=minf(dt,a.left)
		if held and a.phase=="away":
			var rate=RATE*combo(a)
			if tier(a)<MULTIPLIERS.size()-1:
				span=minf(span,(tier(a)+1)*2.0-a.chain)
			span=minf(span,(100.0-a.score)/rate)
			a.score+=span*rate
			a.chain+=span
			a.best=maxf(a.best,a.chain)
		elif held:
			if a.phase=="watch": span=minf(span,maxf(0,TAP_GRACE-a.exposure))
			a.exposure+=span
		dt-=span
		a.elapsed+=span
		a.left-=span
		if a.score>=100.0-EPS:
			a.score=100.0
			a.result="win"
		elif held and a.exposure>=TAP_GRACE-EPS and (a.phase=="watch" or (a.phase=="turn" and a.left<=EPS)):
			a.result="caught"
		elif a.left<=EPS:
			transition(a)
