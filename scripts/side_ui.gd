extends "res://scripts/services.gd"

const Courier=Career.Courier
const Market=Career.Market
const SEAFOAM=Color("afe6cc")
const PEACH=Color("ffba89")
var stock=12
var price=15
var method=0
var restock=false
var selected_route="pickup"
var stop_for_sleep=false

func clock_at(minute:int) -> String:
	return "%02d:%02d"%[int(minute/60.0),minute%60]

func dispatch_panels():
	match panel:
		"delivery": delivery_board()
		"route_info","waybill","handoff": waybill_panel()
		"return_order":
			dialog("退回剩余包裹","bolt",396,814,false)
			txt("本单已收 ¥ %d，退单后这笔钱仍然保留。"%s.courier.paid,768,top+30,26,GREEN,1)
			txt("心情 -%d，已经取货的这一趟算入今日次数。"%mini(2,s.mood),768,top+88,24,INK,1)
			txt("未签收的货物超时会扣 5 点心情。",768,top+143,22,BLUE,1)
			duo("waybill","继续配送","return_ok","退单并去休息" if stop_for_sleep else "确认退单",top+198)
		"delivery_done": delivery_done()
		"market": market_panel()
		"wait_market": wait_market_panel()
		"stall": stall_panel()
		"wrap_up": wrap_up_panel()
		"market_done": market_done()
		"sidejob": sidejob_panel()

func parcel(x:int,y:int,accent:Color):
	slab(x-32,y-25,64,51,INK,4)
	fill(x-28,y-21,56,43,accent)
	fill(x-27,y-20,54,7,LIGHT)
	fill(x-8,y-20,16,18,EDGE)
	fill(x-28,y+14,56,7,Color("53243444"))
	fill(x+2,y+4,20,11,PAPER)
	fill(x+5,y+7,10,4,INK)
	for i in 3:
		fill(x-44-i*5,y+13-12*i,8+i*3,4,accent)

func route_line(d:Dictionary) -> String:
	var names=[]
	for stop in d.stops: names.append(City.STOPS[stop][0])
	return "  >  ".join(names)

func delivery_board():
	dialog("滨海跑单站    /    "+run.city_name()+"   ·   "+run.time_label(),"bolt",756,1044)
	var x=dialog_x+30
	var w=dialog_w-60
	box(x,top,w,93,NAVY)
	parcel(x+78,top+46,GOLD)
	txt("取件 %d 分钟  ·  签收 %d 分钟  ·  末站可赚小费"%[Courier.PREP,Courier.SIGN],x+146,top+30,24,LIGHT,0,w-407)
	var grow=mini(5,s.delivery_count)
	txt("已送完 %d 单，前 5 单提高报价"%s.delivery_count if grow<5 else "熟手报价已满级",x+146,top+64,21,CYAN)
	txt(("骑行" if City.biking(s) else "步行")+"    体力 %d"%s.energy,x+w-24,top+46,24,GOLD,2)
	for i in 3:
		var d=run.dispatch(Courier.IDS[i])
		var why=run.dispatch_block(d)
		var y=top+113+120*i
		var hover=not why and hit("route_"+d.id,x,y,w,106)
		var accent=[SEAFOAM,Color("addbfa"),PEACH][i]
		box(x,y,w,106,Color("e8deca") if why else (Color("ffe6a1") if hover else LIGHT),hover)
		slab(x+17,y+15,158,75,NAVY if why else accent,5)
		txt(d.title,x+96,y+37,24,LIGHT if why else INK,1)
		txt("体力 -%d"%d.energy,x+96,y+68,21,PAPER if why else INK,1)
		txt(route_line(d),x+202,y+35,26,INK,0,475)
		txt(why if why else "含取送约 %d 分钟    ·    %s 前签收"%[d.duration,clock_at(d.end)],x+202,y+72,21,RED if why else BLUE,0,483)
		txt("¥ %d"%d.pay,x+w-68,y+35,31,MUTE if why else GREEN,2)
		txt("另可得 ¥ %d"%d.tip,x+w-66,y+73,21,MUTE if why else BLUE,2)
		if not why: txt(">",x+w-33,y+52,30,EDGE,1)
	rule(top+488)
	var info="今天已取货 %d / 3 趟，每趟和 17 点后都换新路线。"%s.activities.count("delivery")
	if s.courier: info="有在途包裹，可以查看运单或退回剩余包裹。"
	elif pilot(): info+=" 当天不能换其他外快。"
	if run.scene_index() in [2,5]: info+=" 连送和专送已含补贴。"
	txt(info,x+4,top+525,22,BLUE,0,w-8)
	duo("close","离开站点","waybill" if s.courier else "sidejob","查看在途订单" if s.courier else "比较其他外快",top+566)

