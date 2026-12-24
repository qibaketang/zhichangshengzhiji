extends "res://scripts/career.gd"

# Standalone Yunfan campaign. A regular career never imports this balance sheet.
const Fish=preload("res://scripts/fishing.gd")
const DEVELOPMENT_NAME="功能开发"
const TICKET_NAME="处理工单"
var resolving_fish=false
const PILOT_PLANS=[
	["普通",286,22000,1250,0,750],
	["困难",236,26000,1350,0,850],
	["极限",188,30000,1500,0,950]]
const BIKE_PRICE=1680
const MARKET_PRICES=Market.PILOT_PRICES
const Retail=preload("res://scripts/data/retail.gd")
const Room=preload("res://scripts/data/store_room.gd")
const AID=["街坊爱心餐",0,52,5,0,0,25]
const CLINIC=["社区门诊",95,0,5,0,25,45]
const PAY={2000:168,360:58,480:85,420:75,760:130}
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
	s.retail=Retail.fresh()
	s.pilot={"revision":1,"base":62,"health":88,"food_cost":0,"meals":0,"bike":false,
		"shift":{},"work_no":0,"debt_start":s.debt,"last_health":0,"last_meals":0,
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
	if not source.has("retail"):
		if source.get("zone")=="store": return false
		source=source.duplicate(true)
		source.retail=Retail.fresh()
	if not Retail.valid(source): return false
	var p=source.get("pilot")
	if not p is Dictionary or not p.has_all(s.pilot.keys()) or p.revision!=1: return false
	for k in s.pilot:
		if typeof(p[k])!=typeof(s.pilot[k]): return false
	if source.get("firm") not in [-1,0] or source.get("job") not in ["","dev"]: return false
	if p.health<0 or p.health>100 or p.debt_start<=0: return false
	if p.shift.get("key")=="fish":
		if not Fish.valid(p.shift) or source.firm!=0 or source.get("zone")!="office" or source.get("clocked")!=true: return false
		if source.get("pending")!=-1 or source.get("unread")!=false or source.get("result")!="": return false
	elif p.shift:
		var a=p.shift
		if not a.has_all(["key","name","duration","elapsed","round","order","pick","good","bad","choice","count","price","speed","lane","paid","start_xp","start_cash","start_due","start_completed"]): return false
		if a.key not in WORK+GIGS+["late","trade"] or a.lane not in [0,1,2]: return false
		if a.duration not in [60,120,180,240,300] or a.good not in range(int(a.duration/15.0)+1): return false
		if a.has("tickets") and (a.tickets not in range(3,22) or a.good>=a.tickets or a.round!=a.good): return false
		if a.elapsed<0 or a.elapsed>=a.duration or a.speed not in [0,1,2,4]: return false
		if not a.order is Array or a.order.size() not in range(3,6) or a.pick not in range(a.order.size()+2): return false
		for v in a.order:
			if v not in range(5): return false
		if a.key=="trade" and (a.count not in [12,24,40] or a.price not in [15,18,21]): return false
		if a.key in ["regular","quiz","team","batch","late","pitch"] and source.firm!=0: return false
	if source.get("zone")=="store" and p.shift: return false
	if not super(source): return false
	if s.zone=="store": s.pos=Room.clamp_point(s.pos)
	if fishing(): Fish.upgrade(s.pilot.shift)
	elif s.pilot.shift:
		var a=s.pilot.shift
		if a.key=="regular": a.name=TICKET_NAME
		if not a.has("tickets"):
			# Legacy timed shifts could be waiting on a finished or failed card.
			# Keep earned orders and any valid partial sequence, never count it twice.
			a.tickets=maxi(order_count(a.duration),a.good+1)
			var replace_order=a.pick>=a.order.size() or (a.lane==0 and a.round%2==1) or (a.lane==2 and a.round!=a.good)
			a.round=a.good
			a.elapsed=float(a.duration)*a.good/a.tickets
			a.speed=mini(1,a.speed)
			if replace_order: new_ticket()
		elif a.pick>=a.order.size(): return false
	return true

# Objectives are derived from the same facts that pay wages, clear bills
# and unlock promotions. Changing routes or loading a save needs no quest flags.
func step(title:String,detail:String,action_id:String,button:String) -> Dictionary:
	return {"title":title,"detail":detail,"id":action_id,"button":button}

func next_step() -> Dictionary:
	if s.courier:
		var stop=delivery_stop()
		var near=City.at_place(s,stop)
		return step("配送 · "+City.STOPS[stop][0],"剩 %d 分钟，本站可收 %d 元。"%[maxi(0,s.courier.end-now_minute()),s.courier.fees[s.courier.step]],"waybill","门口签收" if near else "查看运单")
	if overdue() and (s.money>=overdue() or (s.day>=s.deadline_cash and (not s.period.advance and not s.period.bridge or s.deposit or s.fund) and schedule()[0].left<0)):
		return step("补缴 %d 元"%overdue(),"第 %d 天睡前补齐。现金不够，可以找外快或周转。"%s.deadline_cash,"bank","查看欠款与周转")
	if s.firm<0: return step("重新入职","云帆科技在商务街，先找回稳定的工资。","jobs","查看招聘")
	var travel=0 if s.zone=="office" else City.quote(s,City.FIRM).walk
	var minimum=action("regular")[1]*60
	var workday=due() and now_minute()+travel+minimum<=1200
	if workday and not s.clocked:
		var hint="11 点前打卡，迟到会扣 5 点口碑。" if now_minute()+travel<660 else "按当前路线会迟到，扣 5 点口碑，今天仍可以交付。"
		if s.zone!="office": return step("到云帆科技上班",hint,"commute","选路线去公司")
		return step("去工位打卡",hint,"work","走到我的工位")
	if missed_job() and not gig_used() and now_minute()<=(13 if escrow() else 19)*60:
		var job=activity("finish")
		if not unavailable(job):
			return step("交付到期委托","最晚 %02d:00 开始，收尾可拿回 %d 元，另接外快将违约。"%[job.until-job.hours,s.contract.balance],"act_finish","查看委托")
		if hunger()==0 or s.energy+job.energy<0:
			if Retail.snack(self)>=0: return step("为委托补给","现在无法开工，"+supply_hint(),"bag","查看背包")
			if s.zone=="office" and hunger()>0 and not reason("break"): return step("为委托恢复体力","委托还差 %d 体力。先休息一小时，留意最晚开工时间。"%(-job.energy-s.energy),"lounge","前往茶水间")
			if can_refuel(): return step("为委托补给","委托需要 %d 体力，最晚 %02d:00 开始。"%[-job.energy,job.until-job.hours],"supply","定位附近商店")
	if workday and hunger()==0 and Retail.snack(self)>=0:
		return step("今日交付 %d / %d"%[s.done,target()],"空腹无法开工。"+supply_hint(),"bag","打开背包")
	if workday and hunger()==0 and can_refuel():
		return step("今日交付 %d / %d"%[s.done,target()],"空腹无法开工。"+supply_hint(),"supply","定位"+City.STOPS[City.nearest_store(s)][0])
	if workday and s.zone=="office" and (s.energy<15 or s.mood<15) and not reason("break"):
		return step("今日交付 %d / %d"%[s.done,target()],"先在茶水间休息 1 小时，可恢复 18 体力和 15 心情。","lounge","前往茶水间")
	if workday and (not reason("regular") or not fish_block() or not reason("quiz") or not reason("batch")):
		if s.zone!="office": return step("回公司交付","今日还差 %d 份，最晚 20 点完成。"%(target()-s.done),"commute","选路线回公司")
		var hint="处理工单交 1 份，攻坚答对交 2 份。今天达标再得 %d 元。"%bonus_today()
		if not s.attended: hint="先处理工单或完成功能开发，首份交付计入底薪 %d 元。"%int(salary()/5.0)
		elif reason("regular"): hint="留意时间和体力，选工位上仍可完成的任务。"
		elif s.challenge: hint="处理工单可重复交付，20 点前达标再得 %d 元。"%bonus_today()
		return step("今日交付 %d / %d"%[s.done,target()],hint,"work","前往工位")
	if not review_block():
		return step("申请晋升","升到%s，月薪增加 %d 元。"%[next_role(),raise_amount()],"meeting","去会议桌申请")
	if s.deadline and s.paid and not reason("regular"):
		return step("推进项目 %d / %d"%[s.progress,s.project_goal],"第 %d 天截止，完成可拿 %d 元，继续交付也能推进。"%[s.deadline,s.bonus],"work","前往工位")
	if not office_cost("late","stay"):
		return step("加班赚现钱","收尾两小时可拿 58 元，不占外快名额，也可以准时下班。","late","看看加班安排")
	if "delivery" in s.activities and pressure().level and not street_offer(City.DELIVERY).why:
		return step("回站取货","今天还可以取货 %d 趟，走回跑单站看看路线和工钱。"%(3-s.activities.count("delivery")),"dispatch_map","定位跑单站")
	if not gig_used() and hunger()>0 and not missed_job() and (not weekend() or pressure().level or s.money<300):
		var courier=street_offer(City.DELIVERY)
		var stall=street_offer(City.MARKET)
		if not courier.why or not stall.why:
			var pitch="帮厨合格三碗包饭，酒吧 17 点开门。配送按趟结，摆摊要垫钱。"
			if courier.why: pitch=stall.info
			elif stall.why: pitch=courier.info
			return step("下班赚外快" if s.paid else "安排今天的外快",pitch,"sidejob","比较时间和报酬")
		for id in ["rush","relief"]:
			var job=activity(id)
			if not activity_block(job) and now_minute()+activity_trip(job)+job.hours*60<=job.until*60:
				return step("临时工补现金","%s需 %d 小时，工钱 %d 元，现场结清。"%[job.name,job.hours,job.cash],"act_rush","查看现场邀约")
		if not activity_block(activity("contract")):
			return step("明日委托","先收 %d 元，明天交付再收尾款。失约需退预付，还会扣口碑。"%contract_advance(),"act_contract","查看委托风险")
	var gap=-schedule()[0].left
	if gap>0:
		if salary_limit()>=gap:
			return step("今晚差 %d 元"%gap,"可预支 %d 元补齐，发薪时会从工资中抵扣。"%salary_limit(),"finance","查看周转方案")
		var park=City.quote(s,City.GARDEN)
		if not old_rent() and not under_contract() and not locked_tonight() and park.walk_ok and (gap<=daily_rate() or s.period.advance or s.period.bridge):
			return step("今晚差 %d 元"%gap,"去公园可省日租 %d 元，体力恢复较少，雨夜更伤健康。按 B 也可查账。"%daily_rate(),"garden_route","查看公园路线")
		return step("今晚差 %d 元"%gap,"查看账单、存款和可用周转额度，确认睡前还差多少。","bank","查看账单")
	if now_minute()<1200 and (hunger()<15 or s.energy<20 or s.mood<30):
		if hunger()<15 and Retail.snack(self)>=0: return step("补充状态",supply_hint(),"bag","从背包选食物")
		if hunger()<15 and can_refuel(): return step("晚饭时间",supply_hint()+"，睡前留意健康变化。","supply","定位附近商店")
		if not activity_block(activity("breeze")) and now_minute()+City.quote(s,City.COURT).walk+60<=1320:
			return step("海边歇脚","去球场吹一小时海风，免费恢复 16 体力和 13 心情。","act_breeze","看看路线")
	if now_minute()<1140 and (s.paid or weekend()) and not activity_block(activity("read")) and now_minute()+City.quote(s,City.BOOKS).walk+120<=1320:
		return step("下班去读书" if s.paid else "周末充电","潮汐书屋自习 2 小时，专业 +3，架构熟练度 +3。也可以提前休息。","act_read","查看书屋活动")
	if s.hour>=19 or not fits(2):
		return step("今日达标" if s.paid else "准备休息","确认今晚的账单和健康变化，20 点前睡觉恢复更多。","sleep","查看睡前结算")
	return step("自由安排","留点时间休息，也可以去街区找机会，积攒晋升所需的能力。","today","看看今日机会")

func advance(real_seconds:float):
	if s.hour<24 and not s.result and s.pending<0 and not s.pilot.shift:
		spend_minutes(real_seconds*60.0/SECONDS_PER_HOUR*s.speed)

func sign_block(index:int,job:String) -> String:
	if index!=0 or job!="dev": return "试点仅开放云帆科技"
	return super(index,job)

func grace_days() -> int: return 2
func target() -> int: return 3 if s.firm==0 else 0
func bonus_today() -> int: return [50,85,125,185,265,380,540,780][s.level]
func expenses() -> int: return super()+308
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
	return mini(260,floori(gross()*0.2))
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
	if action_id in ["stay","outside"] and hunger()<=0: return supply_hint()
	if action_id=="outside":
		if gig_used(): return "今天已接过一份外快"
		if not fits(1,20): return "20:00 前时间不足"
		if s.energy<10: return "至少需要 10 体力"
		if commit_warning(): return "今天还有到期委托"
	return super(id,action_id)

func headline() -> Array:
	var scene=super()
	if scene_id()==2 and trust(0)>=3:
		scene[1]="负责人争取到了留任奖"
		scene[2]=coworker(0)+"知道老客户找你做私单，特意申请了一笔留任奖。你想怎么回复？"
		scene[3][0]=["outside","还是接下客户的私单","占外快名额，1 小时，体力 -10，现金 +105，信任 -1，口碑 -5"]
	elif scene_id()==2:
		scene[1]="老客户的试单"
		scene[2]="客户想请你单独接下这次试单。现在收现钱，还是让公司一起做？"
		scene[3][0]=["outside","私下接单","占外快名额，1 小时，体力 -10，现金 +105，信任 -1，口碑 -5"]
	return scene

func decide(id:String,index:int) -> bool:
	if id=="news" and index==0 and not office_cost(id,"outside") and scene_id()==2:
		s.office.headline=s.day
		s.side=true
		spend_minutes(60)
		s.energy-=10
		change_trust(0,-1)
		s.rep=maxi(0,s.rep-5)
		side_cash(105)
		unlock("side","第一笔兼职收入")
		note="客户试单 +105 元，体力 -10，负责人信任 -1，口碑 -5"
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
		"side": a[2]=-56-s.abilities[2]*3
		"freelance": a[2]=-98-s.abilities[2]*3-expert()*60-skill_rank("coding")*12
		"meal": a[2]=18
		"cake": a[2]=34
		"batch": a[1]=3 if s.level<4 else 2
	if id=="regular": a[1]=2 if s.level<2 else 1
	if id=="team": a[1]=1
	if id=="regular" and resolving_fish: a=[DEVELOPMENT_NAME,2,0,-5,15,1,0,8]
	if id=="break":
		a[0]="休息片刻"
		a[4]=15
	if id in WORK:
		var modifier=food_energy() if not resolving_fish else (-9 if hunger()<20 else 0)
		a[3]=mini(-1,a[3]+modifier)
	return a

func perform(id:String,choice:int=-1):
	var prior=now_minute()
	super(id,choice)
	if id in ["meal","coffee","cake"] and now_minute()>prior:
		add_food({"meal":45,"coffee":12,"cake":32}[id],0,action(id)[2])

func reason(id:String) -> String:
	if id=="batch" and not can_batch(): return "职级 3 且累计达标 5 天解锁"
	if id in WORK and hunger()<=0: return supply_hint()
	if id in ["coffee","cake"] and not City.at_place(s,City.CAFE): return "请到海风咖啡馆"
	if id in ["meal","rest"] and s.zone!="home": return "请到公寓"
	if id=="break" and s.zone!="office": return "请到公司茶水间"
	if id=="side" and (not City.street(s) or City.distance(s,City.CAFE)>110): return "先去海风咖啡馆"
	if id in ["side","freelance"] and gig_used(): return "今天已接过一份外快"
	return super(id)

func activity(id:String) -> Dictionary:
	var a=super(id)
	if not a: return a
	match id:
		"rush","relief":
			a.cash=20*a.hours+scene_index()*2+(s.contacts[0]*3 if id=="rush" else 0)
		"consult": a.cash=150+s.level*42+s.contacts[2]*16
	return a

func activity_block(a:Dictionary) -> String:
	if not a: return "暂不可用"
	if a.id in ["rush","relief","consult","contract","tender","finish"]:
		if gig_used(): return "外快每天选一类"
		if hunger()<=0: return supply_hint()
	return super(a)

func life_action(id:String) -> bool:
	var prior=s.money
	var ok=super(id)
	if ok and id=="contract": s.pilot.today_extra+=contract_advance()
	if ok and id in ["rush","relief"]: s.pilot.today_extra+=s.money-prior
	if ok and id=="outing": add_food(35,0,50)
	return ok

# Finish previously saved v6 counter shifts under their original quoted terms.
func legacy_demand(price:int) -> int:
	return maxi(4,[22,31,14,28,24,18][scene_index()]+s.contacts[0]*2+mini(5,s.sales)-2*(price-15))

func legacy_sale(count:int,price:int,served:int) -> bool:
	if count not in [12,24,40] or price not in [15,18,21] or "market" in s.activities: return false
	if s.hour<17:
		s.hour=17
		s.minute=0.0
	s.hour+=3
	s.energy-=24
	var customers=maxi(0,legacy_demand(price)+roll(11,17)-8)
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

func hunger_at(minute:int) -> int: return clampi(s.pilot.base-floori((minute-480)/FOOD_RATE),0,100)
func hunger() -> int: return hunger_at(now_minute())
func food_energy() -> int: return 4 if hunger()>=65 else (-9 if hunger()<20 else 0)
func morale_bonus() -> int: return 4 if s.mood>=75 else (-3 if s.mood<35 else 0)
func order_count(minutes:int) -> int:
	return clampi(int(minutes/60.0)+1,3,5)+int(s.energy<30)

func add_food(amount:int,health:int,cost:int):
	var p=s.pilot
	p.base=mini(100,hunger()+amount)+floori((now_minute()-480)/FOOD_RATE)
	p.health=mini(100,p.health+health)
	p.food_cost+=cost
	p.meals+=1

func eat_skewer() -> bool:
	if not can_eat_skewer() or busy(): return false
	s.stall.stock-=1
	s.stall.meal_after=s.stall.history.size()-1
	add_food(18,0,0)
	log_item("摊主晚饭 · 库存 -1，成本已计入进货款")
	return true

func can_refuel() -> bool:
	var nearest=City.nearest_store(s)
	if s.money<8 and "food3" in s.activities: return false
	return now_minute()+City.quote(s,nearest).walk+(AID[6] if s.money<8 else Retail.ITEMS[0][6])<=City.MIDNIGHT

func supply_hint() -> String:
	var snack=Retail.snack(self)
	if snack>=0: return "背包里有"+Retail.ITEMS[snack][0]+"，可以直接食用"
	var place=City.STOPS[City.nearest_store(s)][0]
	if s.money<8:
		if "food3" in s.activities: return "今天已领过爱心餐，明天可再领"
		return place+"收银台可领爱心餐"
	return place+"有面包和便当"

func enter_store(shop:int) -> bool:
	if shop not in City.SHOPS or not City.at_place(s,shop) or not Retail.available(s): return false
	s.retail.shop=shop
	s.zone="store"
	s.pos=Room.ENTRANCE
	return true

func leave_store():
	if s.zone!="store": return
	s.retail.basket.clear()
	City.doorstep(s,s.retail.shop)

func meal_reason(i:int) -> String:
	if i==4:
		if not City.at_place(s,City.CLINIC): return "请到滨海公园社区门诊"
	elif i==3:
		if Room.nearby(s)!=Room.TILL: return "请到收银台"
		if Retail.snack(self)>=0: return "背包里还有食物，请先吃完"
	else: return "请在店内选购"
	var a=CLINIC if i==4 else AID
	if s.result or s.unread or s.pending>=0 or s.pilot.shift: return "先完成当前事务"
	if i==3 and s.money>=8: return "现金不足 8 元可领"
	if i in [3,4] and ("food"+str(i)) in s.activities: return "今天已用过"
	if s.money<a[1]: return "现金不足"
	if i==4 and s.pilot.health>=100: return "健康已满"
	if i<4 and hunger()>=90: return "已经吃饱了"
	if now_minute()+a[6]>City.MIDNIGHT: return "时间不够"
	return ""

func eat(i:int) -> bool:
	if meal_reason(i): return false
	var a=CLINIC if i==4 else AID
	spend_minutes(a[6])
	cash(-a[1])
	s.activities.append("food"+str(i))
	s.energy=mini(100,s.energy+a[3])
	s.mood=mini(100,s.mood+a[4])
	if i<4: add_food(a[2],a[5],a[1])
	else: s.pilot.health=mini(100,s.pilot.health+a[5])
	note=a[0]+("  -%d 元"%a[1] if a[1] else "  免费")+"    饱腹 %d    体力 %d    心情 %d"%[hunger(),s.energy,s.mood]
	if i==4: note="看诊 -%d 元   健康 %d"%[a[1],s.pilot.health]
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
	if sleeping_out(): delta-=14 if scene_index()==2 else 9
	return clampi(s.pilot.health+delta,0,100)-s.pilot.health

func rest_effect() -> Dictionary:
	var rest=super()
	rest.health=health_change()
	rest.food=clampi(hunger()-12,12,78)
	if s.pilot.health+rest.health<45: rest.energy=maxi(0,rest.energy-25)
	if rest.food<=15: rest.energy=maxi(0,rest.energy-12)
	return rest

func settle():
	if s.result or s.unread or s.pending>=0 or s.pilot.shift or s.stall or s.venue_game: return
	var p=s.pilot
	leave_store()
	var rest=rest_effect()
	super()
	p.last_health=rest.health
	p.health+=rest.health
	p.sick=p.health<45
	p.last_food_cost=p.food_cost
	p.last_meals=p.meals
	p.base=rest.food
	p.food_cost=0
	p.meals=0
	p.today_extra=0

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

# No money, time or experience is posted twice. Persist the running shift, then commit at the end.
func fishing() -> bool:
	return s.pilot.shift.get("key")=="fish"

func fish_block() -> String:
	if busy() or s.courier or s.stall: return "先完成当前事务"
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
	if busy() or s.courier or s.stall: return false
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
		if key in ["rush","pitch"]: return false
		var a=activity(key)
		if unavailable(a): return false
		hours=a.hours
		label=a.name
	elif key=="late":
		if office_cost("late","stay"): return false
		hours=2
		label="临时加班"
	else: return false
	s.pilot.work_no+=1
	s.pilot.shift={"key":key,"name":label,"lane":lane,"choice":choice,"count":count,"price":price,
		"duration":hours*60,"elapsed":0.0,"round":0,"order":[],"pick":0,"good":0,"bad":0,
		"tickets":order_count(hours*60),"speed":1,"paid":s.paid,"start_xp":s.xp,"start_cash":s.money,
		"start_due":accrued(),"start_completed":s.completed}
	new_ticket()
	return true

func shift_start() -> int:
	return maxi(17*60,now_minute()) if s.pilot.shift.get("key")=="trade" else now_minute()

func shift_clock() -> String:
	var at=shift_start()+int(s.pilot.shift.elapsed)
	return "%02d:%02d"%[int(at/60.0),at%60]

func ticket_count() -> int: return s.pilot.shift.tickets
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
	if a.lane==2 and a.round%2: return "change"
	return "sequence"

func change_due() -> int:
	var a=s.pilot.shift
	return 100-(1+int(a.round/2.0)%4)*a.price

func anomaly() -> int:
	return (s.pilot.shift.order[0]+s.pilot.shift.round+1)%5

func hit_piece(i:int) -> bool:
	var a=s.pilot.shift
	if not a or fishing() or not a.speed or i not in range(5): return false
	var change=exercise()=="change"
	var expected=anomaly() if change else a.order[a.pick]
	if i!=expected:
		a.bad+=1
		return false
	a.pick+=1
	if not change and a.pick<a.order.size(): return true
	a.good+=1
	a.round=a.good
	a.elapsed=float(a.duration)*a.good/a.tickets
	if a.good==a.tickets: commit_shift()
	else: new_ticket()
	return true

func abandon_shift():
	if s.pilot.shift and not fishing(): s.pilot.shift={}

func career_shift() -> bool:
	return s.pilot.shift.key in ["regular","quiz","batch","team","pitch"]

# Short orders keep the original maximum payout for each job length.
func order_equivalent(good:int) -> int:
	var a=s.pilot.shift
	return roundi(a.duration/15.0*good/a.tickets)

func order_reward(good:int) -> int:
	var a=s.pilot.shift
	if career_shift():
		var cap=mini(14,int(a.duration/15.0)*2)
		return maxi(0,roundi(float(cap)*good/a.tickets)+morale_bonus())
	return mini(12,order_equivalent(good))

var receipt={}
func commit_shift():
	var a=s.pilot.shift
	if not a or fishing() or a.good<2: return
	var total=ticket_count()
	var career=career_shift()
	var served=order_equivalent(a.good)
	var reward=order_reward(a.good)
	var mood_bonus=morale_bonus() if career else 0
	var before=[s.energy,s.mood,hunger(),s.done]
	var returned=escrow() if a.key=="finish" else 0
	s.pilot.shift={}
	notice=""
	if a.key in WORK:
		perform(a.key,a.choice)
	elif a.key in GIGS:
		legacy_gig=a.key in ["rush","pitch"]
		life_action(a.key)
		legacy_gig=false
	elif a.key=="late": decide("late",0)
	elif a.key=="trade": legacy_sale(a.count,a.price,served)
	var bonus=0
	var extra_xp=0
	if career:
		extra_xp=reward
		s.xp+=extra_xp
		if a.good>=ceili(total*0.75):
			learn("coding",3)
			s.skill+=1
	elif a.key!="trade":
		bonus=reward
		cash(bonus)
	var net=s.money-a.start_cash
	if a.key in ["consult","finish","side","freelance","late","trade"]: s.pilot.today_extra+=net-returned-(s.bonus if s.completed>a.start_completed else 0)
	if a.key=="rush": s.pilot.today_extra+=bonus
	var line="本班绩效 +%d    ·    今日交付 %d / %d"%[s.xp-a.start_xp,s.done,target()]
	if a.key=="trade": line=note
	elif a.key=="quiz": line=note+"   ·   "+report
	elif notice: line=notice
	elif a.key=="pitch": line="汇报已完成，绩效计入晋升，不占今日外快。"
	elif a.key in GIGS+["side","freelance","late"]: line="已含操作奖励 %d 元，外快直接进现金。"%bonus
	receipt={"title":a.name,"line":line,"total":total,"good":a.good,"net":net,
		"due":accrued()-a.start_due,"xp":s.xp-a.start_xp,"bonus":bonus,"morale":mood_bonus,
		"energy":s.energy-before[0],"mood":s.mood-before[1],"food":hunger()-before[2],"units":s.done-before[3]}
	log_item("当班完成 %d/%d · 额外绩效 %+d，奖励 %+d 元"%[a.good,total,extra_xp,bonus])
	check_end()
