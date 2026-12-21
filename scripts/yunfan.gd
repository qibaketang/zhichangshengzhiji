extends "res://scripts/career.gd"

# Standalone Yunfan campaign. A regular career never imports this balance sheet.
const Fish=preload("res://scripts/fishing.gd")
const DEVELOPMENT_NAME="功能开发"
const TICKET_NAME="处理工单"
var resolving_fish=false
const PILOT_PLANS=[
	["普通",720,22000,1250,0,1000],
	["困难",600,26000,1350,0,1100],
	["极限",500,30000,1500,0,1200]]
const SECONDS_PER_HOUR=45.0
const BIKE_PRICE=1680
const MARKET_PRICES=[15,18,21]
const ROUTES=[[City.MARKET],[City.COURT,City.FIRM+1]]
const MEALS=[
	["奶油面包",8,23,6,0,0,10],
	["热乎盖饭",22,48,17,5,1,20],
	["鲜虾定食",38,68,27,12,4,30],
	["街坊爱心粥",0,26,5,0,0,25],
	["社区门诊",95,0,5,0,25,45]]
const PAY={2000:620,360:125,480:145,420:135,760:260}
const FOOD_RATE=9.0
const WORK=["regular","quiz","batch","team","side","freelance"]
const GIGS=["rush","pitch","finish","consult"]
const RELEASES=["云端相册","公交到站","海湾外卖","签到手册","潮汐电台","图书借阅","班车预约","商户账本"]
const DRINKS=["冰拿铁","冰椰特调","双份奶茶","椰香红茶","椰香美式"]
const RECIPES=[[0,1,4],[2,1,4,2],[3,1,3,1],[3,2,1,4],[0,2,0,4]]
const DISHES=[[0,2,2],[1,2,4],[4,3,1,4],[0,3,2],[0,1,3,4,2]]
const SNACKS=["海苔饭团","煎蛋卷饼","火腿三明治","芝士手卷","招牌饭团"]

func _init(seed_value:int=0):
	super(seed_value)
	s.pilot={"revision":1,"base":62,"health":88,"food_cost":0,"meals":0,"bike":false,
		"shift":{},"courier":{},"work_no":0,"debt_start":s.debt,"last_health":0,"last_meals":0,
		"last_food_cost":0,"sick":false,"milestone":0,"side_income":0,"today_extra":0}

func plan() -> Array: return PILOT_PLANS[s.mode]

func begin():
	s.pilot.debt_start=s.debt
	join_company(0,"dev")
	s.zone="lane"
	s.pos=City.position(City.HOME)
	s.speed=1
	log_item("云帆科技 · 第一天试岗，11 点前打卡")

func load_state(source:Dictionary) -> bool:
	var p=source.get("pilot")
	if not p is Dictionary or not p.has_all(s.pilot.keys()) or p.revision!=1: return false
	for k in s.pilot:
		if typeof(p[k])!=typeof(s.pilot[k]): return false
	if source.get("firm") not in [-1,0] or source.get("job") not in ["","dev"]: return false
	if p.health<0 or p.health>100 or p.debt_start<=0: return false
	if p.courier:
		if not p.courier.has_all(["index","step","pay","end"]) or p.courier.index not in [0,1]: return false
		if p.courier.step not in range(ROUTES[p.courier.index].size()): return false
	if p.shift.get("key")=="fish":
		if not Fish.valid(p.shift) or source.firm!=0 or source.get("zone")!="office" or source.get("clocked")!=true: return false
		if source.get("pending")!=-1 or source.get("unread")!=false or source.get("result")!="": return false
	elif p.shift:
		var a=p.shift
		if not a.has_all(["key","name","duration","elapsed","round","order","pick","good","bad","choice","count","price","speed","lane","paid","start_xp","start_cash","start_due","start_completed"]): return false
		if a.key not in WORK+GIGS+["late","trade"] or a.lane not in [0,1,2]: return false
		if a.duration<=0 or a.elapsed<0 or a.elapsed>=a.duration or a.speed not in [0,1,2,4]: return false
		if not a.order is Array or a.order.size() not in range(3,6) or a.pick not in range(a.order.size()+2): return false
		for v in a.order:
			if v not in range(5): return false
		if a.key=="trade" and (a.count not in [12,24,40] or a.price not in MARKET_PRICES): return false
		if a.key in ["regular","quiz","team","batch","late","pitch"] and source.firm!=0: return false
	if not super(source): return false
	if fishing(): Fish.upgrade(s.pilot.shift)
	elif s.pilot.shift.get("key")=="regular": s.pilot.shift.name=TICKET_NAME
	return true

