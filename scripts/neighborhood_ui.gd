extends "res://scripts/fishing_ui.gd"

const People=preload("res://scripts/data/neighbors.gd")
const Venue=preload("res://scripts/data/venue.gd")
const Table=Venue.Table
const SCENES=[
	preload("res://assets/neighborhood/garden.png"),preload("res://assets/neighborhood/club.png"),
	preload("res://assets/neighborhood/bar.png"),preload("res://assets/neighborhood/diner.png"),
	preload("res://assets/neighborhood/ticket.png")]
const FACES=[
	preload("res://assets/neighborhood/zhou.png"),preload("res://assets/neighborhood/qiao.png"),
	preload("res://assets/neighborhood/yan.png"),preload("res://assets/neighborhood/luo.png"),
	preload("res://assets/neighborhood/song.png"),
	preload("res://assets/neighborhood/lin.png"),preload("res://assets/neighborhood/man.png")]
const NIGHT=Color("171d3adc")
const VENUE_PANELS=["venue","friend","reply_npc","gift","chat","play_room","leave_game","invite","waiting"]
var host=0
var venue_line=""
var chat_line=""
var chat_change=""
var social_before=[0,0,0]
var chosen_game=""
var contact=0
var reflections=[]
var thought_index=0
var thought_back=""
var thought_scene=""
var house_origin=""
var buying=false
var speech_time=0.0
var gift_page=0
var brush=false
var next_scrape=0.0
var next_clack=0.0
var stone_reply=0.0


func draw_activity(): pass

func neighborhood_draw() -> bool:
	if panel=="sleep" and run.camping():
		venue_background(0)
		panels()
		return true
	if panel in ["neighbors","memory_page"]:
		draw_directory()
		return true
	if panel in VENUE_PANELS:
		venue_background()
		if panel in ["play_room","leave_game"]:
			draw_activity()
			if panel=="leave_game":
				dialog("提前离开？","flag",363,798,false)
				var work=s.venue_game.key in ["cook","mix"]
				txt("按已完成的份数结工资，工时与外快名额照常扣除。" if work else "离开后本局结束，已经花掉的时间和费用不退。",768,top+48,24,INK,1,718)
				duo("stay_game","继续","abandon_game","提前结算" if work else "离开",top+133)
		else:
			venue_top()
			draw_conversation()
		return true
	if panel=="thought":
		if s.day==1 and thought_back in ["agenda","welcome"]: draw_texture_rect(LODGING,Rect2(0,0,1536,864),false)
		elif thought_scene=="home_done": draw_texture_rect(BACKGROUNDS.home,Rect2(0,0,1536,864),false)
		elif thought_scene=="park_done": venue_background(0)
		else: scenery()
		fill(0,0,1536,864,Color("1116344d"))
		var message=reflections[thought_index]
		draw_speech(5+s.gender,s.player+"  ·  心声",message,"第 %d 天  /  %s"%[s.day,run.time_label()])
		button("skip_inner","跳过  Esc",1324,34,170,51)
		button("thought_next","继续   Enter" if thought_index<reflections.size()-1 else "我知道了   Enter",1143,742,290,59,GOLD)
		hit("thought_next",80,556,1360,169)
		return true
	if panel in ["housing","sign_house"]:
		draw_texture_rect(BACKGROUNDS.home if run.under_contract() else LODGING,Rect2(0,0,1536,864),false)
		draw_housing()
		return true
	return false

func venue_background(place:int=-1):
	if place<0: place=host
	draw_texture_rect(SCENES[place],Rect2(0,0,1536,864),false)
	if place==0:
		if s.hour>=18:
			fill(0,0,1536,864,Color("28205599") if s.hour>=20 else Color("86345847"))
			for j in 16:
				var xx=posmod(j*157,1480)+25+sin(clock+j)*22
				fill(xx,436+sin(j*13+clock)*88,5,5,Color(1,.95,.54,.55+.35*sin(clock*2+j)))
		if run.scene_index()==2: rain_layer(0)
		else:
			for j in 17:
				var t=fmod(clock*.12+j*.137,1.0)
				fill(fmod(60+j*317+t*314,1536),t*791,7,4,Color("ffbfd8"))
	if place==2:
		for j in 23:
			var x=865+j*26
			var y=149+fmod(clock*380+j*357,311)
			draw_line(Vector2(x,y),Vector2(x-3,y+19),Color("bce8ff55"),2)
	if place==3 and s.hour>18: fill(0,0,1536,864,Color("65344832"))
	if place==4:
		for j in 9: icon("star",1280+sin(j*19)*115,173+cos(j*7)*80,1.25+sin(clock*3+j)*.48)