func waybill_panel():
	var before=panel=="route_info"
	var d=run.dispatch(selected_route) if before else s.courier
	if not d: return
	var near=not before and City.at_place(s,run.delivery_stop())
	var left=d.end-run.now_minute()
	var duration=d.duration if before else run.remaining_trip()
	var final=d.step==d.stops.size()-1
	dialog(d.title+"    /    "+("接单确认" if before else ("门口交接" if near else "在途运单")),"note",706,958)
	var x=dialog_x+31
	var w=dialog_w-62
	box(x,top,w,105,NAVY)
	txt("最晚签收   "+clock_at(d.end),x+25,top+32,27,GOLD)
	txt("现在 "+run.time_label()+"    剩 %d 分钟"%left,x+25,top+72,21,LIGHT)
	txt(("预计用时" if before else "剩余路程和签收")+"  %d 分钟"%duration,768,top+32,23,LIGHT,1,288)
	txt("预计会迟到" if left<duration else "余量 %d 分钟"%(left-duration),768,top+71,22,PEACH if left<duration+7 else CYAN,1)
	txt("合计 ¥ %d"%d.pay,x+w-25,top+31,28,GOLD,2)
	txt("取货  -%d 体力"%d.energy if before else "已收 ¥ %d"%d.paid,x+w-25,top+71,21,LIGHT,2)
	var offset=maxi(0,d.stops.size()-2)
	for i in range(offset,d.stops.size()):
		var stop=d.stops[i]
		var item=Courier.PARCELS[stop]
		var y=top+130+(i-offset)*91
		var active=d.step==i
		slab(x+2,y,w-4,79,Color("ffe1a0") if active else LIGHT,4)
		slab(x+18,y+12,58,55,GREEN if d.step>i else NAVY,5)
		txt("收" if d.step>i else "%02d"%(i+1),x+47,y+39,23,LIGHT,1)
		txt(City.STOPS[stop][0]+" 门口",x+96,y+39,24,INK)
		txt(item[0]+"   /   "+item[1],x+361,y+39,23,BLUE)
		txt(("已收 " if d.step>i else "")+"¥ %d"%d.fees[i],x+w-23,y+39,24,GREEN,2)
	if d.stops.size()==1:
		txt("直达收货点，无需进入建筑。",x+12,top+258,23,BLUE)
	rule(top+318)
	var add=Courier.add_on(s,d) if near else {}
	var help=Courier.PARCELS[d.stops.back()][2]
	var prompt="末站可%s，另用 %d 分钟、3 体力，得 %d 元。"%[help,Courier.EXTRA,d.tip]
	if add:
		prompt="对方想加送%s到%s，多跑 %d 分钟、%d 体力，送达另收 ¥ %d。"%[Courier.PARCELS[add.stop][0],City.STOPS[add.stop][0],add.time,Courier.DETOUR_ENERGY,add.fee]
	if not d.tip: prompt="旧单按原约定在末站结清，全程不额外耗时。"
	txt(prompt,x+6,top+358,23,INK,0,w-12)
	var note="每站签收后立即到账。退单心情 -2，超时 -5，已收款保留。"
	if before and pilot(): note=run.commit_warning() if run.commit_warning() else "今日只能接配送，最多三趟。退单心情 -2，超时 -5，已收款保留。"
	if near: note="签收要 %d 分钟，客人等到 %s。"%[d.sign,clock_at(d.end)]
	if add: note="截止时间不变，接下后预计还剩 %d 分钟余量。赶时间可以只送原单。"%(left-add.total) if left>=add.total else "绕路会耽误原单，建议正常签收。"
	txt(note,x+6,top+405,22,RED if (before and pilot() and run.commit_warning()) or (add and left<add.total) else BLUE,0,w-12)
	var y=top+478
	if before:
		var why=run.dispatch_block(d)
		duo("delivery","换一单","take_route",why if why else "取货出发  ·  4 分钟",y)
	elif add:
		var why=run.detour_block()
		button("return_order","退单",x,y,137,61,LIGHT)
		button("dropoff","只签收本站  +%d 元"%d.fees[0],x+151,y,330,61,GOLD)
		button("add_stop",why if why else "签收并接加单",x+495,y,w-495,61,SEAFOAM,"",why!="")
	elif near and final and d.tip:
		var why=run.handoff_block(true)
		button("return_order","退单",x,y,137,61,LIGHT)
		button("dropoff","正常签收  +%d 元"%d.fees[d.step],x+151,y,330,61,SEAFOAM)
		button("help_dropoff",why if why else "签收并帮忙  +%d 元"%(d.fees[d.step]+d.tip),x+495,y,w-495,61,GOLD,"",why!="")
	else:
		duo("return_order","申请退单","dropoff" if near else "guide_order","签收  +%d 元"%d.fees[d.step] if near else "导航至"+City.STOPS[run.delivery_stop()][0],y)