func advance(real_seconds:float):
	if s.hour<22 and not s.result and s.pending<0 and not s.pilot.shift:
		spend_minutes(real_seconds*60.0/SECONDS_PER_HOUR*s.speed)

func sign_block(index:int,job:String) -> String:
	if index!=0 or job!="dev": return "试点仅开放云帆科技"
	return super(index,job)

func grace_days() -> int: return 2
func target() -> int: return 3 if s.firm==0 else 0
func bonus_today() -> int: return [50,85,125,185,265,380,540,780][s.level]
func expenses() -> int: return plan()[3]+308
func can_batch() -> bool: return s.level>=2 and s.wages>=5
func contest_income() -> int: return 160
func office_pay(amount:int) -> int: return PAY.get(amount,amount)
func risk_reward(deposit:int) -> int: return int(deposit*0.36)
func project_extra() -> int: return s.level*65+expert()*80
func contract_advance() -> int: return 80
func price_for_task() -> int: return 105+15*s.contacts[2]+18*skill_rank("coding")+60*expert()
func premium_fee() -> int: return int(stake()*0.16)+s.contacts[2]*40
func salary_limit() -> int:
	if s.period.advance or s.period.bridge or weekday()==6: return 0
	return mini(450,floori(gross()*0.25))
func borrow() -> bool:
	if s.period.bridge or s.period.advance or weekday()==6: return false
	s.period.bridge=480
	cash(400)
	log_item("短借 +400 元，发薪夜还 480 元")
	return true

func targets() -> Array:
	var g=super()
	g[0]+=([55,100,145,180,225,265,330][mini(6,s.level)])
	g[1]+=mini(15,4+s.level*2)
	return g

func review_block() -> String:
	var why=super()
	if not why and s.wages<(s.level+1)*3: return "再达标 %d 天可申请升职"%((s.level+1)*3-s.wages)
	return why

func promote(track:String=""):
	super(track)
	s.headhunt={}

# In this standalone career clients offer paid consulting rather than an unavailable job.
func office_cost(id:String,action_id:String) -> String:
	if action_id=="stay" and hunger()<=0: return "请先用餐"
	return super(id,action_id)

func headline() -> Array:
	var scene=super()
	if scene_id()==2:
		scene[1]="老客户的试单"
		scene[2]="客户想请你单独接下这次试单。现在收现钱，还是让公司一起做？"
		scene[3][0]=["outside","私下接单","现金 +105，负责人信任 -1，口碑 -5"]
	return scene

func decide(id:String,index:int) -> bool:
	if id=="news" and index==0 and not office_block(id) and scene_id()==2:
		s.office.headline=s.day
		change_trust(0,-1)
		s.rep=maxi(0,s.rep-5)
		cash(105)
		note="客户试单 +105 元，负责人信任 -1，口碑 -5"
		s.office.recent=note
		log_item(note)
		return true
	var done=super(id,index)
	if done and id=="1" and index==0: add_food(42,1,60)
	return done

func action(id:String) -> Array:
	var a=super(id)
	if a.is_empty(): return a
	match id:
		"regular":
			a[0]=TICKET_NAME
			a[3]+=3
		"side": a[2]=-85-s.abilities[2]*5
		"freelance": a[2]=-112-s.abilities[2]*5-expert()*60-skill_rank("coding")*12
		"meal": a[2]=18
		"cake": a[2]=34
		"batch": a[1]=4 if s.level<4 else 3
	if id in ["regular","quiz"] and s.level<2: a[1]=3
	if id=="regular" and resolving_fish: a=[DEVELOPMENT_NAME,2,0,-5,15,1,0,8]
	if id in WORK and hunger()<20: a[3]-=9
	return a

