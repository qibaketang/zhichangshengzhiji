extends "res://scripts/world.gd"

const StoreArt=preload("res://scripts/store_art.gd")
var artwork=StoreArt.new()
var shelf=0
var stock_page=0
var discard_id=-1
var receipt_items={}
var register_total=0
var shopping_flash=""
var flash_until=0.0

func clerk_index() -> int: return s.retail.shop-City.STORE
func clerk_name() -> String: return Retail.CLERKS[clerk_index()]
func shop_name() -> String: return City.STOPS[s.retail.shop][0]

func store_label(place:int,x:float,y:float,w:int,h:int,label_y:float):
	var active=false
	if not panel:
		active=hit("go"+str(place),x-w*.5,y,w,h)
		active=active or (auto_walk and dest==place) or (not auto_walk and nearby()==place and place!=Room.EXIT)
	var color=GOLD if active else LIGHT
	if place!=Room.EXIT:
		var label=Room.LABELS[place]
		var width=label.length()*23+37
		slab(x-width/2,label_y-17,width,34,INK if active else Color(artwork.dark),4)
		txt(label,x,label_y-1,23,color,1)
		if active:
			icon("arrow",x,label_y-29+2*sin(clock*5),1.5)
		if Retail.special(s) in Retail.goods(s,place):
			slab(x+width/2+6,label_y-15,56,30,RED,3)
			txt("特价",x+width/2+34,label_y,19,LIGHT,1)

func draw_shop():
	var id=s.retail.shop
	artwork.prepare(id)
	draw_texture_rect(artwork.backdrop,Rect2(0,0,1536,864),false)
	var back=Room.rear(s)
	var w=1536.0/back.size()
	for j in back.size(): store_label(back[j],(j+.5)*w,139,w-12,200,160)
	# Condensation sparkles on the refrigeration case, steam from the hot trays.
	for j in 3:
		var x=w+(j+.47)*w/3
		var y=211+((j+1)*29)%74
		var star=roundi(maxf(0,sin(clock*2.1+2*j))*7)
		fill(x-star,y,star*2,2,LIGHT)
		fill(x,y-star,2,star*2,LIGHT)
		for k in 5:
			var t=fmod(clock*.65+j*.39+k*.045,1.0)
			fill(w*(2.21+j*.28)+sin(t*10)*4,252-t*52,6,5,Color(1,1,.85,.5*(1-t)))
	var person=s.pos.round()
	if person.y<455: shop_hero()
	var clerk_x=1242+round(4*sin(clock*1.4))
	var clerk_y=494+round(2*sin(clock*3))
	actor(Vector2(clerk_x,clerk_y),[3,2,1][clerk_index()],false,false,false,3.6,clock)
	slab(clerk_x-19,clerk_y-51,38,24,Color(artwork.main),3)
	fill(clerk_x-21,clerk_y-55,6,17,Color(artwork.dark))
	fill(clerk_x+15,clerk_y-55,6,17,Color(artwork.dark))
	fill(clerk_x+4,clerk_y-48,12,6,LIGHT)
	for j in 3:
		var x=Room.BLOCKS[j].get_center().x
		draw_texture_rect(artwork.racks[j],Rect2(x-192,432,384,156),false)
		if j==2:
			store_label(Room.TILL,x,377,385,208,552)
		else: store_label(Room.FRONT[j],x,425,384,163,447)
	if person.y>=455: shop_hero()
	if panel!="": return
	if not auto_walk and person.y>580 and absf(person.x-1262)>120:
		var offer=Retail.special(s)
		var hint="今日特价   "+Retail.ITEMS[offer][0]+"  ¥ %d"%Retail.price(s,offer)
		if s.retail.basket: hint="选好了吗？来这边结账吧"
		elif s.money<8 and "food3" not in s.activities and Retail.snack(run)<0: hint="今天还有免费的爱心餐"
		slab(1091,307,359,43,INK,6)
		slab(1094,310,353,37,LIGHT,4)
		txt(hint,1271,328,21,INK,1,328)
		fill(1238,348,10,6,INK)
		fill(1241,353,4,4,INK)
		hit("go6",1091,307,359,48)
	if auto_walk and dest<0 and shop_path:
		draw_arc(shop_path.back(),11,0,TAU,10,LIGHT,3)
	hit("go7",598,685,340,76)
	var prompt="点击货架选购    ·    取货后到收银台结账"
	if auto_walk and dest>=0: prompt="前往  "+Room.LABELS[dest]
	elif nearby()>=0 and nearby()!=Room.EXIT: prompt="E   "+Room.LABELS[nearby()]+"     ·     WASD 走动"
	elif s.retail.basket: prompt="已选 %d 件    ·    点击收银台找%s结账"%[Retail.count(s.retail.basket),clerk_name()]
	elif s.money<8 and "food3" not in s.activities and Retail.snack(run)<0: prompt="现金不足 8 元，可找收银员领取爱心餐"
	button("basket","购物篮  %d    ¥ %d"%[Retail.count(s.retail.basket),Retail.total(s)],23,783,315,61,GOLD if s.retail.basket else PAPER,"case")
	slab(356,788,599,51,NAVY)
	txt(prompt,655,813,22,LIGHT,1,565)
	button("bag","背包  %d"%Retail.count(s.retail.bag),974,783,230,61,PAPER,"note")
	button("go7","离店   Esc",1222,783,289,61,PAPER,"pin")