func delivery_done():
	var r=run.job_receipt
	dialog("签收回执    /    "+r.title,"coin",450,788,false)
	var item=Courier.PARCELS[r.stop]
	txt("%s已收到%s"%[item[1],item[0]],768,top+20,26,INK,1)
	txt("+ ¥ %d"%(r.fee+r.tip),768,top+90,44,GREEN,1)
	txt("本站 ¥ %d     小费 ¥ %d     已收合计 ¥ %d"%[r.fee,r.tip,r.paid],768,top+146,22,BLUE,1)
	if r.complete:
		txt("累计送完 %d 单    阿棠交情 %d / 3    当前现金 ¥ %s"%[s.delivery_count,s.contacts[0],money(s.money)],768,top+205,22,INK,1)
		if not run.street_offer(City.DELIVERY).why:
			duo("next","结束跑单","dispatch_map","回站再接一趟",top+255)
		else: primary("next","完成配送",top+255,"star")
	else:
		var target_name=City.STOPS[run.delivery_stop()][0]
		txt("下一站   "+target_name+"      剩 %d 分钟"%(s.courier.end-run.now_minute()),768,top+205,24,INK,1)
		duo("next","自己走过去","guide_order","导航至"+target_name,top+255)

# The stand, customers and price tags reuse the same pixel grid as the street.
func stall_scene(x:int,y:int,w:int,h:int,goods:int,people:int):
	box(x,y,w,h,NAVY)
	for i in 17:
		var dx=x+10+i*22
		var dy=y+40+(i*37)%50
		fill(dx,dy,22,y+h-dy-10,Color("41416a"))
		for j in 3:
			if (i+j)%3: fill(dx+6,dy+j*14+6,6,6,Color("7881a4"))
	fill(x+8,y+h-30,w-16,22,BLUE)
	for i in 2:
		var dx=x+22+i*207
		fill(dx,y+17,8,h-32,INK)
		fill(dx+2,y+26,4,h-46,EDGE)
	actor(Vector2(x+125,y+h-27),0,false,false,false,2.48,clock)
	for i in mini(3,people):
		actor(Vector2(x+276+i*45,y+h-18-i%2*10),1+(run.scene_index()+i)%3,false,true,false,2.0,clock+i)
	for i in 10:
		var dx=x+15+i*23
		var c=PAPER if i%2 else Color("fc6858")
		fill(dx,y+14,23,18,c)
		slab(dx,y+27,23,15,c,4)
		fill(dx,y+26,23,4,Color("22102233"))
	for i in 4:
		var dx=x+253+i*38
		var dy=y+15+[0,9,12,4][i]
		fill(dx,dy,5,10,INK)
		slab(dx-6,dy+9,17,22,Color("f36a47"),4)
		fill(dx-3,dy+12,10,13,GOLD)
		fill(dx,dy+14,5,8,LIGHT)
	slab(x+16,y+h-57,223,43,INK,3)
	fill(x+20,y+h-53,215,34,Color("c3603a"))
	fill(x+20,y+h-53,215,6,GOLD)
	txt("海 湾 烤 串",x+127,y+h-33,21,LIGHT,1)
	for i in mini(6,goods):
		var dx=x+36+i*33
		fill(dx,y+h-78,4,24,Color("f9d9a5"))
		for j in 2:
			slab(dx-6,y+h-66-j*11,17,10,PEACH if j else Color("f57539"),3)
			fill(dx-3,y+h-65-j*11,10,3,GOLD)
		var steam=int(fmod(clock*8+i*5,17))
		fill(dx+int(sin(clock+i)*3),y+h-85-steam,4,7,Color(1,1,1,(17-steam)*0.035))