func perform(id:String,choice:int=-1):
	var prior=now_minute()
	super(id,choice)
	if id in ["meal","coffee","cake"] and now_minute()>prior:
		add_food({"meal":45,"coffee":12,"cake":32}[id],0,action(id)[2])

func reason(id:String) -> String:
	if id=="batch" and not can_batch(): return "职级 3 且累计达标 5 天解锁"
	if id in WORK and hunger()<=0: return "先吃点东西，按 L 查看餐食"
	if id=="side" and (not City.street(s) or City.distance(s,City.CAFE)>110): return "先去海风咖啡馆"
	if id in ["side","freelance"] and gig_used(): return "今天已接过一份外快"
	return super(id)

func gig_used() -> bool:
	return s.side or not s.pilot.courier.is_empty() or s.activities.has("delivery") or s.activities.has("market") or s.activities.has("rush") or s.activities.has("consult") or s.activities.has("finish") or s.activities.has("contract")

func activity(id:String) -> Dictionary:
	var a=super(id)
	if not a: return a
	match id:
		"rush": a.cash=65+scene_index()*8+s.contacts[0]*8
		"consult": a.cash=150+s.level*42+s.contacts[2]*16
		"pickup","express":
			var short=id=="pickup"
			a.name="夜市送餐" if short else "跨街连送"
			a.cash=(72 if short else 122)+mini(5,s.delivery_count)*4
			a.energy=-10 if short else -19
			a.hours=0
			a.story="把保温箱送到海湾街夜市，限时 45 分钟。" if short else "先去海边球场，再送至星火创意门口，限时 100 分钟。"
	return a

func unavailable(a:Dictionary) -> String:
	if not a: return "暂不可用"
	if a.id in ["rush","consult","contract","tender","finish","pickup","express"]:
		if gig_used(): return "外快每天选一份"
		if hunger()<=0: return "先吃点东西"
	if a.id in ["pickup","express"] and (not City.street(s) or City.distance(s,City.DELIVERY)>110): return "先到跑单站取货"
	return super(a)

func life_action(id:String) -> bool:
	if id in ["pickup","express"]: return take_delivery(id)
	var ok=super(id)
	if ok and id=="contract": s.pilot.today_extra+=contract_advance()
	return ok

func trading_block(count:int) -> String:
	if not City.street(s) or City.distance(s,City.MARKET)>110: return "请先去夜市"
	if gig_used(): return "外快每天选一份"
	if hunger()<=0: return "先吃点东西"
	if s.hour<17 and s.pilot.base<=60: return "开摊时会空腹，先按 L 吃点东西"
	return super(count)

func demand(price:int) -> int:
	return maxi(4,[22,31,14,28,24,18][scene_index()]+s.contacts[0]*2+mini(5,s.sales)-2*(price-15))

func sell_batch(count:int,price:int,served:int) -> bool:
	if count not in [12,24,40] or price not in MARKET_PRICES or trading_block(count): return false
	if s.hour<17:
		s.hour=17
		s.minute=0.0
	s.hour+=3
	s.energy-=24
	var customers=maxi(0,demand(price)+roll(11,17)-8)
	var sold=mini(count,mini(customers,8+served*4))
	var profit=price*sold-count*12
	s.activities.append("market")
	s.sales+=1
	cash(-count*12)
	cash(sold*price)
	s.mood=clampi(s.mood+(8 if profit>0 else -8),0,100)
	note="卖出 %d / %d 份   ·   净赚 %+d 元"%[sold,count,profit]
	log_item("摆摊 · "+note)
	if profit>0: unlock("side","第一笔经营收入")
	return true

func trade(_count:int,_price:int) -> bool:
	# Pilot prices require the interactive serving session.
	return false

func now_minute() -> int: return s.hour*60+int(s.minute)
func hunger() -> int: return clampi(s.pilot.base-floori((now_minute()-480)/FOOD_RATE),0,100)
func add_food(amount:int,health:int,cost:int):
	var p=s.pilot
	p.base=mini(100,hunger()+amount)+floori((now_minute()-480)/FOOD_RATE)
	p.health=mini(100,p.health+health)
	p.food_cost+=cost
	p.meals+=1

