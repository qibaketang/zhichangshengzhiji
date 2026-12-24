extends RefCounted

const City=preload("res://scripts/data/city.gd")
const IDS=["pickup","express","priority"]
const TITLES=["顺路小单","沿街连送","限时专送"]
const PREP=4
const SIGN=3
const EXTRA=7
# Door deliveries use the same position as the building, including offices
# where the player isn't employed. Parcels do not require a store interior.
const PARCELS={
	City.COURT:["比赛用球","球场教练","帮忙给球打气"],
	City.MARKET:["保温餐箱","夜市摊主","帮忙卸箱摆台"],
	City.BOOKS:["预订书箱","书店店长","帮忙清点书目"],
	City.FIRM:["设备配件","云帆前台","帮忙核对编号"],
	City.FIRM+1:["彩印样稿","星火设计师","帮忙整理样稿"],
	City.FIRM+2:["密封文件","远湾门卫","帮忙登记入库"],
	City.CAFE:["咖啡豆","咖啡师","帮忙搬进仓库"],
	City.DELIVERY:["空保温箱","站点调度员","整理周转箱"]}
const DETOUR_ENERGY=5
# After the first door, the recipient may have an extra item. The original
# deadline stays fixed, so the rider trades available slack for another fee.
static func add_on(s:Dictionary,d:Dictionary) -> Dictionary:
	if d.get("id")!="express" or d.stops.size()!=2 or d.step!=0: return {}
	var stop=City.DELIVERY
	if d.stops[0]==City.COURT:
		stop=City.FIRM+2 if d.stops[1]==City.FIRM+1 else City.FIRM+1
	var route=[stop,d.stops[1]]
	var minutes=estimate(s,route)-estimate(s,[d.stops[1]])
	var fee=5 if minutes<=8 else (8 if minutes<=21 else 10)
	return {"stop":stop,"time":minutes,"fee":fee,"total":SIGN+estimate(s,route)}
const LEGACY=[[City.MARKET],[City.COURT,City.FIRM+1]]

static func stops(idx:int,scene:int,late:bool) -> Array:
	var evening=int(late)
	match idx:
		0: return [[City.MARKET],[City.COURT]][(scene+evening)%2]
		1: return [[City.COURT,City.FIRM+1],[City.MARKET,City.BOOKS],[City.COURT,City.FIRM+2]][(scene+evening)%3]
		_: return [[City.CAFE],[City.FIRM],[City.FIRM+1]][(scene+2*evening)%3]

static func estimate(s:Dictionary,route:Array,sign_time:int=SIGN) -> int:
	var from=City.along(City.district(s),City.road_x(s))
	var total=0
	for stop in route:
		var to=City.along(City.STOPS[stop][2],City.STOPS[stop][3])
		var d=absf(from-to)
		total+=City.walk_quote(s,d,d<=110).walk+sign_time
		from=to
	return total

static func offer(s:Dictionary,id:String,scene:int,minute:int) -> Dictionary:
	var idx=IDS.find(id)
	if idx<0: return {}
	var route=stops(idx,scene+s.activities.count("delivery"),minute>=17*60)
	var pay=[8,19,16][idx]+int(mini(5,s.delivery_count)*0.6)
	if idx>0 and scene in [2,5]: pay+=4
	# The deadline has a fixed timetable. Riding shortens travel, never the window.
	var start={"zone":City.ZONES[2],"pos":City.position(City.DELIVERY),"hour":s.hour,"minute":s.minute}
	var window=PREP+estimate(start,route)+[24,32,9][idx]
	var arrival=s.duplicate()
	if not City.at_place(s,City.DELIVERY): City.doorstep(arrival,City.DELIVERY)
	var duration=PREP+estimate(arrival,route)
	var fees=[pay]
	if idx==1:
		var first=floori(pay*0.4)
		fees=[first,pay-first]
	return {"id":id,"title":TITLES[idx],"stops":route,"fees":fees,"pay":pay,"tip":[2,4,5][idx],
		"duration":duration,"end":mini(1320,minute+window),"sign":SIGN,
		"energy":[6,13,10][idx],"step":0,"paid":0}

static func upgrade(old:Dictionary) -> Dictionary:
	if old.get("index") not in [0,1] or not old.get("step") is int: return {}
	var route=LEGACY[old.index]
	if old.step not in range(route.size()) or not old.get("pay") is int or not old.get("end") is int: return {}
	# v6 credited nothing at intermediate stops. Keep the last fee in full.
	return {"id":"legacy","title":"在途旧单","stops":route.slice(old.step),"fees":[old.pay] if route.size()-old.step==1 else [0,old.pay],
		"pay":old.pay,"tip":0,"duration":0,"end":old.end,"sign":0,"energy":0,"step":0,"paid":0}

static func valid(d:Dictionary) -> bool:
	if d.is_empty(): return true
	if d.get("id") not in IDS+["legacy"] or not d.get("title") is String: return false
	if not d.get("stops") is Array or not d.get("fees") is Array or d.stops.size() not in [1,2,3] or d.fees.size()!=d.stops.size(): return false
	for key in ["tip","end","sign","step","paid","pay","duration","energy"]:
		if not d.get(key) is int or d[key]<0: return false
	if d.id in ["pickup","priority"] and d.stops.size()!=1: return false
	if d.id=="express" and (d.stops.size()<2 or (d.stops.size()==3 and d.step<1)): return false
	if d.step>=d.stops.size() or d.end>1320 or d.sign!=(0 if d.id=="legacy" else SIGN) or d.pay>1000 or d.tip>100: return false
	var total=0
	for i in d.stops.size():
		if not d.stops[i] is int or d.stops.find(d.stops[i])!=i or not PARCELS.has(d.stops[i]) or not d.fees[i] is int or d.fees[i]<0: return false
		if d.step==i and d.paid!=total: return false
		total+=d.fees[i]
	return total==d.pay and d.pay>0