func shop_hero():
	slab(s.pos.x-37,s.pos.y-6,74,13,INK,5)
	slab(s.pos.x-34,s.pos.y-4,68,9,GOLD,4)
	actor(s.pos,0,walking,facing_left,facing_up,3.65,walk_clock if walking else clock)
	if s.retail.basket:
		var left=s.pos.x+(-52 if facing_left else 22)
		var y=s.pos.y-44
		slab(left+6,y-8,18,15,INK,2)
		fill(left+9,y-5,12,8,GOLD)
		slab(left,y,32,22,INK,3)
		fill(left+3,y+3,26,16,Color(artwork.main))
		for n in 4: fill(left+5+n*6,y+6,3,10,LIGHT)

func shop_hud():
	box(22,15,392,64,NAVY)
	icon("cup" if s.retail.shop!=City.SUPERMARKET else "case",57,47,2)
	txt(shop_name(),79,46,25,LIGHT)
	txt(run.time_label(),312,46,24,GOLD,2)
	if not panel: button("shop_speed","暂停" if not s.speed else str(s.speed)+"×",331,24,71,44,PAPER)
	box(436,15,637,64)
	var vals=[run.hunger(),s.energy,s.mood,s.pilot.health]
	for j in 4:
		var x=458+j*153
		txt(["饱腹","体力","心情","健康"][j],x,46,21,BLUE)
		txt(vals[j],x+104,46,23,RED if vals[j]<[20,30,35,45][j] else INK,2)
		if j<3: fill(x+125,31,2,31,Color("daaf86"))
	box(1094,15,335,64)
	icon("coin",1128,46,2)
	txt("现金",1155,46,22)
	txt("¥ "+money(s.money),1400,46,27,GREEN,2,178)
	if panel=="": button("settings","设置",1441,15,75,64)

func product_icon(id:int,x:float,y:float,zoom:int=3):
	var size=24*zoom
	draw_texture_rect(artwork.pack(id),Rect2(x-size/2,y-size/2,size,size),false)

func effect_line(id:int) -> String:
	var a=Retail.ITEMS[id]
	var parts=[]
	for j in 4:
		if a[2+j]: parts.append(["饱腹","体力","心情","健康"][j]+" +"+str(a[2+j]))
	return "    ".join(parts)+"    ·    %d 分钟"%a[6]

func shelf_panel():
	dialog(shop_name()+"     /     "+Room.LABELS[shelf],"cup",764,1050)
	var x=dialog_x+31
	var lines=Retail.goods(s,shelf)
	var basket=s.retail.basket
	var cost=Retail.total(s)
	var n=Retail.count(basket)
	txt("现金 ¥ %s"%money(s.money),x,top+11,24)
	var msg="点击商品放入购物篮"
	if s.retail.shop==City.SUPERMARKET: msg="超市价已优惠    ·    点击商品取货"
	if flash_until>clock: msg=shopping_flash
	txt(msg,x+980,top+11,22,GREEN,2)
	var gap=96 if lines.size()==5 else 118
	for i in lines.size():
		var id=lines[i]
		var a=Retail.ITEMS[id]
		var y=top+46+i*gap
		var num=basket.get(id,0)
		var price=Retail.price(s,id)
		var deal=Retail.special(s)==id
		var height=gap-10
		var hover=hit("pick_"+str(id),x,y,816,height)
		var bg=Color("ffe3a0") if hover else (Color("e0f5df") if num else LIGHT)
		box(x,y,816,height,bg,hover)
		var cy=y+height/2
		product_icon(id,x+52,cy)
		txt(a[0],x+105,cy-17,25)
		txt(effect_line(id),x+105,cy+17,20,BLUE,0,679)
		if deal:
			slab(x+295,cy-33,102,30,RED,4)
			txt("今日特价",x+346,cy-18,19,LIGHT,1)
		if price<a[1]:
			txt("¥ %d"%a[1],x+633,cy-18,20,MUTE,2)
			fill(x+579,cy-18,58,2,MUTE)
		txt("¥ %d"%price,x+786,cy-18,28,RED if deal else GREEN,2)
		button("less_"+str(id),"−",x+828,cy-27,54,54,PAPER,"",not num)
		txt(num,x+907,cy,24,INK,1)
		button("pick_"+str(id),"+",x+932,cy-27,54,54,GOLD,"",n>=Retail.CAPACITY)
	rule(top+532)
	txt("篮中  %d / %d     合计 ¥ %d"%[n,Retail.CAPACITY,cost],x,top+581,25,RED if cost>s.money else INK)
	button("close","继续逛",x+459,top+553,198,60)
	button("to_till","去收银台",x+672,top+553,314,60,GOLD,"coin")