func market_panel():
	dialog("海湾夜市   /   烤串摊    ·    "+run.time_label(),"coin",812,1096)
	var x=dialog_x+30
	var w=dialog_w-60
	var plan=run.market_plan(stock,price)
	var scene=run.scene_index()
	stall_scene(x,top,418,176,stock,2)
	box(x+432,top,w-432,176,NAVY)
	txt(run.city_name()+"   ·   "+Market.OUTLOOK[scene],x+456,top+30,24,GOLD,0,w-478)
	var start=maxi(Market.START,run.now_minute())
	for i in 3:
		var dx=x+456+i*190
		if i<Market.rounds(run.now_minute()):
			var f=Market.forecast(s,scene,start+i*60,price,0)
			txt(clock_at(start+i*60)+"   "+f.period,dx,top+71,21,LIGHT)
			var available=i<plan.rounds
			meter(dx,top+94,151,16,f.high,21,CYAN if available else PEACH)
			txt("%d~%d 人"%[f.low,f.high]+("" if available else " · 需补给"),dx,top+136,21,CYAN if available else PEACH,0,177)
		else: txt("已过时段",dx,top+101,21,PEACH)
	txt("进货    每份 ¥ 12",x+3,top+236,23)
	for i in Market.STOCK.size():
		var n=Market.STOCK[i]
		button("stock_"+str(n),"%d 份    ¥ %d"%[n,n*Market.COST],x+219+i*208,top+204,195,60,GOLD if stock==n else LIGHT)
	txt("首轮售价",x+3,top+316,23)
	for i in 3:
		var v=Market.prices(s)[i]
		button("price_"+str(v),["亲民","常规","高价"][i]+"   ¥ %d"%v,x+219+i*277,top+285,264,60,GOLD if price==v else LIGHT)
	box(x,top+369,w,137,NAVY)
	txt("现金 ¥ %s    进货 ¥ %d    卖出 %d 份回本"%[money(s.money),plan.cost,plan.even],x+26,top+402,23,LIGHT)
	var value="¥ %+d ~ %+d"%[plan.min_profit,plan.max_profit] if plan.min_profit!=plan.max_profit else "¥ %+d"%plan.min_profit
	var outlook="按当前状态守摊 %d 轮估算，每轮最多卖 12 份。收摊剩货作废。"%plan.rounds
	if not plan.rounds:
		outlook="已过最晚开摊时间，明晚再来吧。"
		if Market.rounds(run.now_minute()): outlook="体力低于 6，开摊前要先恢复体力。" if s.energy<6 else "到开摊时会空腹，建议先去附近的海湾超市补给。"
	txt("预计盈亏  "+value if plan.rounds else "暂不可开摊",x+w-25,top+402,25,PEACH if plan.min_profit<0 else CYAN,2,405)
	txt(outlook,x+26,top+443,22,LIGHT)
	txt("阿棠带客 +%d 人 / 轮    熟客 +%d 人 / 轮    每轮 1 小时，可改价、补货或提前收摊。"%[s.contacts[0],mini(2,int(s.sales/2.0))],x+26,top+479,21,CYAN,0,w-48)
	var early=run.now_minute()<Market.START
	var why=run.trading_block(stock)
	var text1="现在 %s    体力 %d    最晚 21:00 开摊，22:00 收市。"%[run.time_label(),s.energy]
	if early: text1="17:00 开市。可以先去别处逛逛，或在这里等开市。"
	var warn=run.commit_warning()
	if not plan.rounds: text1="17:00 开市，21:00 前可开摊。"
	elif plan.rounds<Market.rounds(run.now_minute()): text1="按当前体力和饱腹预计只能卖 %d 轮。开摊前可以先去补给。"%plan.rounds if pilot() else "体力只够守摊 %d 轮。"%plan.rounds
	elif pilot() and plan.rounds and run.hunger_at(start+plan.rounds*60)<10: text1="卖完预计饱腹低于 10，夜间会掉健康。可留一份烤串当晚饭。"
	txt(warn if warn else text1,x+4,top+557,23,RED if warn or "预计" in text1 or "只够" in text1 else BLUE,0,w-8)
	var wait_ok=early and why in ["17:00 开市","先用餐或吃背包里的食物"]
	var label="进货开摊   - ¥ %d"%plan.cost
	if why: label=why
	if wait_ok: label="等到开市   ·   不进货"
	button("close","离开夜市",x,top+607,306,65,LIGHT)
	if not plan.rounds and Market.rounds(run.now_minute()) and pilot() and (wait_ok or why=="体力不足" or why=="先用餐或吃背包里的食物"):
		var bag_meal=Retail.snack(run)>=0
		button("bag" if bag_meal else "market_food","先从背包补给" if bag_meal else "先去海湾超市补给",x+322,top+607,w-322,65,GOLD,"cup")
	else: button("ask_wait" if wait_ok else "open_stall",label,x+322,top+607,w-322,65,GOLD,"coin",why!="" and not wait_ok)