func venue_top():
	box(36,31,418,64,NAVY,true)
	icon(City.STOPS[host+City.GARDEN][1],79,63,2.5)
	txt(City.STOPS[host+City.GARDEN][0],116,62,27,LIGHT)
	txt(run.time_label(),429,62,25,GOLD,2)
	box(832,31,472,64,NAVY)
	txt("体力 %d    心情 %d"%[s.energy,s.mood]+("    饱腹 %d"%run.hunger() if pilot() else ""),855,62,21,CYAN,0,289)
	txt("¥ "+money(s.money),1281,62,24,GOLD,2,122)
	box(1320,31,176,64,NAVY)
	txt("全天开放" if not host else "%02d~%02d 点"%People.HOURS[host],1408,62,22,GOLD,1)

func draw_speech(face:int,speaker:String,line:String,detail:String):
	var tex=FACES[face]
	var h=596
	var w=roundi(h*tex.get_width()/float(tex.get_height()))
	var x=clampi(roundi(343.0-w/2.0),4,165)
	var y=102+roundi(13*(1.0-minf(speech_time*6,1)))
	draw_texture_rect(tex,Rect2(x+7,y+4,w,h),false,Color("160e2c66"))
	draw_texture_rect(tex,Rect2(x,y,w,h),false)
	box(58,593,1420,238,Color("1e2645fc"),true,8)
	fill(79,609,5,205,Color(People.COLORS[face]) if face<5 else GOLD)
	box(96,552,339,67,GOLD)
	txt(speaker,264,586,29,INK,1,313)
	txt(detail,1436,625,21,CYAN,2,800)
	var shown=line.left(int(speech_time*55.0)+1)
	paragraph(shown,115,671,1296,28,LIGHT)

func speak_host(line:String):
	draw_speech(host,People.NAMES[host],line,People.ROLES[host]+"   /   交情 %d / 10"%s.friends[host])