func clerk_portrait(x:int,y:int):
	box(x,y,96,95,Color("8cd6d5"))
	draw_texture_rect_region(px.person([3,2,1][clerk_index()],false,0,fmod(clock,4.0)>3.76),Rect2(x+9,y+9,78,78),Rect2(0,0,26,26))

func basket_panel():
	var till=panel=="till"
	var b=s.retail.basket
	var cost=Retail.total(s)
	if not b:
		dialog(shop_name()+"    /    "+("收银台" if till else "购物篮"),"coin",476,826)
		var left=dialog_x+32
		clerk_portrait(left,top)
		txt("店员  "+clerk_name(),left+122,top+20,25,GREEN)
		var greeting="先去货架挑几件喜欢的商品吧。"
		if till and not run.meal_reason(3): greeting="还有一份热饭，坐下吃完再出发吧。"
		txt(greeting,left+122,top+63,23)
		var reason=run.meal_reason(3)
		if till:
			row("eat_3","街坊爱心餐    ·    免费    25 分钟",reason if reason else "饱腹 +52    体力 +5    每天限领一次",top+127,"heart",GOLD,reason!="")
		else:
			txt("选购不会扣款，结账后的商品可以带走。",768,top+169,23,BLUE,1)
		primary("close","继续逛",top+256)
		return
	var trim=(5-mini(b.size(),5))*72
	dialog(shop_name()+"    /    "+("收银台  ·  "+clerk_name() if till else "购物篮"),"coin",744-trim,934)
	var x=dialog_x+33
	var n=Retail.count(b)
	var left=s.money-cost
	txt("现金 ¥ %s    ·    付款后 ¥ %s"%[money(s.money),money(left)],x,top+10,23,RED if left<0 else INK)
	txt("背包空位 %d    /    待装入 %d 件"%[Retail.CAPACITY-Retail.count(s.retail.bag),n],x+867,top+10,22,BLUE,2)
	var save=0
	for id in b: save+=(Retail.ITEMS[id][1]-Retail.price(s,id))*b[id]
	var list=visible_lines(b)
	for j in list.size():
		var id=list[j]
		var y=top+47+j*72
		var price=Retail.price(s,id)
		slab(x,y,867,66,LIGHT,3)
		product_icon(id,x+40,y+32,2)
		txt(Retail.ITEMS[id][0],x+90,y+32,23)
		txt("¥ %d   ×   %d"%[price,b[id]],x+388,y+32,22,BLUE)
		txt("¥ %d"%(price*b[id]),x+681,y+32,24,INK,2)
		button("less_"+str(id),"放回 1 件",x+708,y+8,148,49)
	var foot=top-trim
	page_buttons(b,foot+408)
	rule(foot+467)
	var reason=Retail.checkout_reason(s) if till else ""
	var remaining=run.schedule()[0].left-cost
	var budget="付完今晚账单后预计还剩 ¥ "+money(remaining) if remaining>=0 else "购买后，今晚预计还差 ¥ "+money(-remaining)
	if remaining!=left: txt(budget,768,foot+432,21,RED if remaining<0 else BLUE,1,500)
	elif b.size()<=5: txt("结账后可从背包取用，按 I 打开。",768,foot+432,21,BLUE,1,500)
	txt("合计 ¥ %d"%cost,x,foot+506,28,INK)
	var summary="共省 ¥ %d"%save if save else "共 %d 件"%n
	txt(reason if reason else summary,x+864,foot+506,22,RED if reason else GREEN,2)
	button("close","继续逛",x,foot+548,224,58)
	button("bag","查看背包",x+238,foot+548,224,58)
	button("store_pay" if till else "to_till","确认付款  ¥ %d"%cost if till else "去收银台",x+476,foot+548,391,58,GOLD,"coin",reason!="")

func visible_lines(lines:Dictionary) -> Array:
	stock_page=clampi(stock_page,0,maxi(0,(lines.size()-1)/5))
	return lines.keys().slice(stock_page*5,stock_page*5+5)