func meal_reason(i:int) -> String:
	var a=MEALS[i]
	if s.result or s.unread or s.pending>=0 or s.pilot.shift: return "先完成当前事务"
	if i==3 and s.money>=8: return "现金不足 8 元可取"
	if i in [3,4] and ("food"+str(i)) in s.activities: return "今天已用过"
	if s.money<a[1]: return "现金不足"
	if i in [1,2] and s.zone not in ["home","office"] and City.distance(s,City.CAFE)>110: return "公司、公寓或咖啡馆可用"
	if i==4 and s.pilot.health>=100: return "健康已满"
	if i<4 and hunger()>=90: return "已经吃饱了"
	if now_minute()+a[6]>1320: return "时间不够"
	return ""

func eat(i:int) -> bool:
	if i not in range(MEALS.size()) or meal_reason(i): return false
	var a=MEALS[i]
	spend_minutes(a[6])
	cash(-a[1])
	s.activities.append("food"+str(i))
	s.energy=mini(100,s.energy+a[3])
	s.mood=mini(100,s.mood+a[4])
	if i<4: add_food(a[2],a[5],a[1])
	else: s.pilot.health=mini(100,s.pilot.health+a[5])
	note=a[0]+"   -%d 元    饱腹 %d    健康 %d"%[a[1],hunger(),s.pilot.health]
	log_item(note)
	return true

func buy_bike() -> bool:
	if s.pilot.bike or s.money<BIKE_PRICE or s.result or s.pilot.shift: return false
	s.pilot.bike=true
	cash(-BIKE_PRICE)
	note="买下第一辆电动车！街区通勤耗时减半。"
	log_item("电动车  -%d 元"%BIKE_PRICE)
	unlock("bike","第一辆电动车")
	return true

func health_change() -> int:
	var low=hunger()<10
	var delta=(-10 if low else (3 if hunger()>=32 else 0))-(7 if s.energy<15 else 0)
	return clampi(s.pilot.health+delta,0,100)-s.pilot.health

func settle():
	if s.result or s.unread or s.pending>=0 or s.pilot.shift: return
	var p=s.pilot
	if p.courier: expire_delivery()
	p.last_health=health_change()
	p.health+=p.last_health
	p.sick=p.health<45
	p.last_food_cost=p.food_cost
	p.last_meals=p.meals
	p.base=clampi(hunger()-12,12,78)
	p.food_cost=0
	p.meals=0
	p.today_extra=0
	super()
	if p.sick: s.energy=maxi(0,s.energy-25)
	if p.base<=15: s.energy=maxi(0,s.energy-12)

func repay(amount:int):
	var debt=s.debt
	super(amount)
	var p=s.pilot
	if s.debt<debt:
		var pct=floori(100.0*(p.debt_start-s.debt)/p.debt_start)
		for mark in [10,25,50,75,100]:
			if pct>=mark and mark>p.milestone:
				p.milestone=mark
				log_item("创业债务 · 已偿还 %d%%"%mark)
				note+="    已还清 %d%%"%mark

func take_delivery(id:String) -> bool:
	var a=activity(id)
	if s.result or s.unread or s.pending>=0 or unavailable(a): return false
	var i=int(id=="express")
	s.pilot.courier={"index":i,"step":0,"pay":a.cash,"end":mini(1319,now_minute()+(100 if i else 45))}
	s.energy+=a.energy
	s.activities.append("delivery")
	note="取货成功，先去"+City.STOPS[delivery_stop()][0]+"门口"
	log_item(note)
	return true

func delivery_stop() -> int:
	var d=s.pilot.courier
	return ROUTES[d.index][d.step] if d else -1

func expire_delivery():
	s.pilot.courier={}
	s.mood=maxi(0,s.mood-5)
	note="配送未完成 · 无报酬，心情 -5"
	log_item(note)

