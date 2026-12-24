extends RefCounted

# Pure board rules, independent of frame rate or input device.
const N=11
const DIR=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(1,-1)]
const L=172.0
const R=1364.0
const T=184.0
const B=682.0
const RADIUS=17.0
const POCKETS=[Vector2(L,T),Vector2(768,T),Vector2(R,T),Vector2(L,B),Vector2(768,B),Vector2(R,B)]
const SUITS=["黑桃","红桃","梅花","方块"]
const RANKS=["A","2","3","4","5","6","7","8","9","10","J","Q","K"]

static func create(key:String,rng:RandomNumberGenerator) -> Dictionary:
	match key:
		"cards":
			var deck=range(52)
			for i in range(51,0,-1):
				var j=rng.randi_range(0,i)
				var v=deck[j]
				deck[j]=deck[i]
				deck[i]=v
			return {"deck":deck,"hands":[[deck.pop_back(),deck.pop_back()],[deck.pop_back(),deck.pop_back()]]}
		"chess":
			var grid=[]
			grid.resize(N*N)
			grid.fill(0)
			return {"grid":grid,"last":-1,"my":-1,"moves":0}
		"pool":
			return {"balls":[Vector2(462,433),Vector2(918,370),Vector2(982,500),Vector2(755,322)],
				"speeds":[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO],"shots":0,
				"moving":false,"scratch":false,"power":65,"aim":Vector2(918,370),"accum":0.0}
	return {}

static func total(cards:Array) -> int:
	var sum=0
	var aces=0
	for item in cards:
		var v=item%13+1
		if v==1: aces+=1
		sum+=mini(v,10)
	if aces and sum<=11: sum+=10
	return sum

static func blackjack(g:Dictionary,draw:bool) -> int:
	var a=g.hands[0]
	var b=g.hands[1]
	if draw: a.append(g.deck.pop_back())
	var score=total(a)
	if score>21: return -1
	if draw and score<21: return 0
	while total(b)<17: b.append(g.deck.pop_back())
	var dealer=total(b)
	return 1 if dealer>21 or score>dealer else (2 if dealer==score else -1)

static func evaluate(grid:Array,k:int,who:int) -> int:
	var origin=Vector2i(k%N,floori(float(k)/N))
	var value=0
	for d in DIR:
		var size=1
		var open=0
		for dir in [-1,1]:
			var p=origin+d*dir
			while p.x>=0 and p.y>=0 and p.x<N and p.y<N:
				var v=grid[p.y*N+p.x]
				if v!=who:
					if not v: open+=1
					break
				size+=1
				p+=d*dir
		if size>=5: return 100000
		if open>0: value+=[0,1,9,80,980][size]*(4 if open==2 else 1)
	return value

static func stone(g:Dictionary,k:int) -> int:
	if k not in range(N*N) or g.grid[k]!=0: return 0
	g.grid[k]=1
	g.my=k
	g.moves+=1
	if evaluate(g.grid,k,1)>=100000: return 1
	var best=-1
	var priority=-1000.0
	for t in N*N:
		if g.grid[t]: continue
		var attack=evaluate(g.grid,t,2)
		var defend=evaluate(g.grid,t,1)
		var score=maxf(attack,defend*.92)+minf(attack,defend)*.07
		score-=Vector2(t%N,floori(t/float(N))).distance_to(Vector2(5,5))*.4
		# Friendly opponent sometimes pursues a second line, never misses an immediate win.
		if g.moves%4==0 and attack<100000 and defend<100000: score=attack*.9+defend*.14
		if score>priority:
			best=t
			priority=score
	if best<0: return 2
	g.grid[best]=2
	g.last=best
	return -1 if evaluate(g.grid,best,2)>=100000 else 0

static func strike(g:Dictionary) -> bool:
	if g.moving or g.shots>=6 or g.aim.distance_to(g.balls[0])<5: return false
	g.moving=true
	g.scratch=false
	g.shots+=1
	g.speeds[0]=(g.aim-g.balls[0]).normalized()*(350.0+g.power*13.5)
	return true

static func scored(g:Dictionary) -> int:
	var count=0
	for i in range(1,4):
		if g.balls[i].x<0: count+=1
	return count

static func step(g:Dictionary,dt:float,contact:Callable=Callable()) -> int:
	if not g.moving: return 0
	g.accum+=minf(dt,.09)
	const H=1.0/180.0
	while g.accum>=H:
		g.accum-=H
		var running=false
		for i in 4:
			var p:Vector2=g.balls[i]
			if p.x<0: continue
			var v:Vector2=g.speeds[i]
			p+=v*H
			for hole in POCKETS:
				if p.distance_to(hole)<32:
					if contact.is_valid(): contact.call("pocket",v.length())
					p=Vector2(-80,-80)
					v=Vector2.ZERO
					if i==0: g.scratch=true
					break
			if p.x>=0:
				if p.x<L+RADIUS or p.x>R-RADIUS:
					v.x*=-.82
					p.x=clampf(p.x,L+RADIUS,R-RADIUS)
				if p.y<T+RADIUS or p.y>B-RADIUS:
					v.y*=-.82
					p.y=clampf(p.y,T+RADIUS,B-RADIUS)
			g.balls[i]=p
			g.speeds[i]=v.move_toward(Vector2.ZERO,(255+v.length()*.36)*H)
			if g.speeds[i].length()>0: running=true
		for i in 4:
			if g.balls[i].x<0: continue
			for j in range(i+1,4):
				if g.balls[j].x<0: continue
				var d:Vector2=g.balls[j]-g.balls[i]
				if d.length()>=RADIUS*2: continue
				var n=d.normalized() if d.length()>0 else Vector2.RIGHT
				var adjust=n*(2*RADIUS-d.length())*.5
				g.balls[i]-=adjust
				g.balls[j]+=adjust
				var impulse:float=(g.speeds[i]-g.speeds[j]).dot(n)
				if impulse>0:
					if impulse>75 and contact.is_valid(): contact.call("ball",impulse)
					g.speeds[i]-=n*impulse*.97
					g.speeds[j]+=n*impulse*.97
		if not running:
			g.moving=false
			g.accum=0.0
			if g.scratch:
				for k in 5:
					var spawn=Vector2(462,433+48*k)
					var free=true
					for j in range(1,4):
						if g.balls[j].distance_to(spawn)<36: free=false
					if free:
						g.balls[0]=spawn
						break
			if scored(g)==3: return 1
			if g.shots>=6: return -1
			break
	return 0