func draw_conversation():
	if panel=="gift":
		speak_host("你有东西想送我？")
		box(648,130,815,412,NAVY,true)
		txt("从背包挑一件" if pilot() else "柜台小礼物 · 现场购买",683,170,27,GOLD)
		var gifts=People.gifts(s,host)
		if gifts.is_empty(): txt("背包是空的。可以先去便利店或超市。",1050,307,26,LIGHT,1)
		for i in mini(6,gifts.size()-gift_page*6):
			var k=gifts[i+gift_page*6]
			var item=Retail.ITEMS[k]
			var x=680+i%2*377
			var y=213+floori(i/2.0)*80
			var tag=" ×%d"%s.retail.bag[k] if pilot() else " ¥%d"%item[1]
			button("gift_"+str(k),item[0]+tag,x,y,360,64,Color("ffe5af") if k in People.LIKES[host] else LIGHT,"",not pilot() and s.money<item[1])
		if gifts.size()>6: button("gift_page","下一页" if not gift_page else "上一页",683,463,211,55)
		txt("金色是偏爱的礼物   ·   5 分钟",1416,490,21,CYAN,2)
		button("to_host","返回",1180,750,243,54)
		return
	if panel=="friend":
		speak_host(People.BIO[host])
		var likes=People.LIKES[host]
		box(728,259,710,242,NAVY,true)
		txt("街坊手记    /    "+People.NAMES[host],764,299,28,GOLD)
		txt("喜欢   "+Retail.ITEMS[likes[0]][0]+"、"+Retail.ITEMS[likes[1]][0],764,357,25,LIGHT)
		txt(People.FAVORS[host] if s.chapters[host]==3 else People.topic(s,host),764,416,22,CYAN)
		meter(763,450,633,22,s.friends[host],10,Color(People.COLORS[host]))
		button("to_host","返回",1180,750,243,54)
		return
	if panel=="reply_npc":
		speak_host(chat_line)
		txt(chat_change,116,776,22,GOLD,0,972)
		button("to_host","继续   Enter",1136,750,290,54,GOLD)
		return
	if panel=="chat":
		var a=People.STORIES[host]
		speak_host(a[0])
		button("choose_0",a[1],115,748,491,57,GOLD)
		button("choose_1",a[2],628,748,491,57,PAPER)
		button("to_host","待会儿再说",1140,748,281,57)
		return
	if panel=="waiting":
		draw_speech(5+s.gender,s.player+"  ·  心声",wait_message(),"等候时无法安排别的事情")
		button("to_host","再想想",780,748,306,57)
		button("wait_venue","等到开门",1103,748,322,57,GOLD)
		return
	if panel=="invite":
		var a=Venue.RULES[chosen_game]
		speak_host(instruction(chosen_game))
		var label="耗时 %d 分  ·  花费 ¥ %d   ·   体力 -%d"%[a[2],Venue.price(s,chosen_game),a[4]]
		txt(label,113,774,22,CYAN)
		button("to_host","再想想",800,747,257,59)
		var why=Venue.block(run,chosen_game)
		button("venue_begin",why if why else "开始"+a[1],1074,747,354,59,GOLD,"",not why.is_empty())
		return
	if not People.open(s,host):
		draw_speech(5+s.gender,s.player+"  ·  心声",venue_line,"还没营业" if s.hour<People.HOURS[host][0] else "已经打烊")
		if s.hour<People.HOURS[host][0]: button("ask_open","等到开门",819,751,282,56,GOLD)
		button("venue_exit","改天再来",1120,751,291,56)
		return
	speak_host(venue_line)
	var choices=Venue.ACTIONS[host]
	var start=530-choices.size()*85
	for i in choices.size():
		var k=choices[i]
		var y=start+i*85
		var camp=k=="camp"
		var a=Venue.RULES.get(k,[])
		var why=Venue.block(run,k) if not camp else ""
		var over=not why and hit("invite_"+k,889,y,565,73)
		box(889,y,565,73,Color("ffda78") if over else (PAPER if not why else Color("e6dbcf")),over,5)
		var label="露天过夜" if camp else a[1]
		txt(label,914,y+37,25,INK if not why else MUTE)
		var desc=run.camp_price_hint()+" · 恢复较少" if camp else "%d 分   ¥ %d"%[a[2],Venue.price(s,k)]
		if k=="mix": desc="120 分   工钱 20~50 元"
		if k=="cook": desc="90 分   工钱 15~35 元"
		if k=="collect": desc="35 分   回收 0~6 元"
		if k=="walk": desc="20 分   偶遇"
		if k=="meal": desc+="   饱腹 +40" if pilot() else "   恢复体力"
		if host==1 and k!="slots": desc+="   心情"
		txt(why if why else desc,1427,y+37,21,MUTE if why else BLUE,2,332)
	var chatted=s.talked[host]==s.day
	var gifted=s.gifted[host]==s.day
	button("npc_chat","今天聊过了" if chatted else "聊聊  ·  10 分",115,749,303,56,GOLD,"heart",chatted or run.now_minute()>1430)
	button("npc_gift","今天送过了" if gifted else "送礼  ·  5 分",436,749,303,56,PAPER,"case",gifted or run.now_minute()>1435)
	button("npc_bio","街坊手记",757,749,305,56,LIGHT,"book")
	button("venue_exit","先走了  Esc",1080,749,343,56,LIGHT)

func wait_message() -> String:
	var opens=People.HOURS[host][0]*60
	var message="等到开门要花 %d 分钟。"%(opens-run.now_minute())
	if pilot():
		var food=run.hunger_at(opens)
		message+="到时饱腹会剩 %d。"%food
		if host==2 and not food: message+="空腹没法接班，最好先去吃点东西。"
	if run.due() and opens>=660 and not s.clocked: message+="等到那时就赶不上准时打卡了。"
	return message

func instruction(k:String) -> String:
	match k:
		"mix": return "五杯无酒精特调。按单选原料，液面到绿色刻度就停。每交一杯 4 元，合格再加 6 元。"
		"cook": return "五碗面，三口锅。一共九拍，翻勺时三锅一起煮，刚好就出锅。每交一碗 3 元，合格加 4 元，合格三碗包饭。"
		"cards": return "跟我比点数。尽量接近 21，超过就输。我不到 17 必须补牌，只收茶位费。"
		"pool": return "你有六杆。点桌面瞄准，调力度，再击球。把三个彩球全送进袋就算赢。"
		"chess": return "你执黑先行。横、竖、斜先连成五子就赢。输了也能解解闷。"
		"slots": return "三个轮子各有五种等可能的图案。两个相同返 2 元，三个相同返 15 元。每天最多三次，只用游戏币。"
		"scratch": return "刮到幸运号就中奖。5 元奖占 30%，15 元占 5%，50 元占 1%，其余没奖。每天最多三张，只用游戏币。"
		"walk": return "沿着这条小路走一走，总能遇到点新鲜事。"
		"collect": return "把路边的瓶罐和纸箱收起来，送到回收点，每件一元。枯叶不用捡。每天可以找一次。"
		"listen": return "今天放的是海上录的唱片。苏打水不加糖，歇一会儿能回 10 体力、22 心情。"
	return "刚熬好的葱油。吃完恢复 12 体力、5 心情。"+("还会增加 40 饱腹。" if pilot() else "")