func deliver() -> bool:
	var d=s.pilot.courier
	if not d or not City.street(s) or s.result or s.pending>=0: return false
	if now_minute()>d.end:
		expire_delivery()
		return false
	if City.distance(s,delivery_stop())>110: return false
	d.step+=1
	if d.step==ROUTES[d.index].size():
		cash(d.pay)
		s.delivery_count+=1
		s.pilot.today_extra+=d.pay
		unlock("side","第一笔外快")
		note="签收成功！配送到账 +%d 元"%d.pay
		s.pilot.courier={}
	else: note="第一单已签收，下一站 · "+City.STOPS[delivery_stop()][0]
	log_item(note)
	return true

# No money, time or experience is posted twice. Persist the running shift, then commit at the end.
func fishing() -> bool:
	return s.pilot.shift.get("key")=="fish"

func fish_block() -> String:
	if s.pilot.shift or s.pending>=0 or s.unread or s.result: return "先完成当前事务"
	if s.firm!=0 or s.zone!="office": return "请先到云帆工位"
	if "fish" in s.activities: return "今日开发任务已结束，明天可接新需求"
	resolving_fish=true
	var why=reason("regular")
	resolving_fish=false
	return why

func begin_fish() -> bool:
	if fish_block(): return false
	s.pilot.work_no+=1
	s.pilot.shift=Fish.start(s.seed+s.day*7919+s.pilot.work_no*241)
	return true

func finish_fish() -> Dictionary:
	if not fishing(): return {}
	var a=s.pilot.shift
	if a.result not in ["win","caught"]: return {}
	var before=[s.done,accrued(),s.mood,s.energy,s.rep,s.xp,s.money,trust(0)]
	s.pilot.shift={}
	s.activities.append("fish")
	notice=""
	if a.result=="win":
		# Reuse regular delivery, including projects, events, attendance and team assistance.
		resolving_fish=true
		perform("regular")
		resolving_fish=false
	else:
		s.energy=maxi(0,s.energy-5-(9 if hunger()<20 else 0))
		s.hour+=2
		s.mood=maxi(0,s.mood-10)
		s.rep=maxi(0,s.rep-8)
		change_trust(0,-1)
		note=DEVELOPMENT_NAME+"未通过检查，本次未交付。"
		log_item(note)
	var summary={"units":s.done-before[0],"due":accrued()-before[1],"mood":s.mood-before[2],
		"energy":s.energy-before[3],"rep":s.rep-before[4],"xp":s.xp-before[5],"net":s.money-before[6],"trust":trust(0)-before[7]}
	check_end()
	summary.dismissed=s.firm<0
	return summary

func begin_shift(key:String,choice:int=-1,count:int=0,price:int=0) -> bool:
	if s.pilot.shift or s.pending>=0 or s.unread or s.result: return false
	var hours=0
	var label=""
	var lane=0
	if key in WORK:
		if reason(key) or (key=="quiz" and choice not in range(3)): return false
		if key in ["regular","quiz","team","batch"] and s.zone!="office": return false
		var row=action(key)
		hours=row[1]
		label=row[0]
		if key=="side": lane=1
	elif key in GIGS:
		var a=activity(key)
		if unavailable(a): return false
		hours=a.hours
		label=a.name
	elif key=="late":
		if office_cost("late","stay"): return false
		hours=2
		label="临时加班"
	elif key=="trade":
		if count not in [12,24,40] or price not in MARKET_PRICES or trading_block(count): return false
		lane=2
		hours=3
		label="夜市小吃摊"
		if s.hour<17:
			s.hour=17
			s.minute=0.0
	else: return false
	s.pilot.work_no+=1
	s.pilot.shift={"key":key,"name":label,"lane":lane,"choice":choice,"count":count,"price":price,
		"duration":hours*60,"elapsed":0.0,"round":0,"order":[],"pick":0,"good":0,"bad":0,
		"speed":s.speed,"paid":s.paid,"start_xp":s.xp,"start_cash":s.money,
		"start_due":accrued(),"start_completed":s.completed}
	new_ticket()
	return true

func shift_clock() -> String:
	var at=now_minute()+int(s.pilot.shift.elapsed)
	return "%02d:%02d"%[int(at/60.0),at%60]

