extends RefCounted

const People=preload("res://scripts/data/neighbors.gd")
const City=preload("res://scripts/data/city.gd")
const Table=preload("res://scripts/data/table_play.gd")
# host, display title, minutes, cash cost, stamina cost
const RULES={
	"collect":[0,"沿路拾荒",35,0,5],"walk":[0,"沿海散步",20,0,0],
	"cards":[1,"二十一点",20,3,0],"chess":[1,"五子棋",25,3,0],
	"pool":[1,"六杆清台",25,6,2],"slots":[1,"水果老虎机",5,2,0],
	"mix":[2,"吧台调饮",120,0,18],"listen":[2,"点杯苏打听唱片",25,12,0],
	"cook":[3,"后厨煮面",90,0,15],"meal":[3,"葱油拌面",15,12,0],
	"scratch":[4,"海风刮刮乐",5,5,0]}
const ACTIONS=[["collect","walk","camp"],["cards","chess","pool","slots"],["mix","listen"],["cook","meal"],["scratch"]]
const FRUIT=["樱桃","橘子","葡萄","铃铛","星星"]
const FLAVORS=["青柠","橙汁","蓝柑","莓果"]
const DRINKS=["海岸日出","深海气泡","落日港湾","蓝鲸特调"]
const BEATS=9
const NOODLES=["细面","宽面","刀削面"]
const PARK_EVENTS=[
	["石阶上有一只被钓线缠住脚的白鹭。它留意着我手上的动作。","蹲下解开钓线","去叫周叔","白鹭在沙地上试了两步，忽然扑起一阵风。周叔站得很远，冲我竖了个拇指。","周叔带着剪刀来了。我替他挡住风，直到那只鸟飞起来。"],
	["石桌下有个旧饭盒。里面装的全是渡船票，盖子上贴着失物招领的号码。","交给值班室","留在原处守着","周叔一眼就认出了失主。他说，这个人每年都带着票根来拍一张照片。","有位阿婆匆匆赶来。她说，第一张票是和老伴第一次见面那天的。"],
	["亭子里有人用木吉他试音。最后一句总是唱到一半就停住。","跟着打拍子","坐着听完","他笑了，说就缺这么一个鼓手。下次再来，兴许还能碰上。","尾音被轮渡的汽笛接住。我好久没这么安静地坐一会儿了。"],
	["早班船刚到。一群晨练的阿姨把音箱往旁边挪了挪，给我让出一个位置。","跟着学两招","在长椅上晒太阳","最后一个动作我还没跟上，周叔已经把我的糗样拍进了观鸟相册。","晒热的长椅像一块刚出锅的烤红薯。起身时，肩膀松快了些。"],
	["雨下大了，值班室的窗台上堆着一摞还没收走的旧书。周叔正往上盖塑料布。","一起把书搬进去","等雨小了再走","书页间掉出一枚压扁的银杏叶。周叔送给了我，说是老码头最后一棵树上的。","我数着檐下的水滴，发觉比坐在电脑前更容易集中精神。"],
	["路灯一盏盏灭了。周叔拎着手电，弯下腰贴着草地找什么。","陪他找掉落的钥匙","坐下来看看夜景","原来钥匙卡进了石板缝里。周叔笑我眼睛尖，说这样的眼神适合看星星。","我在对岸的写字楼里找自己的那扇窗。还亮着灯。今晚，换我先说晚安。"],
	["帆船比赛刚结束，一只迷路的风筝挂在了灌木丛里。线的另一端握在一个小男孩手上。","帮他收好风筝","教他顺着风松线","那孩子跑过来还了我一片蓝色的风筝尾巴。周叔替我把它系到了背包上。","风筝越飞越高。孩子回过头大喊，我学会了！我跟着他一起笑。"]]
# Each choice carries [friendship with the keeper, energy, mood].
const PARK_EFFECTS=[
	[[1,0,12],[0,6,8]],[[1,0,12],[0,5,10]],[[0,0,17],[0,8,9]],
	[[1,4,9],[0,10,6]],[[1,0,15],[0,8,7]],[[1,0,14],[0,5,10]],
	[[1,0,11],[0,5,12]]]