func draw_housing():
	fill(0,0,1536,864,Color("121b345c"))
	if panel=="sign_house":
		dialog("确认购房" if buying else "确认月租","home",420,898)
		var cost=Career.HOUSE_PRICE if buying else run.monthly_rate()
		txt("现在支付 ¥ %s    ·    余款 ¥ %s"%[money(cost),money(s.money-cost)],768,top+29,31,INK,1)
		txt("获得永久产权，原有租期不折现。" if buying else "覆盖第 %d 至 %d 晚，跨发薪日有效，到期回到日租。"%[s.day,s.day+6],768,top+99,23,BLUE,1)
		txt("购买后无法撤销。" if buying else "七晚共节省 %d 元，不自动续费。"%(7*run.daily_rate()-cost),768,top+155,23,RED,1)
		duo("house_back","再想想","house_yes","确认付款",top+215)
		return
	dialog("梧桐公寓   /   住房","home",642,1002)
	var x=dialog_x+35
	txt(run.home_label(),x,top+23,29,GREEN)
	txt("现金 ¥ "+money(s.money),x+926,top+23,26,INK,2)
	rule(top+65)
	txt("日租单间    ¥ %d / 晚"%run.daily_rate(),x,top+112,27)
	txt("睡前结账，基础恢复 49 体力。月租或自有住房每晚恢复 62 体力。",x,top+166,22,BLUE)
	var why=run.house_block(false)
	row("lease","月租    ¥ %d / 七晚"%run.monthly_rate(),why if why else "今晚起住满一个月，少花 %d 元。"%(7*run.daily_rate()-run.monthly_rate()),top+222,"home",GOLD,not why.is_empty())
	why=run.house_block(true)
	row("own","买下公寓    ¥ "+money(Career.HOUSE_PRICE),why if why else "一次付清，永久免租。房产计入净资产。",top+319,"star",PAPER,not why.is_empty())
	primary("close","返回",top+442)

func draw_directory():
	var i=contact
	var venue=City.STOPS[City.GARDEN+i]
	draw_texture_rect(SCENES[i],Rect2(0,0,1536,864),false)
	if panel=="memory_page":
		draw_memory(i)
		return
	dialog("街坊手记     /     认识了 %d 位邻居"%s.met.size(),"heart",778,1250)
	var x=dialog_x+32
	for j in 5:
		var y=top+4+j*111
		var stop=City.STOPS[City.GARDEN+j]
		var on=hit("meet_"+str(j),x,y,389,97)
		box(x,y,389,97,GOLD if on or j==i else LIGHT,on or j==i)
		slab(x+14,y+12,76,72,Color(People.COLORS[j]))
		icon(stop[1],x+52,y+48,3)
		txt(People.NAMES[j] if j in s.met else "未结识",x+110,y+30,26,INK if j in s.met else MUTE)
		txt(stop[0],x+110,y+66,21,BLUE)
		if j in s.met:
			icon("heart",x+300,y+31,2)
			txt(str(s.friends[j]),x+342,y+31,23,INK,1)
			if s.chapters[j] in [1,2] and s.talked[j]!=s.day and (s.chapters[j]==1 or s.friends[j]>=5):
				txt("有后续",x+357,y+66,20,RED,2)
	var l=x+418
	box(l,top,763,548,NAVY,true)
	draw_texture_rect(SCENES[i],Rect2(l+9,top+9,745,249),false,Color("b3b2c4"))
	fill(l+9,top+9,745,249,Color("0f182971"))
	if i in s.met:
		var tex=FACES[i]
		var wide=roundi(tex.get_width()*320.0/tex.get_height())
		draw_texture_rect_region(tex,Rect2(l+161-wide*.5,top+9,wide,249),Rect2(0,0,tex.get_width(),tex.get_height()*249.0/320.0))
		box(l+329,top+42,389,174,NIGHT)
		txt(People.NAMES[i]+"   /   "+People.ROLES[i],l+357,top+82,25,LIGHT)
		txt("交情 %d / 10"%s.friends[i],l+357,top+132,22,CYAN)
		meter(l+357,top+166,333,19,s.friends[i],10,Color(People.COLORS[i]))
		var likes=People.LIKES[i]
		txt("喜欢   "+Retail.ITEMS[likes[0]][0]+"、"+Retail.ITEMS[likes[1]][0],l+32,top+297,24,GOLD)
		paragraph(People.BIO[i],l+32,top+349,700,23,LIGHT)
		txt("《"+People.STORY_NAMES[i]+"》   "+(People.FAVORS[i] if s.chapters[i]==3 else People.topic(s,i)),l+32,top+448,22,CYAN,0,693)
		txt(("今天已送礼" if s.gifted[i]==s.day else "今天还可以送礼")+"    ·    "+("当面聊天，送礼各限一次" if pilot() else "到店后可购买小礼物"),l+32,top+497,21,LIGHT)
	else:
		txt(venue[0],l+381,top+128,42,LIGHT,1)
		txt("有人常在这里。第一次见面，先打个招呼吧。",l+32,top+314,25,LIGHT)
		txt(venue[6],l+32,top+383,24,CYAN)
		txt("见面后会在这里记下名字、喜好和近况。",l+32,top+480,22,GOLD)
	button("close","返回手机",x,top+578,389,64,LIGHT)
	button("recall","翻开漫画" if i==4 and s.chapters[i]==3 else "回忆对话",l,top+578,321,64,PAPER,"book",not s.chapters[i])
	var open_hours="全天" if i==0 else "%d~%d 点"%People.HOURS[i]
	button("contact_map","地图 · "+venue[0]+"   "+open_hours,l+335,top+578,428,64,GOLD,"pin",s.hour>=24 or not City.quote(s,City.GARDEN+i).walk_ok)

