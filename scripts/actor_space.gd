extends RefCounted

# All coordinates are world-space foot positions. The hero passes in front.
const ROOM_MIN=Vector2(100,545)
const ROOM_MAX=Vector2(1436,691)
const STAFF_COUNT=3
const PERSONAL_SPACE=136.0
const EXTRA_SPACE=98.0
const PASS_DEPTH=44.0
const CONTACT_WIDTH=116.0
const CONTACT_DEPTH=98.0
const MIN_TRAVEL=30.0
const ACCELERATION=310.0

# Moving extras have their own row behind the walkable area. Neither a camera
# pan nor the player changing direction should displace their feet.
static func back_lane(x:float,front_y:float,row:int=0) -> Vector2:
	return Vector2(x,front_y-PASS_DEPTH-9.0*row)

static func street_walker(width:float,front_y:float,index:int,cycle:float) -> Vector2:
	return back_lane(width*(.125+index*.25)+sin(cycle)*260.0,front_y,index%2)

# Office walkers own their routes and animation. No positions are chosen in _draw.
class Walker:
	var feet:Vector2
	var goal:Vector2
	var wait:float
	var pace:float
	var speed=0.0
	var stride=0.0
	var left=false
	var assistant:bool

	func _init(at:Vector2,delay:float,extra:bool):
		feet=at
		goal=at
		wait=delay
		assistant=extra
		left=at.x>768

	func click_rect() -> Rect2:
		return Rect2(feet.round()-Vector2(63,140),Vector2(126,144))

var walkers:Array[Walker]=[]
var rng=RandomNumberGenerator.new()
var shift_day=-1
var last_pointer=Vector2.INF
var hover_time=0.0

func clear():
	walkers.clear()
	shift_day=-1
	hover_time=0.0

func populate(day:int,seed_value:int,extras:int,hero:Vector2):
	if day!=shift_day:
		clear()
		shift_day=day
		rng.seed=seed_value+day*7919
	var count=STAFF_COUNT+extras
	while walkers.size()>count: walkers.pop_back()
	while walkers.size()<count:
		# Spawn in clear floor space. Reloading or adding team members must
		# never move the player or a colleague already in the room.
		var extra=walkers.size()>=STAFF_COUNT
		var best=-INF
		var x=0.0
		for j in range(int(ROOM_MIN.x),int(ROOM_MAX.x)+1,8):
			var gap=absf(j-hero.x)
			if gap<CONTACT_WIDTH: continue
			for other in walkers: gap=minf(gap,absf(j-other.feet.x))
			if gap<(EXTRA_SPACE if extra else PERSONAL_SPACE): continue
			var rank=minf(gap,275.0)+rng.randf_range(0,32)
			if rank>best:
				best=rank
				x=j
		if best==-INF: break
		var p=Vector2(x,random_depth(extra))
		walkers.append(Walker.new(p,rng.randf_range(.1,1.5),extra))

func random_depth(extra:bool) -> float:
	return rng.randf_range(502,523) if extra else rng.randf_range(541,558)

# The feet of a stationary player never follow a passing colleague.
# Use the same continuous boundary for both parties when they meet.
static func front_edge(x:float,feet:Vector2) -> float:
	var weight=1.0-smoothstep(18.0,CONTACT_WIDTH,absf(x-feet.x))
	return lerpf(ROOM_MIN.y,feet.y+CONTACT_DEPTH,weight)

static func clearance(a:Walker,b:Walker) -> float:
	return EXTRA_SPACE if a.assistant or b.assistant else PERSONAL_SPACE

func choose_goal(w:Walker,hero:Vector2):
	# The free interval moves with the neighbours; nobody owns a section
	# of the room. Leave enough space for the name plates as well as bodies.
	var low=ROOM_MIN.x
	var high=ROOM_MAX.x
	for other in walkers:
		if other==w: continue
		if other.feet.x<w.feet.x: low=maxf(low,other.feet.x+clearance(w,other))
		else: high=minf(high,other.feet.x-clearance(w,other))
	if hero.y<w.feet.y+CONTACT_DEPTH:
		if hero.x<w.feet.x: low=maxf(low,hero.x+CONTACT_WIDTH)
		else: high=minf(high,hero.x-CONTACT_WIDTH)
	var left_room=w.feet.x-low
	var right_room=high-w.feet.x
	if maxf(left_room,right_room)<MIN_TRAVEL:
		w.wait=rng.randf_range(.45,1.1)
		return
	w.left=right_room<MIN_TRAVEL or (left_room>=MIN_TRAVEL and rng.randf()<left_room/(left_room+right_room))
	var reach=minf(480,left_room if w.left else right_room)
	var travel=rng.randf_range(minf(125,reach),reach)
	w.goal=Vector2(w.feet.x+(-travel if w.left else travel),random_depth(w.assistant))
	if absf(hero.x-w.feet.x)<CONTACT_WIDTH:
		w.goal.y=minf(w.goal.y,w.feet.y)
	w.pace=rng.randf_range(65,102)

func advance(dt:float,hero:Vector2,pointer:Vector2):
	# A deliberate hover gives time to click. A parked mouse must not
	# pin a colleague in place for the rest of the day.
	if pointer!=last_pointer:
		last_pointer=pointer
		hover_time=1.25
	hover_time=maxf(0.0,hover_time-dt)
	for w in walkers:
		if hover_time>0.0 and not w.assistant and w.click_rect().has_point(pointer):
			w.speed=0.0
			continue
		if w.wait>0:
			w.wait-=dt
			if w.wait<=0: choose_goal(w,hero)
			continue
		var remaining=w.feet.distance_to(w.goal)
		var limit=minf(w.pace,sqrt(2.0*ACCELERATION*remaining))
		w.speed=move_toward(w.speed,limit,ACCELERATION*dt)
		var next=w.feet.move_toward(w.goal,w.speed*dt)
		var blocked=front_edge(hero.x,next)>hero.y
		for other in walkers:
			if other!=w and absf(other.feet.x-next.x)<clearance(w,other):
				blocked=true
				break
		if not blocked:
			w.stride+=w.feet.distance_to(next)/78.0
			w.feet=next
		if blocked or w.feet==w.goal:
			w.speed=0.0
			w.wait=rng.randf_range(.6,1.4) if blocked else rng.randf_range(.9,2.8)

func constrain(point:Vector2) -> Vector2:
	var p=point.clamp(ROOM_MIN,ROOM_MAX)
	for w in walkers:
		p.y=maxf(p.y,front_edge(p.x,w.feet))
	return p

func move_player(start:Vector2,step:Vector2) -> Vector2:
	var end=constrain(start+step)
	var budget=step.length_squared()
	if start.distance_squared_to(end)<=budget: return end
	# A sideways step along a curved edge also moves forward. Keep total travel
	# within the frame's speed budget, without cancelling the horizontal input.
	var lo=0.0
	var hi=1.0
	var result=start
	for i in 10:
		var mid=(lo+hi)*.5
		var candidate=constrain(start+step*mid)
		if start.distance_squared_to(candidate)<=budget:
			lo=mid
			result=candidate
		else: hi=mid
	return result