static func park_story(r,start:int) -> int:
	if r.scene_index()==2: return 4
	if start>=21*60: return 5
	if start<10*60: return 3
	if start>=17*60: return 2
	if r.weekend() or r.scene_index()==3: return 6
	return (r.s.seed+r.s.day)%2

static func park_hint(g:Dictionary,index:int) -> String:
	var a=PARK_EFFECTS[g.story][index]
	var hint="交情 +1" if a[0] else ""
	if a[1]: hint+=("  " if hint else "")+"体力 +%d"%a[1]
	return hint+"  心情 +%d"%a[2]

static func price(s:Dictionary,key:String) -> int:
	if key in ["cards","chess","pool"] and s.chapters[1]==3 and "free_table" not in s.activities: return 0
	if key=="meal" and s.chapters[3]==3 and "meal" not in s.activities: return 6
	return RULES[key][3]

static func block(r,key:String) -> String:
	var s=r.s
	if not key in RULES: return "请选择活动"
	var a=RULES[key]
	if not People.can_talk(r,a[0]): return "请先处理当前事务"
	if r.now_minute()+a[2]>People.HOURS[a[0]][1]*60: return "打烊前时间不足"
	if key in ["collect","walk","listen"] and key in s.activities: return "明天再来"
	if key in ["slots","scratch"] and s.activities.count(key)>=3: return "今日已玩 3 次"
	if key in ["mix","cook"]:
		if s.side or (s.has("pilot") and r.gig_used()): return "今天已接过外快"
		if r.hunger_at(r.now_minute())<=0: return "先吃点东西"
		if r.commit_warning() and r.now_minute()<=(13 if r.escrow() else 19)*60: return "先交付到期委托"
	if key=="meal" and s.has("pilot") and r.hunger()>=95: return "已经吃饱了"
	if s.money<price(s,key): return "现金不足"
	if s.energy<a[4]: return "体力不足"
	return ""

static func begin(r,key:String) -> bool:
	if block(r,key): return false
	var s=r.s
	var a=RULES[key]
	var cost=price(s,key)
	var rng=RandomNumberGenerator.new()
	s.games_played+=1
	rng.seed=s.seed*443+s.day*751+s.games_played*2329
	var g={"key":key,"host":a[0],"cost":cost,"done":false,"info":"","score":0,"round":0,
		"before":[s.energy,s.friends[a[0]],r.hunger_at(r.now_minute())]}
	s.venue_game=g
	s.activities.append(key)
	if cost: r.cash(-cost)
	elif a[3]: s.activities.append("free_table")
	s.energy-=a[4]
	r.spend_minutes(a[2])
	r.log_item(a[1]+" · %d 分钟"%a[2]+("  -%d 元"%cost if cost else ""))
	match key:
		"cards","chess","pool": g.merge(Table.create(key,rng))
		"mix","cook":
			s.side=true
			g.orders=[]
			g.marks=[]
			for j in 5:
				g.orders.append(rng.randi_range(0,3 if key=="mix" else 2))
				g.marks.append(rng.randi_range(28,76))
			g.picked=-1
			g.elapsed=0.0
			g.notice=""
			g.tray=[-1,-1,-1]
			g.boil=[0,0,0]
			g.loaded=0
			g.beats=0
		"slots":
			g.reels=[rng.randi_range(0,4),rng.randi_range(0,4),rng.randi_range(0,4)]
			g.elapsed=0.0
		"scratch":
			g.win=rng.randi_range(1,9)
			var chance=rng.randi_range(0,99)
			g.prize=50 if chance<1 else (15 if chance<6 else (5 if chance<36 else 0))
			g.numbers=[]
			var target=rng.randi_range(0,5)
			for j in 6:
				var number=rng.randi_range(1,8)
				if number>=g.win: number+=1
				g.numbers.append(g.win if j==target and g.prize else number)
			g.scraped=[]
			g.scraped.resize(6*48)
			g.scraped.fill(false)
		"collect":
			g.spots=[]
			g.found=[]
			var positions=[Vector2(156,578),Vector2(303,627),Vector2(419,580),Vector2(551,634),Vector2(676,584),Vector2(824,555),Vector2(958,628),Vector2(1102,590),Vector2(1229,638),Vector2(1349,548),Vector2(1448,627)]
			for j in 9:
				var p=positions.pop_at(rng.randi_range(0,positions.size()-1))
				g.spots.append([roundi(p.x)+rng.randi_range(-22,22),roundi(p.y)+rng.randi_range(-16,16),j%3])
		"walk":
			g.story=park_story(r,r.now_minute()-a[2])
		"meal":
			if s.has("pilot"): r.add_food(40,1,cost)
			s.energy=mini(100,s.energy+12)
			finish(r,0,5,"葱油熬得正好，面碗见了底。罗姨往我这边推了推装着小菜的碟子。")
		"listen":
			s.energy=mini(100,s.energy+10)
			finish(r,0,22,"唱片转到最后一圈，我才发现自己一直在用鞋尖打拍子。")
	return true

