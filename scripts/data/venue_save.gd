extends RefCounted
const V=preload("res://scripts/data/venue.gd")
const City=preload("res://scripts/data/city.gd")
static func ints(data,n:int,lo:int,hi:int) -> bool:
	if not data is Array or data.size()!=n: return false
	for x in data:
		if not x is int or x<lo or x>hi: return false
	return true

static func valid(s:Dictionary) -> bool:
	for k in ["day","hour","lease_end","old_rent_end","park_count","games_played"]:
		if not s.get(k) is int or s[k]<0: return false
	if s.hour>24 or s.day<1 or s.lease_end>s.day+6 or s.old_rent_end>s.day+6: return false
	if not s.get("owner") is bool or not s.get("outside") is bool: return false
	if not s.get("met") is Array or not s.get("inner") is Array: return false
	if s.met.size()>5 or not ints(s.met,s.met.size(),0,4): return false
	for i in s.met:
		if s.met.count(i)!=1: return false
	for key in s.inner:
		if not key is String: return false
	if not s.get("activities") is Array or not s.get("courier") is Dictionary or not s.get("stall") is Dictionary: return false
	for k in ["gifted","talked"]:
		if not ints(s.get(k),5,0,s.day): return false
	if not ints(s.get("chapters"),5,0,3) or not ints(s.get("friends"),5,0,10) or not ints(s.get("memories"),5,0,1): return false
	var g=s.get("venue_game")
	if not g is Dictionary: return false
	if s.outside and (not City.at_place(s,City.GARDEN) or g or s.courier or s.stall): return false
	if not g: return true
	if not ints(g.get("before"),3,0,100) or g.before[1]>10: return false
	if s.pending>=0 or s.result or s.unread or s.stall or s.courier or (s.has("pilot") and s.pilot.shift): return false
	if not g.get("host") is int or not g.get("key") in V.RULES or not g.has_all(["cost","host","done","score","round","info"]): return false
	if g.host!=V.RULES[g.key][0] or not City.at_place(s,g.host+City.GARDEN) or g.key not in s.activities: return false
	if g.has("outcome") and (g.outcome not in [-1,1,2] or not g.done): return false
	if not g.done is bool or not g.info is String or not ints([g.round,g.score],2,0,5) or g.score>g.round: return false
	if not g.cost is int or g.cost<0 or g.cost>V.RULES[g.key][3]: return false
	if g.done and (not g.get("pay") is int or not g.get("mood") is int): return false
	match g.key:
		"cards":
			if not g.get("deck") is Array or not g.get("hands") is Array or g.hands.size()!=2: return false
			for h in g.hands:
				if not h is Array or h.size()<2: return false
			var all=g.deck+g.hands[0]+g.hands[1]
			if not ints(all,52,0,51): return false
			all.sort()
			return all==range(52)
		"chess":
			if not ints(g.get("grid"),121,0,2) or not ints([g.get("my"),g.get("last")],2,-1,120): return false
			return g.get("moves")==g.grid.count(1) and (g.done or (g.moves==g.grid.count(2) and 0 in g.grid))
		"pool":
			if not g.has_all(["balls","speeds","shots","aim","scratch","power","moving","accum"]): return false
			if not g.aim is Vector2 or not g.aim.is_finite() or g.power not in [28,65,100] or not ints([g.shots],1,0,6): return false
			if not g.scratch is bool or (not g.done and g.shots==6 and not g.moving): return false
			if not g.moving is bool or not g.accum is float or not is_finite(g.accum) or g.accum<0 or g.accum>0.11: return false
			for a in [g.balls,g.speeds]:
				if not a is Array or a.size()!=4: return false
				for v in a:
					if not v is Vector2 or not v.is_finite() or v.length()>5000: return false
		"cook","mix":
			if not g.has_all(["orders","marks","elapsed","picked","tray","boil","loaded","notice","beats"]): return false
			if not g.notice is String or not g.loaded is int or (not g.done and g.round>=5): return false
			if not ints(g.orders,5,0,3 if g.key=="mix" else 2) or not ints(g.marks,5,28,76): return false
			if not g.elapsed is float or not is_finite(g.elapsed) or not ints([g.picked],1,-1,3): return false
			if not ints(g.tray,3,-1,2) or not ints([g.beats],1,0,V.BEATS) or not ints(g.boil,3,0,g.beats): return false
			if g.key=="cook" and (g.loaded!=g.round+3-g.tray.count(-1) or (not g.done and g.beats==V.BEATS and g.tray.count(-1)==3)): return false
			return ints([g.loaded],1,0,5)
		"slots":
			return ints(g.get("reels"),3,0,4) and g.get("elapsed") is float and is_finite(g.elapsed)
		"scratch":
			if not g.get("scraped") is Array or g.scraped.size()!=288: return false
			for pixel in g.scraped:
				if not pixel is bool: return false
			return ints(g.get("numbers"),6,1,9) and g.get("win") in range(1,10) and g.get("prize") in [0,5,15,50] and ((g.win in g.numbers)==(g.prize>0))
		"collect":
			if not g.get("found") is Array or not ints(g.found,g.found.size(),0,8) or not g.get("spots") is Array or g.spots.size()!=9: return false
			for id in g.found:
				if g.found.count(id)!=1: return false
			for j in 9:
				var p=g.spots[j]
				if not ints(p,3,0,1536) or p[2]!=j%3 or p[1]<490 or p[1]>690: return false
		"walk": return g.get("story") in range(V.PARK_EVENTS.size())
		_: return g.done
	return true