func wait_market_panel():
	dialog("等到 17:00 开市","moon",386,846,false)
	var minutes=Market.START-run.now_minute()
	txt("现在 "+run.time_label()+"    将过去 %d 小时 %d 分钟"%[int(minutes/60.0),minutes%60],768,top+25,28,INK,1)
	var hint="只推进时间，暂不扣进货款。"
	if pilot(): hint+="   饱腹 %d → %d"%[run.hunger(),run.hunger_at(Market.START)]
	txt(hint,768,top+82,24,BLUE,1)
	var warning="等待会占用工作时间，今天的交付还没完成。" if run.due() else "到点后仍能决定是否摆摊。"
	if pilot() and run.hunger_at(Market.START)==0: warning="等到开市会空腹，建议先去附近的海湾超市买饭。"
	elif pilot() and run.hunger_at(Market.START+180)<10: warning="卖满 3 轮会饿，记得留一份当晚饭。"
	txt(warning,768,top+139,22,RED if run.due() or "空腹" in warning else GREEN,1)
	duo("market","再考虑一下","wait_open","等到 17:00",top+190)

func sale_comment(r:Dictionary) -> String:
	var missed=r.customers-r.sold
	if not missed: return "来客都买到了"
	if r.sold==Market.CAPACITY[r.method]: return "出餐慢，流失 %d 人"%missed
	return "断货，少卖 %d 份"%missed

