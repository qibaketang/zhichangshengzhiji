extends "res://scripts/advancement.gd"

const Courier=preload("res://scripts/data/courier.gd")
const Market=preload("res://scripts/data/night_market.gd")
const PAID_JOBS=["delivery","market","rush","consult","finish","contract"]
var job_receipt={}

func roll(salt:int,limit:int) -> int:
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed*12347+s.day*923+salt*79
	return rng.randi_range(0,limit-1)
func scene_index() -> int: return (s.seed+month()*3+s.day*5)%6

func now_minute() -> int: return s.hour*60+int(s.minute)
func hunger_at(_minute:int) -> int: return 100

func gig_used() -> bool:
	if s.side or s.courier or s.stall: return true
	for key in PAID_JOBS:
		if key in s.activities: return true
	return false

func commit_warning() -> String:
	if s.has("pilot") and s.contract and s.contract.due<=s.day:
		if not gig_used() and now_minute()<=(13 if escrow() else 19)*60:
			return "今天有到期委托！另接外快会违约，损失 %d 元和 10 口碑。"%maxi(escrow(),s.contract.advance)
		return "今日委托已无法交付，睡前会扣款和口碑。"
	return ""

# Only an action at a matching location can create an encounter. Never roll
# in a frame loop, on opening a menu, during an order or after the curfew.
func encounter_pool(action_id:String) -> Array:
	var pool=[]
	var t=now_minute()
	if t>=1310 or t<540: return pool
	if s.zone=="office" and s.firm>=0 and not weekend() and s.clocked and s.attended and not s.handover:
		if s.office.kind or s.office.headline==s.day or t<720 or t>=1170: return pool
		if action_id not in ["regular","quiz","team","batch","pitch","break"]: return pool
		if t<840: pool.append(0)
		if t>=780 and t<1020 and s.done>0: pool.append(2)
		if s.team and s.done>0: pool.append(4)
		if t>=900 and s.done>0: pool.append(6)
		if t<1020 and weekday()==3: pool.append(8)
	elif s.zone=="home" and not homeless() and action_id in ["meal","rest","study"]:
		if t>=720 and t<1140: pool.append(1)
		if t<1080: pool.append(9)
	elif action_id in ["cake","coffee","side"] and City.at_place(s,City.CAFE) and t<1230:
		pool.append(10)
	elif action_id=="rush" and City.street(s):
		pool.append(13)
	elif action_id in ["read","club"] and City.at_place(s,City.BOOKS):
		if scene_index()==0 and t<1110: pool.append(5)
		pool.append(11)
	elif action_id in ["breeze","play"] and City.at_place(s,City.COURT):
		if t>=900 and t<1230: pool.append(3)
		if scene_index()==3 and t<1080: pool.append(12)
	elif action_id=="market" and City.at_place(s,City.MARKET):
		pool.append(14)
	if action_id in ["read","club","market","rush"] and s.zone=="harbor" and scene_index()==1 and t>=1020 and t<=1280:
		pool.push_front(7)
	return pool

func queue_encounter(action_id:String):
	if s.event_today or busy() or s.courier or s.stall: return
	var choices=[]
	for key in encounter_pool(action_id):
		var cooldown=10 if key in [1,8] else 4
		if s.day-s.event_history.get(key,-50)<cooldown: continue
		if now_minute()+EVENTS[key][2][7]>(1200 if s.zone=="office" else 1320): continue
		choices.append(key)
	if not choices: return
	var draw=roll(420+choices.front()+s.event_no*13,100)
	if draw>=65 and 7 not in choices: return
	s.pending=7 if 7 in choices else choices[roll(351+s.event_no,choices.size())]
	s.event_history[s.pending]=s.day
	s.event_today=true
	s.event_no+=1

func busy() -> bool:
	return not s.venue_game.is_empty() or s.pending>=0 or s.unread or s.result!="" or (s.has("pilot") and not s.pilot.shift.is_empty())

func side_block(key:String) -> String:
	if busy(): return "先完成当前事务"
	if s.courier: return "请先处理在途配送"
	if s.stall: return "请先收摊"
	var repeat_run=key=="delivery" and key in s.activities
	if repeat_run and s.activities.count(key)>=3: return "今天已取货三趟"
	if not repeat_run:
		if key in s.activities: return "今天已收摊"
		if s.has("pilot") and gig_used(): return "今天已选其他外快"
	if hunger_at(now_minute())==0: return "先用餐或吃背包里的食物"
	return ""