func page_buttons(lines:Dictionary,y:int):
	if lines.size()<=5: return
	button("stock_prev","上一页",dialog_x+32,y,147,46,PAPER,"",stock_page==0)
	txt("%d / %d"%[stock_page+1,ceili(lines.size()/5.0)],768,y+22,22,BLUE,1)
	button("stock_next","下一页",dialog_x+dialog_w-180,y,147,46,PAPER,"",(stock_page+1)*5>=lines.size())

func item_forecast(id:int) -> String:
	var item=Retail.ITEMS[id]
	var values=[mini(100,run.hunger_at(run.now_minute()+item[6])+item[2]),mini(100,s.energy+item[3]),mini(100,s.mood+item[4]),mini(100,s.pilot.health+item[5])]
	var now=[run.hunger(),s.energy,s.mood,s.pilot.health]
	var changes=[]
	for j in 4:
		if values[j]!=now[j]: changes.append(["饱腹","体力","心情","健康"][j]+" → "+str(values[j]))
	return "%d 分钟    "%item[6]+"    ".join(changes)

func discard_panel():
	dialog("整理背包","case",330,744)
	product_icon(discard_id,dialog_x+78,top+35,3)
	txt("丢弃 1 件「"+Retail.ITEMS[discard_id][0]+"」？",dialog_x+145,top+16,26)
	txt("丢弃后无法找回，不会返还现金。",dialog_x+145,top+60,22,RED)
	duo("discard_one","丢弃 1 件","keep_item","保留商品",top+126)

func items_panel():
	var b=s.retail.bag
	var trim=(5-mini(b.size(),5))*88 if b else 80
	dialog("随身背包    /    食品与日用品    %d / %d"%[Retail.count(b),Retail.CAPACITY],"case",758-trim,1020)
	var x=dialog_x+32
	txt("饱腹 %d      体力 %d      心情 %d      健康 %d"%[run.hunger(),s.energy,s.mood,s.pilot.health],x,top+9,23)
	txt(run.time_label(),x+951,top+9,24,BLUE,2)
	if not b:
		for j in 3: product_icon([2,5,16][j],620+j*148,top+203,4)
		txt("还没装东西",768,top+299,29,INK,1)
		txt("在店内收银台结账后，商品会放进背包。",768,top+359,23,BLUE,1)
	var list=visible_lines(b)
	for j in list.size():
		var id=list[j]
		var y=top+42+j*88
		var a=Retail.ITEMS[id]
		var why=Retail.use_reason(run,id)
		box(x,y,955,79,LIGHT)
		product_icon(id,x+48,y+38,3)
		txt(a[0]+"   × %d"%b[id],x+100,y+24,24)
		txt(why if why else item_forecast(id),x+100,y+54,20,RED if why else BLUE,0,566)
		button("consume_"+str(id),"使用" if id in Retail.SHELVES[4] else ("饮用" if id in Retail.SHELVES[1] else "食用"),x+688,y+13,143,52,GOLD,"",why!="")
		button("discard_"+str(id),"丢弃",x+843,y+13,98,52,PAPER)
	var foot=top-trim
	page_buttons(b,foot+487)
	rule(foot+548)
	if s.zone=="store": primary("close","返回店内",foot+565)
	else: duo("bag","家具与通勤","close","收起背包",foot+565)

func paid_panel():
	dialog(shop_name()+"    /    购物小票","note",482,814)
	var x=dialog_x+34
	clerk_portrait(x,top)
	txt(clerk_name()+"    ·    已经装好啦，欢迎下次光临！",x+123,top+30,24,GREEN)
	txt("实付 ¥ %d    ·    剩余现金 ¥ %s"%[register_total,money(s.money)],x+123,top+70,24)
	var i=0
	for id in receipt_items:
		product_icon(id,768+(i-(receipt_items.size()-1)*.5)*minf(90,686.0/receipt_items.size()),top+162,2 if receipt_items.size()>8 else 3)
		i+=1
	txt("%d 件商品已放入背包"%Retail.count(receipt_items),768,top+221,22,BLUE,1)
	button("close","继续逛",x,top+267,207,60)
	button("go7","离店",x+222,top+267,206,60)
	button("bag","打开背包",x+443,top+267,302,60,GOLD,"case")

func leave_panel():
	dialog("离开"+shop_name(),"case",335,783)
	txt("购物篮里还有 %d 件未付款商品。"%Retail.count(s.retail.basket),768,top+17,25,INK,1)
	txt("离店会把这些商品放回货架，已付款的商品保留。",768,top+70,22,BLUE,1)
	duo("put_back","放回商品并离店","to_till","去收银台",top+131)