func stall_panel():
	var a=s.stall
	var i=a.history.size()
	var f=run.round_forecast(price,method)
	dialog("烤串摊    /    第 %d 轮，共 %d 轮     %s  ~  %s"%[i+1,a.limit,run.time_label(),arrival_text(60)],"coin",824,1116)
	var x=dialog_x+30
	var w=dialog_w-60
	var qty=a.stock+(Market.TOP_UP if restock else 0)
	stall_scene(x,top,418,173,qty,clampi(ceili(f.high/5.0),1,3))
	box(x+432,top,w-432,173,NAVY)
	txt(run.city_name()+"   ·   "+f.crowd+"   /   "+f.period,x+456,top+30,24,GOLD)
	txt("库存  %d 份      现金 ¥ %s      体力 %d"%[a.stock,money(s.money),s.energy],x+456,top+78,24,LIGHT,0,w-484)
	txt("已售 %d 份    营收 ¥ %d    累计盈亏 ¥ %+d"%[a.sold,a.revenue,a.revenue-a.cost],x+456,top+125,23,CYAN,0,w-484)
	if i:
		var r=a.history.back()
		txt("上轮   %d 人到摊   /   售出 %d 份   /   收入 ¥ %d    ·    "%[r.customers,r.sold,r.price*r.sold]+sale_comment(r),x+4,top+211,23,BLUE,0,w-8)
	else:
		txt("已付进货款 ¥ %d。天冷烤串不好留，收摊时剩货作废。"%a.cost,x+4,top+211,23,BLUE)
	txt("单价",x+4,top+279,23)
	for j in 3:
		var p=Market.prices(s)[j]
		button("price_"+str(p),"¥ %d"%p,x+83+j*174,top+249,160,56,GOLD if p==price else LIGHT)
	var refill=Market.TOP_UP*Market.LATE_COST
	var disabled=not i or s.money<refill
	var label="下轮可补货" if not i else ("已选补货 6 份   -¥ 84" if restock else "加急补货 6 份   ¥ 84")
	if i and disabled: label="现金不足 ¥ 84，无法补货"
	button("restock",label,x+619,top+249,w-619,56,SEAFOAM if restock else LIGHT,"case",disabled)
	for j in 3:
		var dx=x+j*357
		var y=top+328
		var stats=run.round_forecast(price,j)
		var on=hit("method_"+str(j),dx,y,342,101)
		box(dx,y,342,101,GOLD if j==method else (Color("ffe8b1") if on else LIGHT),j==method or on)
		txt(Market.METHODS[j]+"    体力 -%d"%stats.energy,dx+171,y+30,24,INK,1)
		txt("客流 %d~%d 人   上限 %d 份"%[stats.low,stats.high,stats.cap],dx+171,y+69,21,BLUE,1)
	var low=mini(qty,mini(f.low,f.cap))
	var high=mini(qty,mini(f.high,f.cap))
	var net=a.revenue-a.cost-(refill if restock else 0)
	box(x,top+450,w,97,NAVY)
	txt("本轮可卖 %d~%d 份    可用库存 %d 份"%[low,high,qty],x+20,top+480,23,LIGHT)
	txt("预计累计盈亏  ¥ %+d ~ %+d"%[net+price*low,net+price*high],x+w-22,top+480,24,CYAN,2)
	var hint="本轮结束后可重新定价，临时补货贵 2 元。"
	if i+1==a.limit: hint="这是最后一轮，结束后自动收摊。"
	if qty<f.low and qty<f.cap: hint="库存可能不够，补货前记得核算成本。"
	if f.low>f.cap and qty>f.cap: hint="客流超过出餐能力，可考虑快手出餐或适当提价。"
	txt(hint,x+20,top+519,21,GOLD)
	var why=run.sale_block(price,method,restock)
	txt("按 Esc 可退货。" if not i else "按 Esc 可提前收摊，已赚的钱会保留。",x+4,top+585,21,BLUE)
	if run.can_eat_skewer(): button("eat_skewer","吃 1 份   饱腹 +%d"%mini(18,100-run.hunger()),x+509,top+560,304,47,SEAFOAM,"cup")
	if pilot(): txt("饱腹  %d → %d"%[run.hunger(),run.hunger_at(run.now_minute()+60)],x+w-4,top+585,22,BLUE,2)
	button("wrap_up","提前收摊" if i else "退货离开",x,top+619,307,65,LIGHT)
	button("sell_hour",why if why else "营业 1 小时    ·    "+Market.METHODS[method]+"   ¥ %d / 份"%price,x+324,top+619,w-324,65,GOLD,"coin",why!="")

func wrap_up_panel():
	var a=s.stall
	var sold_any=not a.history.is_empty()
	dialog("提前收摊" if sold_any else "退回原箱","case",354,771,false)
	txt("现在收摊   ·   本晚盈亏 ¥ %+d"%(a.revenue-a.cost) if sold_any else "整箱退货   ·   返还 ¥ %d"%a.cost,768,top+28,28,GREEN if not sold_any or a.revenue>=a.cost else RED,1)
	txt("剩余 %d 份作废，今晚不能再开摊。"%a.stock if sold_any else "还未开卖，不占用今天的机会。",768,top+96,23,BLUE,1)
	duo("back_stall","继续经营","finish_stall","确认收摊" if sold_any else "确认退货",top+159)