func side_cash(amount:int):
	cash(amount)
	if s.has("pilot"): s.pilot.today_extra+=amount

func dispatch(id:String) -> Dictionary:
	return Courier.offer(s,id,scene_index(),now_minute())

func dispatch_block(d:Dictionary) -> String:
	if not d: return "没有这张单"
	var why=side_block("delivery")
	if why: return why
	if not City.at_place(s,City.DELIVERY): return "请先到跑单站取货"
	if now_minute()+d.duration>d.end: return "预计送不完，已停止派单"
	if s.energy<d.energy: return "体力不足，先休息"
	return ""

func take_delivery(id:String) -> bool:
	var d=dispatch(id)
	if dispatch_block(d): return false
	s.courier=d
	s.energy-=d.energy
	spend_minutes(Courier.PREP)
	s.activities.append("delivery")
	note=d.title+"取货 · 先去"+City.STOPS[delivery_stop()][0]+"门口"
	log_item(note)
	return true

func delivery_stop() -> int:
	var d=s.courier
	return d.stops[d.step] if d else -1

func remaining_trip() -> int:
	var d=s.courier
	return Courier.estimate(s,d.stops.slice(d.step),d.sign) if d else 0

func delivery_late() -> bool:
	return not s.courier.is_empty() and now_minute()+s.courier.sign>s.courier.end

func cancel_delivery(expired:bool=false) -> bool:
	var d=s.courier
	if not d: return false
	var lost=mini(s.mood,5 if expired else 2)
	s.mood-=lost
	note=("已无法按时签收" if expired else "已退回余单")+" · 保留 %d 元，心情 -%d"%[d.paid,lost]
	log_item(note)
	s.courier={}
	return true

func expire_delivery() -> bool:
	return delivery_late() and cancel_delivery(true)

func handoff_block(extra:bool=false) -> String:
	var d=s.courier
	if not d or busy(): return "没有可签收的配送"
	if not City.at_place(s,delivery_stop()): return "请到收货门口"
	if delivery_late(): return "已来不及签收"
	if extra:
		if not d.tip or d.step!=d.stops.size()-1: return "仅末站可以帮忙"
		if now_minute()+d.sign+Courier.EXTRA>d.end: return "时间不够帮忙"
		if s.energy<3: return "体力不足"
	return ""

func detour_block() -> String:
	var why=handoff_block()
	if why: return why
	var add=Courier.add_on(s,s.courier)
	if not add: return "没有临时加单"
	if s.energy<Courier.DETOUR_ENERGY: return "体力不足"
	if now_minute()+add.total>s.courier.end: return "绕路会超时"
	return ""

func deliver(extra:bool=false,detour:bool=false) -> bool:
	if expire_delivery() or handoff_block(extra): return false
	var d=s.courier
	if detour:
		if extra or detour_block(): return false
		var add=Courier.add_on(s,d)
		d.stops.insert(1,add.stop)
		d.fees.insert(1,add.fee)
		d.pay+=add.fee
		d.energy+=Courier.DETOUR_ENERGY
		d.duration+=add.time
		s.energy-=Courier.DETOUR_ENERGY
		log_item("加送"+Courier.PARCELS[add.stop][0]+" · 送达再收 %d 元"%add.fee)
	var stop=delivery_stop()
	var fee=d.fees[d.step]
	var tip=d.tip if extra else 0
	spend_minutes(d.sign+(Courier.EXTRA if extra else 0))
	if extra: s.energy-=3
	side_cash(fee+tip)
	d.paid+=fee+tip
	d.step+=1
	var complete=d.step==d.stops.size()
	job_receipt={"stop":stop,"fee":fee,"tip":tip,"paid":d.paid,"complete":complete,"title":d.title,"step":d.step}
	if complete:
		s.delivery_count+=1
		s.contacts[0]=mini(3,s.contacts[0]+1)
		s.courier={}
	if fee+tip>0: unlock("side","第一笔配送收入")
	note=City.STOPS[stop][0]+"签收 · 到账 %d 元"%[fee+tip]
	if not complete: note+="，下一站 "+City.STOPS[delivery_stop()][0]
	log_item(note)
	return true

func available_rounds(minute:int) -> int:
	var count=0
	for i in Market.rounds(minute):
		if s.energy<Market.ENERGY[0]*(i+1) or not hunger_at(maxi(minute,Market.START)+i*60): break
		count+=1
	return count

