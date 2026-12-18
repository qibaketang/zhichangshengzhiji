extends RefCounted
# District order and door positions are shared by traversal, ticket prices and the map.
const ZONES=["lane","town","park","harbor"]
const NAMES=["梧桐里","商务街","滨海公园","海湾街"]
const WIDTH=[3072,3456,3072,3072]
const TOP=[-142,-198,-106,-108]
const FEET=[691,658,668,675]
const MARGIN=62
const BUS_POLE=[1680,1090,1550,1540]
const PER_MINUTE=100.0
const HOME=0
const CAFE=1
const FIRM=2
const COURT=5
const DELIVERY=6
const MARKET=7
const BOOKS=8
# title, icon, district, door x, clickable left & right edges, location tip
const STOPS=[
	["我的公寓","home",0,540,115,925,"休息、做饭、进修"],
	["海风咖啡馆","cup",0,2815,2200,3000,"喝咖啡、吃甜点、顶班"],
	["云帆科技","chart",1,447,62,786,"技术研发 · 专业成长快"],
	["星火创意","star",1,1728,1370,2080,"研发、设计 · 工作消耗低"],
	["远湾资本","coin",1,3037,2700,3384,"研发、金融 · 底薪高、交付多"],
	["海边球场","heart",2,477,35,729,"打球、吹风恢复体力"],
	["跑单站","bolt",2,2620,2440,2990,"短单和跨区配送，完工即结"],
	["夜市摊位","coin",3,405,27,760,"17:00 开市，最晚 19:00 开摊"],
	["潮汐书屋","book",3,2720,2332,3015,"借书自习、参加读书会"]]
const LOCAL=[[0,1],[2,3,4],[5,6],[7,8]]

static func district(s:Dictionary) -> int:
	if s.zone=="home": return 0
	if s.zone=="office": return 1
	return ZONES.find(s.zone)

static func street(s:Dictionary) -> bool: return s.zone in ZONES
static func road_x(s:Dictionary) -> float:
	if s.zone=="office": return STOPS[FIRM+s.firm][3]
	if s.zone=="home": return STOPS[HOME][3]
	return s.pos.x

static func position(stop:int) -> Vector2:
	var info=STOPS[stop]
	return Vector2(info[3],FEET[info[2]])

static func doorstep(s:Dictionary,stop:int):
	s.zone=ZONES[STOPS[stop][2]]
	s.pos=position(stop)

static func migrate(s:Dictionary):
	if s.zone=="town":
		if s.pos.y>529 and s.pos.x<470: doorstep(s,CAFE)
		elif s.pos.y>529 and s.pos.x>1060: doorstep(s,HOME)
		else: doorstep(s,FIRM+clampi(roundi((s.pos.x-300)/470.0),0,2))
	elif s.zone=="harbor":
		doorstep(s,COURT+clampi(roundi((s.pos.x-200)/380.0),0,3))

static func along(index:int,x:float) -> float:
	var a=x-MARGIN
	for i in index: a+=WIDTH[i]-2*MARGIN
	return a

static func distance(s:Dictionary,stop:int) -> float:
	var info=STOPS[stop]
	return absf(along(district(s),road_x(s))-along(info[2],info[3]))

static func at_station(s:Dictionary) -> bool:
	return street(s) and absf(s.pos.x-BUS_POLE[district(s)])<=105

static func biking(s:Dictionary) -> bool: return s.has("pilot") and s.pilot.bike

static func quote(s:Dictionary,stop:int) -> Dictionary:
	var d=distance(s,stop)
	var walk=0 if d<=110 else ceili(d/PER_MINUTE)
	var ride=4+ceili(walk/6.0)
	var fare=3+ceili(walk/10.0)-(2 if at_station(s) else 0)
	if biking(s): walk=ceili(walk/2.0)
	var now=s.hour*60+int(s.minute)
	return {"walk":walk,"ride":ride,"fare":fare,"near":walk==0,
		"walk_ok":now+walk<1320,"ride_ok":ride<walk and now+ride<1320 and s.money>=fare}