func draw_memory(i:int):
	var story=People.STORIES[i]
	var branch=s.memories[i]
	var comic=i==4 and s.chapters[i]==3
	dialog("街坊手记   /   "+People.NAMES[i]+"  ·  "+People.STORY_NAMES[i],"book",748,1100)
	var x=dialog_x+35
	if comic:
		var captions=["他一夜之间成了百万富翁。","打卡机比他晚醒了十分钟。","‘水烧开了，这次它没叫。’"] if not branch else ["他一夜之间成了百万富翁。","最后一班船没赶上，坐了头班。","厨房里，多出一双筷子。"]
		for n in 3:
			var l=x+n*345
			box(l,top+6,336,378,NAVY,true)
			var bg=[SCENES[4],SCENES[0] if branch else BACKGROUNDS.office,SCENES[3] if branch else BACKGROUNDS.office][n]
			draw_texture_rect_region(bg,Rect2(l+8,top+14,320,250),Rect2((.09+.17*n)*bg.get_width(),0,.47*bg.get_width(),.66*bg.get_height()))
			if n<2 or not branch:
				draw_texture_rect(px.person(0,n==2,n,false),Rect2(l+98+n*27,top+60,141,201),false)
				if n==0: icon("coin",l+64,top+79,6)
				if n==2: icon("cup",l+96,top+165,6)
			else:
				for j in 2:
					slab(l+25+j*148,top+187,136,57,PAPER)
					for a in 2: fill(l+40+j*148,top+201+a*13,107,7,INK)
			paragraph(captions[n],l+22,top+306,293,22,LIGHT)
		txt("《明天还上班吗》  ·  完",x+7,top+447,28,INK)
		txt("送给 "+s.player+"，谢谢你给我的下一格。      宋扬",x+1020,top+495,23,BLUE,2)
	else:
		box(x,top+8,1030,164,NAVY)
		txt(People.NAMES[i],x+26,top+45,23,GOLD)
		paragraph(story[0],x+26,top+91,970,24,LIGHT)
		txt(s.player+"    「"+story[1+branch]+"」",x+17,top+222,26,GREEN)
		paragraph(story[3+branch],x+17,top+278,980,24,INK)
		rule(top+349)
		txt("后来",x+17,top+387,24,GREEN)
		paragraph(story[5+branch] if s.chapters[i]>=2 else "下次见面再问问吧。",x+17,top+436,981,23,INK)
		if s.chapters[i]==3: txt(People.FAVORS[i],x+17,top+502,22,BLUE)
	primary("close","合上这一页",top+553)