func ticket_count() -> int: return int(s.pilot.shift.duration/15.0)
func new_ticket():
	var a=s.pilot.shift
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed*3701+s.pilot.work_no*107+a.round*71
	a.pick=0
	a.order=[]
	# Release stages are a randomly permuted set. Recipes can have repeated ingredients.
	var deck=[0,1,2,3,4]
	for i in (3+int(a.round%3)):
		var piece=rng.randi_range(0,deck.size()-1)
		a.order.append(deck[piece])
		if a.lane==0: deck.remove_at(piece)

	if a.lane!=0:
		a.order=(RECIPES if a.lane==1 else DISHES)[dish_index()].duplicate()

func dish_index() -> int:
	return (s.pilot.work_no+s.pilot.shift.round+s.seed)%5

func exercise() -> String:
	var a=s.pilot.shift
	if a.lane==0 and a.round%2: return "debug"
	if a.lane==2 and a.round%2: return "change"
	return "sequence"

func change_due() -> int:
	var a=s.pilot.shift
	return 100-(1+int(a.round/2.0)%4)*a.price

func anomaly() -> int:
	return (s.pilot.shift.order[0]+s.pilot.shift.round+1)%5

func hit_piece(i:int) -> bool:
	var a=s.pilot.shift
	if not a or fishing() or a.speed==0 or i not in range(5) or a.pick>=a.order.size(): return false
	if exercise()!="sequence":
		if i!=anomaly():
			a.bad+=1
			a.pick=a.order.size()+1
			return false
		a.pick=a.order.size()
		a.good+=1
		return true
	if i!=a.order[a.pick]:
		a.pick=0
		a.bad+=1
		return false
	a.pick+=1
	if a.pick==a.order.size(): a.good+=1
	return true

func work_tick(dt:float) -> bool:
	var a=s.pilot.shift
	if not a or fishing() or not a.speed or dt<=0: return false
	a.elapsed+=dt*a.speed*60.0/SECONDS_PER_HOUR
	if a.elapsed>=a.duration:
		commit_shift()
		return true
	var t=int(a.elapsed/15.0)
	if t!=a.round:
		a.round=t
		new_ticket()
	return false

var receipt={}
func commit_shift():
	var a=s.pilot.shift
	if not a or fishing() or a.elapsed<a.duration: return
	var total=ticket_count()
	var returned=escrow() if a.key=="finish" else 0
	s.pilot.shift={}
	notice=""
	var missed=a.key=="regular" and a.good<2
	if missed:
		s.hour+=2
		s.energy=maxi(0,s.energy-10)
		s.mood=maxi(0,s.mood-3)
		note="本班少于 2 单，未交付，不计出勤。"
		log_item(note)
	elif a.key in WORK:
		perform(a.key,a.choice)
	elif a.key in GIGS:
		life_action(a.key)
	elif a.key=="late": decide("late",0)
	elif a.key=="trade": sell_batch(a.count,a.price,a.good)
	var bonus=0
	var extra_xp=0
	if a.key in ["regular","quiz","batch","team","pitch"]:
		extra_xp=mini(14,a.good*2)
		s.xp+=extra_xp
		if a.good>=ceili(total*0.75):
			learn("coding",3)
			s.skill+=1
	elif a.key!="trade":
		bonus=mini(36,a.good*3)
		cash(bonus)
	var net=s.money-a.start_cash
	if a.key in ["rush","consult","finish","side","freelance","late","trade"]: s.pilot.today_extra+=net-returned-(s.bonus if s.completed>a.start_completed else 0)
	var line="本班绩效 +%d    ·    今日交付 %d / %d"%[s.xp-a.start_xp,s.done,target()]
	if missed or a.key=="trade": line=note
	elif a.key=="quiz": line=note+"   ·   "+report
	elif notice: line=notice
	elif a.key in GIGS+["side","freelance","late"]: line="已含操作奖励 %d 元，外快直接进现金。"%bonus
	receipt={"title":a.name,"line":line,"total":total,"good":a.good,"net":net,
		"due":accrued()-a.start_due,"xp":s.xp-a.start_xp,"bonus":bonus}
	log_item("当班完成 %d/%d · 额外绩效 %+d，奖励 %+d 元"%[a.good,total,extra_xp,bonus])
	check_end()