static func finish(r,pay:int,relief:int,info:String) -> bool:
	var s=r.s
	var g=s.venue_game
	if not g or g.done: return false
	g.done=true
	g.info=info
	g.pay=pay
	g.mood=clampi(s.mood+relief,0,100)-s.mood
	s.mood+=g.mood
	if pay>0:
		if g.key in ["mix","cook","collect"]: r.side_cash(pay)
		else: r.cash(pay)
	r.note=RULES[g.key][1]+" · 净收 %+d 元    心情 %+d"%[pay-g.cost,g.mood]
	r.log_item(r.note)
	return true

static func wage(g:Dictionary) -> int:
	return g.round*4+g.score*6 if g.key=="mix" else g.round*3+g.score*4

static func settle_work(r) -> bool:
	var s=r.s
	var g=s.venue_game
	var bar=g.key=="mix"
	var n=g.score
	var earned=wage(g)
	if n>=3:
		if bar and s.chapters[2]==3: s.energy=mini(100,s.energy+10)
		if not bar:
			if s.has("pilot"): r.add_food(32,0,0)
			else: s.energy=mini(100,s.energy+8)
		s.friends[g.host]=mini(10,s.friends[g.host]+1)
	if earned: r.unlock("side","第一份零工收入")
	return finish(r,earned,4 if n==5 else (1 if n>=3 else -2),
		"完成 %d / 5 份，合格 %d 份。工钱 %d 元。"%[g.round,n,earned]+("交班了，收好围裙。" if g.round<5 else ("配好的饮料都送出去了。" if bar else "收好围裙，下回还来。"))+("  罗姨留了份员工餐。" if not bar and n>=3 else "")+("  燕宁留我歇了会儿。" if bar and n>=3 and s.chapters[2]==3 else ""))

static func collect_pay(g:Dictionary) -> int:
	var amount=0
	for i in g.found:
		if g.spots[i][2]<2: amount+=1
	return amount

static func reveal(r) -> bool:
	var g=r.s.venue_game
	if not g or g.done: return false
	if g.key=="scratch":
		return finish(r,g.prize,2 if g.prize>5 else 0,"幸运号 %d。"%g.win+("刮到了相同数字，奖金 %d 元。"%g.prize if g.prize else "这张没有中奖。"))
	if g.key=="slots":
		var n=g.reels.count(g.reels[0])
		var pay=15 if n==3 else (2 if n==2 or g.reels[1]==g.reels[2] else 0)
		return finish(r,pay,2 if pay>2 else 0,"  ·  ".join([FRUIT[g.reels[0]],FRUIT[g.reels[1]],FRUIT[g.reels[2]]])+("    兑得 %d 元"%pay if pay else "    没有连线"))
	return false

