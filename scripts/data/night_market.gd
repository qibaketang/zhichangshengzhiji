extends RefCounted

const START=17*60
const END=22*60
const STOCK=[6,12,24,40]
const COST=12
const TOP_UP=6
const LATE_COST=14
const PILOT_PRICES=[14,15,17]
const PRICES=PILOT_PRICES
const METHODS=["守摊","吆喝","快手出餐"]
const ENERGY=[6,10,9]
const CAPACITY=[12,12,18]
const CROWDS=["逛街街坊","散场乐迷","避雨行人","观赛球迷","夜跑队员","渡轮乘客"]
# Each district event changes the shape of the evening, not just total demand.
# Dinner, showtimes and the last ferry peak at different hours.
const FLOW=[
	[9,12,10,8,5],
	[8,12,17,15,8],
	[5,8,6,4,3],
	[13,16,10,7,5],
	[6,10,13,12,7],
	[8,9,7,11,12]]
const OUTLOOK=["晚饭前后人最多","演出散场，19 点有一波客人","阵雨不断，先少备货","比赛结束，18 点是高峰","跑团沿海折返，19 点到站","末班船靠岸，后半场客流好"]
const PERIODS=["开市","晚饭","夜游","宵夜","末场"]

static func prices(s:Dictionary) -> Array:
	if s.get("stall",{}).get("legacy",false): return [15,18,21] if s.has("pilot") else [20,25,32]
	return PRICES

static func rounds(minute:int) -> int:
	return clampi(floori((END-maxi(START,minute))/60.0),0,3)

static func forecast(s:Dictionary,scene:int,minute:int,price:int,method:int,noise:int=0) -> Dictionary:
	var slot=clampi(int(minute/60.0)-17,0,4)
	var tier=prices(s).find(price)
	var repeaters=mini(3,s.contacts[0])+mini(2,int(s.sales/2.0))
	var base=roundi(FLOW[scene][slot]*0.78)+repeaters
	# Price-sensitive commuters leave early. At a rush, serving speed matters more.
	var resistance=[0,2,5][tier]
	if scene in [1,3] and slot in [1,2]: resistance=maxi(0,resistance-1)
	if scene==2 and tier==2: resistance+=1
	var center=base-resistance+(3 if method==1 else 0)
	return {"period":PERIODS[slot],"crowd":CROWDS[scene],"low":maxi(0,center-2),"high":maxi(0,center+2),
		"actual":maxi(0,center+noise),"cap":CAPACITY[method],"energy":ENERGY[method],"regulars":repeaters}

static func plan(s:Dictionary,scene:int,minute:int,stock:int,price:int,available:int=3) -> Dictionary:
	var low=0
	var high=0
	var hours=mini(rounds(minute),available)
	for i in hours:
		var f=forecast(s,scene,maxi(START,minute)+60*i,price,0)
		low+=mini(f.cap,f.low)
		high+=mini(f.cap,f.high)
	var cost=stock*COST
	return {"rounds":hours,"low":low,"high":high,"cost":cost,"even":ceili(float(cost)/price),
		"min_profit":mini(stock,low)*price-cost,"max_profit":mini(stock,high)*price-cost}

static func start(stock:int,price:int,minute:int) -> Dictionary:
	return {"stock":stock,"initial":stock,"cost":stock*COST,"price":price,"revenue":0,
		"limit":rounds(minute),"start":minute,"sold":0,"meal_after":-1,"history":[]}

static func valid(a:Dictionary,s:Dictionary,minute:int) -> bool:
	if not a: return true
	for k in ["initial","stock","cost","price","sold","limit","start","revenue"]:
		if not a.get(k) is int or a[k]<0: return false
	if a.initial not in STOCK or a.price not in prices(s) or a.start<START or not a.limit or a.limit!=rounds(a.start): return false
	if not a.get("history") is Array or a.history.size()>=a.limit or a.start+a.history.size()*60!=minute: return false
	if not a.get("meal_after") is int or a.meal_after not in range(-1,a.history.size()): return false
	if a.meal_after>=0 and not s.has("pilot"): return false
	var stock=a.initial
	var cost=stock*COST
	var revenue=0
	var sold=0
	for i in a.history.size():
		var r=a.history[i]
		if not r is Dictionary: return false
		for k in ["price","sold","method","customers","extra"]:
			if not r.get(k) is int or r[k]<0: return false
		if r.price not in prices(s) or r.method>=METHODS.size() or r.extra not in [0,TOP_UP]: return false
		stock+=r.extra
		cost+=r.extra*LATE_COST
		if r.sold!=mini(stock,mini(r.customers,CAPACITY[r.method])): return false
		stock-=r.sold
		if i==a.meal_after:
			if stock<1: return false
			stock-=1
		sold+=r.sold
		revenue+=r.sold*r.price
	return stock==a.stock and cost==a.cost and revenue==a.revenue and sold==a.sold