func market_done():
	var a=run.job_receipt
	var profit=a.revenue-a.cost
	dialog("收摊账本   /   "+run.city_name()+"    ·    "+run.time_label(),"note",688,953,false)
	var x=dialog_x+30
	var w=dialog_w-60
	box(x,top,w,118,NAVY)
	txt("营收 ¥ %d    进货 ¥ %d    剩货 %d 份"%[a.revenue,a.cost,a.stock]+("   自用 1 份" if a.meal_after>=0 else ""),x+23,top+36,23,LIGHT,0,567)
	txt("累计卖出 %d 份     心情 %+d     手头现金 ¥ %s"%[a.sold,a.mood,money(s.money)],x+23,top+79,22,CYAN)
	txt("盈亏  ¥ %+d"%profit,x+w-22,top+59,31,GOLD if profit>=0 else PEACH,2)
	for i in a.history.size():
		var r=a.history[i]
		var y=top+140+i*78
		slab(x,y,w,65,LIGHT,4)
		txt(clock_at(a.start+i*60)+"    "+Market.METHODS[r.method],x+16,y+32,23,INK)
		txt("%d 份 × ¥ %d"%[r.sold,r.price]+("    补 6 份" if r.extra else ""),x+258,y+32,22,BLUE)
		txt(sale_comment(r),x+w-18,y+32,22,GREEN if r.customers==r.sold else RED,2)
	rule(top+385)
	var missed=0
	for r in a.history: missed+=r.customers-r.sold
	var tip="没有剩货，来客也都买到了。下次试试提高一点售价。"
	if a.stock: tip="剩货已计入进货成本。下次可以少进一档，卖得好再补货。"
	elif missed: tip="共有 %d 位客人没买到，可以提价或在客流高峰加快出餐。"%missed
	txt(tip,768,top+427,22,BLUE,1,w-8)
	primary("next","收摊后有人找你" if s.pending>=0 else "收好钱箱",top+483,"coin")

func sidejob_panel():
	dialog("兼职大厅    /    "+run.city_name()+"   ·   "+run.time_label(),"coin",814,1002)
	var x=dialog_x+29
	var w=dialog_w-58
	var warning=run.commit_warning()
	var info="外快每天选一类。配送至多三趟，退单也算次数。" if pilot() else "店内兼职和远程单选一份。配送最多三趟，夜市和咨询各一次。"
	if pilot() and run.gig_used(): info="已用过今天的外快机会，明天再来。"
	if "delivery" in s.activities: info="今天已取货 %d / 3 趟。还想跑单可以回站查看。"%s.activities.count("delivery")
	if s.activities.count("delivery")>=3: info="今天三趟已跑完，明天可再去跑单站取货。"
	if s.courier: info="还有在途包裹，先查看运单。"
	box(x,top,w,83,NAVY)
	txt(info,x+22,top+25,22,LIGHT)
	txt(warning if warning else "现金 ¥ %s     体力 %d      现在离收工还有 %d 分钟"%[money(s.money),s.energy,1440-run.now_minute()],x+22,top+57,21,PEACH if warning else CYAN,0,w-42)
	for i in 3:
		var stop=[City.DELIVERY,City.MARKET,City.CAFE][i]
		var f=run.street_offer(stop)
		var action_id=["dispatch_map","harbor","cafe_route"][i]
		var label=["跑单站    /    滨海公园","烤串摊    /    海湾夜市","咖啡馆顶班    /    梧桐里"][i]
		var status=f.why if f.why else f.info
		var color=[SEAFOAM,Color("ffe0a4"),LIGHT][i]
		if f.why: color=Color("e7dbc6")
		if s.courier and i==0:
			status="在途   /   "+City.STOPS[run.delivery_stop()][0]+"   ·   查看路线和签收方式"
			action_id="waybill"
			color=SEAFOAM
		else: label+="    ·    路上 %d 分钟"%f.trip
		row(action_id,label,status,top+96+90*i,["bolt","coin","cup"][i],color)
	action_row("freelance",top+366,"case")
	var a=run.activity("consult")
	var why=run.unavailable(a)
	row("act_consult",a.name,why if why else "4 小时   现金 +%d   体力 -37   口碑 +3"%a.cash,top+456,"chart",LIGHT,why!="")
	for j in 2:
		var place=City.DINER if not j else City.BAR
		var label=City.STOPS[place][0]
		var trip=City.quote(s,place).walk
		var duration=90 if not j else 120
		var unavailable=""
		if s.side or s.courier or (pilot() and run.gig_used()): unavailable="已接外快"
		elif run.now_minute()+trip+duration>(1320 if not j else 1440): unavailable="来不及开工"
		var pay="¥15~35" if not j else "¥20~50"
		var detail=unavailable if unavailable else "%d 分  "%duration+pay
		button("food_job" if not j else "bar_job",label+"  ·  "+detail,x+480*j,top+550,464,58,PAPER,"cup",not unavailable.is_empty())
	if s.contract and s.contract.due<=s.day:
		button("act_finish","到期委托    /    "+s.contract.title,x,top+620,w,61,GOLD,"flag")
	else: duo("today","查看今日邀约","bank","查账与周转",top+620)