func market_plan(stock:int,price:int) -> Dictionary:
	return Market.plan(s,scene_index(),now_minute(),stock,price,available_rounds(now_minute()))

func can_eat_skewer() -> bool:
	var a=s.stall
	return s.has("pilot") and not a.is_empty() and not a.history.is_empty() and a.meal_after<0 and a.stock>0 and hunger_at(now_minute())<90

func trading_block(stock:int) -> String:
	var why=side_block("market")
	if why: return why
	if not City.at_place(s,City.MARKET): return "请到海湾街夜市"
	if stock not in Market.STOCK: return "请重新选货"
	if now_minute()<Market.START: return "17:00 开市"
	if Market.rounds(now_minute())==0: return "最晚 21:00 开摊"
	if s.energy<Market.ENERGY[0]: return "体力不足"
	if s.money<stock*Market.COST: return "进货资金不足"
	return ""

func wait_for_market() -> bool:
	if busy() or s.courier or s.stall or not City.at_place(s,City.MARKET) or now_minute()>=Market.START: return false
	if "market" in s.activities or (s.has("pilot") and gig_used()): return false
	s.hour=17
	s.minute=0.0
	note="夜市开张了，看看今晚的客流吧"
	return true

func open_stall(stock:int,price:int) -> bool:
	if trading_block(stock) or price not in Market.prices(s): return false
	s.stall=Market.start(stock,price,now_minute())
	side_cash(-s.stall.cost)
	log_item("夜市备货 %d 份 · 支付 %d 元"%[stock,s.stall.cost])
	return true

func round_forecast(price:int,method:int) -> Dictionary:
	return Market.forecast(s,scene_index(),now_minute(),price,method)

func sale_block(price:int,method:int,restock:bool) -> String:
	var a=s.stall
	if not a or busy() or not City.at_place(s,City.MARKET): return "请先开摊"
	if price not in Market.prices(s) or method not in range(Market.METHODS.size()): return "请重新选择"
	if a.history.size()>=a.limit or not fits(1): return "已到收摊时间"
	if restock:
		if not a.history: return "第一轮使用备货"
		if s.money<Market.TOP_UP*Market.LATE_COST: return "现金不足补货"
	elif not a.stock: return "需要补货或收摊"
	if s.energy<Market.ENERGY[method]: return "体力不足，可以收摊"
	if not hunger_at(now_minute()): return "先吃一份垫肚子" if can_eat_skewer() else "空腹，请先收摊用餐"
	return ""

func sell_hour(price:int,method:int,restock:bool=false) -> bool:
	if sale_block(price,method,restock): return false
	var a=s.stall
	var extra=Market.TOP_UP if restock else 0
	if extra:
		a.cost+=extra*Market.LATE_COST
		a.stock+=extra
		side_cash(-extra*Market.LATE_COST)
	var f=Market.forecast(s,scene_index(),now_minute(),price,method,roll(110+s.hour,5)-2)
	var sold=mini(a.stock,mini(f.cap,f.actual))
	a.stock-=sold
	a.sold+=sold
	a.price=price
	a.revenue+=sold*price
	s.energy-=f.energy
	side_cash(sold*price)
	a.history.append({"method":method,"price":price,"extra":extra,"customers":f.actual,"sold":sold})
	spend_minutes(60)
	if a.history.size()>=a.limit: close_stall()
	return true

func close_stall() -> bool:
	var a=s.stall
	if not a: return false
	s.stall={}
	if not a.history:
		# Unopened boxes are returnable. Reverse the expense, not a new sale.
		s.money+=a.cost
		s.expense-=a.cost
		if s.has("pilot"): s.pilot.today_extra+=a.cost
		note="未营业 · 原箱退回 %d 元"%a.cost
		log_item(note)
		return true
	s.activities.append("market")
	var profit=a.revenue-a.cost
	var change=clampi(s.mood+(8 if profit>0 else (-6 if profit<0 else 0)),0,100)-s.mood
	s.mood+=change
	s.sales+=1
	if profit>0: unlock("side","第一笔经营收入")
	job_receipt=a
	job_receipt.mood=change
	note="夜市售出 %d 份，剩余 %d 份 · 盈亏 %+d 元"%[a.sold,a.stock,profit]
	log_item(note)
	queue_encounter("market")
	return true
