extends RefCounted
# Deterministic, real-time minigame. The UI and the random draw share the same odds.
const LIMIT=180.0
const RATE=0.92
const ODDS=[3,5,8,12,17,24,32,43,56,71,87,100]
const EPS=0.000001

static func start(seed_value:int) -> Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	return {"key":"fish","phase":"away","left":1.0,"elapsed":0.0,"score":0.0,
		"chain":0.0,"best":0.0,"checks":0,"step":0,"rng":rng.state,"result":""}

static func valid(a:Dictionary) -> bool:
	var schema=start(1)
	for k in schema:
		if not a.has(k) or typeof(a[k])!=typeof(schema[k]): return false
	if a.key!="fish" or a.result!="" or a.phase not in ["away","turn","watch"]: return false
	if a.step not in range(ODDS.size()) or a.checks<0 or a.checks>60: return false
	if not (a.elapsed>=0 and a.elapsed<LIMIT and a.score>=0 and a.score<100): return false
	if not (a.chain>=0 and a.best>=a.chain and a.best<=13): return false
	return a.left>0 and a.left<=({"away":1.0,"turn":1.0,"watch":4.0}[a.phase])

static func chance(a:Dictionary) -> int:
	return ODDS[a.step]

static func combo(a:Dictionary) -> float:
	return [1.0,1.3,1.6,2.0][mini(3,floori((a.chain+EPS)/2.0))]

static func transition(a:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.state=a.rng
	match a.phase:
		"away":
			if rng.randi_range(1,100)<=chance(a):
				a.phase="turn"
				# Later, riskier rolls give less time to cover the game.
				a.left=0.95-0.0045*chance(a)
			else:
				a.step+=1
				a.left=1.0
		"turn":
			a.phase="watch"
			a.left=rng.randf_range(2.2,3.8)
			a.checks+=1
		"watch":
			a.phase="away"
			a.step=0
			a.left=1.0
	a.rng=rng.state

# Split exactly at rolls, inspections and combo thresholds even on slow frames.
static func tick(a:Dictionary,dt:float,held:bool):
	if a.result: return
	if not held: a.chain=0.0
	if held and a.phase=="watch":
		a.result="caught"
		return
	while dt>EPS and not a.result:
		var span=minf(dt,minf(a.left,LIMIT-a.elapsed))
		if held and a.phase=="away":
			var rate=RATE*combo(a)
			if a.chain<6.0-EPS:
				span=minf(span,2.0-fmod(a.chain+EPS,2.0)+EPS)
			span=minf(span,(100.0-a.score)/rate)
			a.score+=span*rate
			a.chain+=span
			a.best=maxf(a.best,a.chain)
		dt-=span
		a.elapsed+=span
		a.left-=span
		if a.score>=100.0-EPS:
			a.score=100.0
			a.result="win"
		elif a.left<=EPS:
			if a.phase=="turn" and held: a.result="caught"
			else: transition(a)
		if a.elapsed>=LIMIT-EPS and not a.result:
			a.elapsed=LIMIT
			a.result="timeout"
