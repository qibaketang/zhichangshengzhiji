extends RefCounted

# Positions refer to feet. Use the same rectangles for manual collision and click routing.
const City=preload("res://scripts/data/city.gd")
const TILL=6
const EXIT=7
const ENTRANCE=Vector2(768,707)
const MINIMUM=Vector2(72,366)
const MAXIMUM=Vector2(1464,741)
const LABELS=["现烤面包","冷藏饮品","鲜食便当","休闲零食","生活日用","鲜果蔬菜","收银台","回到街上"]
const BLOCKS=[Rect2(71,460,398,125),Rect2(568,460,400,125),Rect2(1064,456,402,133)]
const FRONT=[3,4,TILL]
const BACK=[0,1,2]
const LARGE=[0,1,2,5]

static func rear(s:Dictionary) -> Array:
	return LARGE if s.retail.shop==City.SUPERMARKET else BACK

static func spot(s:Dictionary,i:int) -> Vector2:
	var row=rear(s)
	if i in row: return Vector2((row.find(i)+.5)*1536/row.size(),383)
	if i==EXIT: return Vector2(768,737)
	return Vector2(BLOCKS[FRONT.find(i)].get_center().x,635)

static func nearby(s:Dictionary) -> int:
	if s.zone!="store": return -1
	var p=s.pos
	if p.y>=692 and absf(p.x-768)<137: return EXIT
	if p.y<=411: return rear(s)[mini(rear(s).size()-1,int(p.x*rear(s).size()/1536))]
	for j in 3:
		var r=BLOCKS[j]
		if r.grow(76).has_point(p):
			if j==2 and p.y<r.end.y-5: continue
			if p.x<r.position.x or p.x>r.end.x:
				if absf(p.x-r.get_center().x)>245: continue
			return FRONT[j]
	return -1

static func clamp_point(p:Vector2) -> Vector2:
	p=p.clamp(MINIMUM,MAXIMUM)
	for r in BLOCKS:
		if not r.has_point(p): continue
		var edges=[Vector2(r.position.x-1,p.y),Vector2(r.end.x+1,p.y),Vector2(p.x,r.position.y-1),Vector2(p.x,r.end.y+1)]
		var best=INF
		var nearest=p
		for edge in edges:
			if edge!=edge.clamp(MINIMUM,MAXIMUM): continue
			if p.distance_squared_to(edge)<best:
				best=p.distance_squared_to(edge)
				nearest=edge
		return nearest
	return p

static func slide(p:Vector2,delta:Vector2) -> Vector2:
	for step in [Vector2(delta.x,0),Vector2(0,delta.y)]:
		var next=(p+step).clamp(MINIMUM,MAXIMUM)
		var blocked=false
		for r in BLOCKS:
			if r.has_point(next): blocked=true
		if not blocked: p=next
	return p

static func clear_line(a:Vector2,b:Vector2) -> bool:
	for r in BLOCKS:
		var enter=0.0
		var leave=1.0
		for axis in 2:
			var d=b[axis]-a[axis]
			if is_zero_approx(d):
				if a[axis]<r.position[axis] or a[axis]>=r.end[axis]: leave=-1.0
				continue
			var lo=(r.position[axis]-a[axis])/d
			var hi=(r.end[axis]-a[axis])/d
			enter=maxf(enter,minf(lo,hi))
			leave=minf(leave,maxf(lo,hi))
		if enter<=leave and leave>0.00001 and enter<.99999: return false
	return true

# A small visibility graph around the ends of each aisle, recomputed only on click.
static func route(start:Vector2,goal:Vector2) -> Array:
	var points=[start,clamp_point(goal)]
	if clear_line(start,points[1]): return [points[1]]
	for r in BLOCKS:
		for x in [r.position.x-7,r.end.x+7]:
			if x<MINIMUM.x or x>MAXIMUM.x: continue
			for y in [r.position.y-7,r.end.y+7]: points.append(Vector2(x,y))
	var costs=[0.0]
	var parent=[-1]
	var open=[]
	for j in range(1,points.size()):
		costs.append(INF)
		parent.append(-1)
		open.append(j)
	var current=0
	while current!=1:
		var closest=INF
		var next=-1
		for j in open:
			var cost=costs[current]+points[current].distance_to(points[j])
			if cost<costs[j] and clear_line(points[current],points[j]):
				costs[j]=cost
				parent[j]=current
			if costs[j]<closest:
				closest=costs[j]
				next=j
		if next<0: return []
		open.erase(next)
		current=next
	var path=[]
	while current>0:
		path.push_front(points[current])
		current=parent[current]
	return path