static func leave(r) -> bool:
	var g=r.s.venue_game
	if not g: return false
	if g.done:
		r.s.venue_game={}
		return true
	match g.key:
		"mix","cook": return settle_work(r)
		"collect":
			var amount=collect_pay(g)
			return finish(r,amount,4 if amount>=5 else 0,"回收站收下了 %d 件瓶罐和纸箱。"%amount)
		"slots","scratch": return reveal(r)
		_: return finish(r,0,0,"中途离开，已经花掉的时间和费用不会退回。")

static func pour(g:Dictionary) -> int:
	return roundi(pingpong(g.elapsed*48.0,100.0))

static func work_result(r,good:bool,desc:String) -> bool:
	var g=r.s.venue_game
	g.round+=1
	if good: g.score+=1
	g.notice=desc
	g.picked=-1
	g.elapsed=0.0
	if g.round==5 or (g.key=="cook" and g.beats>=BEATS and g.tray==[-1,-1,-1]): return settle_work(r)
	return true

static func cook(r,id:String,index:int) -> bool:
	var g=r.s.venue_game
	if id=="stir":
		if g.tray==[-1,-1,-1] or g.beats>=BEATS: return false
		g.beats+=1
		for j in 3:
			if g.tray[j]>=0: g.boil[j]+=1
		return true
	if index not in range(3): return false
	if g.tray[index]<0:
		if g.loaded>=5 or g.beats>=BEATS: return false
		g.tray[index]=g.orders[g.loaded]
		g.boil[index]=0
		g.loaded+=1
		return true
	var delta=g.boil[index]-g.tray[index]-2
	g.tray[index]=-1
	return work_result(r,delta==0,"刚好，出餐！" if delta==0 else ("面还有点硬" if delta<0 else "煮过头啦"))

static func input(r,id:String,index:int=-1) -> bool:
	var s=r.s
	var g=s.venue_game
	if not g or g.done: return false
	var outcome=0
	match g.key:
		"cook":
			if id in ["stir","pot"]: return cook(r,id,index)
		"mix":
			if id=="flavor" and index in range(4) and g.picked<0:
				g.picked=index
				g.elapsed=0.0
				return true
			if id=="stop" and g.picked>=0:
				var target=g.marks[g.round]
				var v=pour(g)
				var right=g.picked==g.orders[g.round]
				var good=right and absi(v-target)<=10
				return work_result(r,good,"第 %d 杯 · %d 格 · "%[g.round+1,v]+("刚刚好！" if good else ("用错了原料" if not right else "没停在刻度内")))
		"walk":
			if id!="park" or index not in [0,1]: return false
			var effect=PARK_EFFECTS[g.story][index]
			s.friends[0]=mini(10,s.friends[0]+effect[0])
			s.energy=mini(100,s.energy+effect[1])
			return finish(r,0,effect[2],PARK_EVENTS[g.story][3+index])
		"collect":
			if id!="found" or index not in range(g.spots.size()) or index in g.found: return false
			g.found.append(index)
			if collect_pay(g)==6: return leave(r)
			return true
		"cards":
			if id not in ["hit","stand"]: return false
			outcome=Table.blackjack(g,id=="hit")
		"chess":
			if id!="stone" or index not in range(Table.N*Table.N) or g.grid[index]: return false
			outcome=Table.stone(g,index)
		"pool":
			if id=="strike": return Table.strike(g)
		"slots","scratch":
			if id=="reveal": return reveal(r)
	if outcome: return end_match(r,outcome)
	return g.key in ["cards","chess"]

static func end_match(r,outcome:int) -> bool:
	var g=r.s.venue_game
	if not g or g.done: return false
	g.outcome=outcome
	var line="赢了！乔一川笑着说，下一局他可要认真了。" if outcome==1 else ("平局，谁也没让谁。" if outcome==2 else "差一点。乔一川给我复盘了最后一步。")
	if g.key=="pool": line="用掉 %d 杆，落袋 %d 球。"%[g.shots,Table.scored(g)]+line
	if outcome==1 and "club_win" not in r.s.activities:
		r.s.activities.append("club_win")
		r.s.friends[1]=mini(10,r.s.friends[1]+1)
	return finish(r,0,20 if outcome==1 else 8,line)
