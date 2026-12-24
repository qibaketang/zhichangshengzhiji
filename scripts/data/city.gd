extends RefCounted
# District order and door positions are shared by traversal, ticket prices and the map.
const ZONES=["lane","town","park","harbor"]
const NAMES=["梧桐里","商务街","滨海公园","海湾街"]
const WIDTH=[3072,3456,3072,3072]
const TOP=[-142,-198,-106,-108]
const FEET=[691,658,668,675]
const MARGIN=62
const BUS_POLE=[1680,1150,1550,1540]
const PER_MINUTE=140.0
const MIDNIGHT=1440
const HOME=0
const CAFE=1
const FIRM=2
const COURT=5
const DELIVERY=6
const MARKET=7
const BOOKS=8
const STORE=9
const SUPERMARKET=11
const CLINIC=12
const GARDEN=13
const CLUB=14
const BAR=15
const DINER=16
const TICKET=17
const SHOPS=[STORE,STORE+1,SUPERMARKET]
# title, icon, district, door x, clickable left & right edges, location tip
const STOPS=[
	["梧桐公寓","home",0,540,115,925,"休息、进修、按月租房或买房"],
	["海风咖啡馆","cup",0,2815,2200,3000,"喝咖啡、吃甜点、顶班"],
	["云帆科技","chart",1,447,62,786,"技术研发 · 专业成长快"],
	["星火创意","star",1,1728,1370,2080,"研发、设计 · 工作消耗低"],
	["远湾资本","coin",1,3037,2700,3384,"研发、金融 · 底薪高、交付多"],
	["海边球场","heart",2,477,35,729,"打球、吹风恢复体力"],
	["跑单站","bolt",2,2620,2440,2990,"按站签收，末站可帮忙赚小费"],
	["夜市摊位","coin",3,405,27,760,"17:00 开市，21:00 前可开摊"],
	["潮汐书屋","book",3,2720,2332,3015,"借书自习、参加读书会"],
	["梧桐便利店","cup",0,1130,966,1294,"烘焙、热餐、冷饮、零食、日用"],
	["云帆便利店","cup",1,892,774,1034,"写字楼旁，午休买饭、备咖啡"],
	["海湾超市","case",3,1060,785,1335,"生鲜专区、更多品种，日常售价更低"],
	["社区门诊","heart",2,2090,1926,2254,"看诊恢复健康，每天一次"],
	["听潮公园","heart",2,1060,844,1276,"捡废品、散步、露宿 · 全天开放"],
	["方角棋牌室","star",0,2010,1840,2180,"打牌、五子棋、桌球、老虎机 · 10 点开门"],
	["蓝鲸酒吧","cup",3,1950,1730,2170,"调饮兼职，17 点开门 · 午夜打烊"],
	["罗记饭店","cup",1,2390,2220,2560,"吃碗热面或在后厨帮工 · 营业到 22 点"],
	["好运彩票店","coin",0,1432,1310,1554,"刮开即兑 · 8 至 22 点营业"]]
const LOCAL=[[0,1,CLUB,TICKET],[2,3,4,DINER],[5,6,GARDEN],[7,8,BAR]]

# Preserve the original keys for buildings, deliveries and older saves.
const PILOT_LOCAL=[[HOME,CAFE,STORE,CLUB,TICKET],[FIRM,FIRM+1,FIRM+2,STORE+1,DINER],[COURT,DELIVERY,CLINIC,GARDEN],[MARKET,BOOKS,SUPERMARKET,BAR]]

static func locations(s:Dictionary,i:int) -> Array:
	return PILOT_LOCAL[i] if s.has("pilot") else LOCAL[i]

static func district(s:Dictionary) -> int:
	if s.zone=="store": return STOPS[s.retail.shop][2]
	if s.zone=="home": return 0
	if s.zone=="office": return 1
	return ZONES.find(s.zone)

static func street(s:Dictionary) -> bool: return s.zone in ZONES
static func road_x(s:Dictionary) -> float:
	if s.zone=="office": return STOPS[FIRM+s.firm][3]
	if s.zone=="store": return STOPS[s.retail.shop][3]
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

static func at_place(s:Dictionary,stop:int) -> bool:
	return street(s) and district(s)==STOPS[stop][2] and distance(s,stop)<=110

static func nearest_store(s:Dictionary) -> int:
	var nearest=STORE
	for shop in SHOPS:
		if distance(s,shop)<distance(s,nearest): nearest=shop
	return nearest

static func walk_quote(s:Dictionary,d:float,near:bool) -> Dictionary:
	var walk=0 if near else ceili(d/PER_MINUTE/(2 if biking(s) else 1))
	return {"walk":walk,"near":near,"walk_ok":s.hour*60+int(s.minute)+walk<MIDNIGHT}

static func quote(s:Dictionary,stop:int) -> Dictionary:
	var d=distance(s,stop)
	return walk_quote(s,d,d<=110)

static func station_walk(s:Dictionary) -> Dictionary:
	return walk_quote(s,absf(road_x(s)-BUS_POLE[district(s)]),at_station(s))

static func bus_quote(s:Dictionary,to:int) -> Dictionary:
	var hops=absi(to-district(s))
	var minutes=hops*6
	var fare=2*hops
	var reason=""
	if not at_station(s): reason="请先到公交站"
	elif not hops or to not in range(ZONES.size()): reason="请选择其他站点"
	elif s.hour*60+int(s.minute)+minutes>=1320: reason="已过末班车时间"
	elif s.money<fare: reason="余额不足"
	return {"minutes":minutes,"fare":fare,"reason":reason}

static func arrive_station(s:Dictionary,to:int):
	s.zone=ZONES[to]
	s.pos=Vector2(BUS_POLE[to],FEET[to])
