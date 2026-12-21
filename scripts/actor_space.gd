extends RefCounted

# All coordinates are world-space foot positions. The hero passes in front.
const ROOM_MIN=Vector2(100,545)
const ROOM_MAX=Vector2(1436,691)
const COLLEAGUES=[Vector2(971,534),Vector2(465,534),Vector2(1370,534)]
const PASS_DEPTH=44.0
const CONTACT_WIDTH=116.0
const CONTACT_DEPTH=100.0

# Moving extras have their own row behind the walkable area. Neither a camera
# pan nor the player changing direction should displace their feet.
static func back_lane(x:float,front_y:float,row:int=0) -> Vector2:
	return Vector2(x,front_y-PASS_DEPTH-9.0*row)

static func street_walker(width:float,front_y:float,index:int,cycle:float) -> Vector2:
	return back_lane(width*(.125+index*.25)+sin(cycle)*260.0,front_y,index%2)

static func teammate(index:int,time:float) -> Vector2:
	return back_lane(135+index*490+sin(time+index)*34,ROOM_MIN.y)

# Use the same gently rounded boundary for keyboard input and click targets.
# The staff stand on the back edge of the room, so only the front is walkable.
static func constrain(point:Vector2,staff_present:bool) -> Vector2:
	var p=point.clamp(ROOM_MIN,ROOM_MAX)
	if staff_present:
		for feet in COLLEAGUES:
			var dx=absf(p.x-feet.x)
			if dx<CONTACT_WIDTH:
				var depth=CONTACT_DEPTH*(1.0-smoothstep(18.0,CONTACT_WIDTH,dx))
				p.y=maxf(p.y,feet.y+depth)
	return p

static func move_player(start:Vector2,step:Vector2,staff_present:bool) -> Vector2:
	var end=constrain(start+step,staff_present)
	var budget=step.length_squared()
	if start.distance_squared_to(end)<=budget: return end
	# A sideways step along a curved edge also moves forward. Keep total travel
	# within the frame's speed budget, without cancelling the horizontal input.
	var lo=0.0
	var hi=1.0
	var result=start
	for i in 10:
		var mid=(lo+hi)*.5
		var candidate=constrain(start+step*mid,staff_present)
		if start.distance_squared_to(candidate)<=budget:
			lo=mid
			result=candidate
		else: hi=mid
	return result
