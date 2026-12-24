extends RefCounted

const City=preload("res://scripts/data/city.gd")
const People=preload("res://scripts/data/neighbors.gd")
const V=preload("res://scripts/data/venue.gd")

static func think(ui,lines:Array,back:String):
	ui.reflections=lines
	ui.thought_index=0
	ui.thought_back=back
	ui.thought_scene=back
	ui.show_panel("thought")

static func intro(ui):
	var s=ui.s
	think(ui,[
		"旧办公室的门卡还夹在钱包里。昨天去退押金，才知道合伙人早就领走了。房东递给我一个箱子，里面只剩我的杯子。",
		"我叫%s。公司倒了，%d 元的债还在。窗边这张床一晚 %d 元。我把箱子塞进床底，没舍得拆。"%[s.player,s.debt,ui.run.daily_rate()],
		"今天去云帆报到，十一点前打卡。工资第七天才发，明晚得先还 %d 元。下班去罗记问问，门口那张招工纸还在不在？"%ui.run.scheduled(2)[2] if ui.pilot() else "先去面试。等我攒够一个月的房钱，再把箱子里的杯子拿出来。"],"agenda" if ui.pilot() else "welcome")

static func morning(ui) -> bool:
	var s=ui.s
	var key=""
	var line=""
	if s.dismissed>0 and s.firm<0 and "lost_job" not in s.inner:
		key="lost_job"
		line="门卡刷不响了。我在门外站了一会儿，想起那只杯子还在家里。先找份短工，今晚再把简历改一遍。"
	elif s.park_count and City.at_place(s,City.GARDEN) and "bench" not in s.inner:
		key="bench"
		line="天刚蒙蒙亮，洒水车就来了。我在长椅上坐了半宿，衬衫背后全是潮气。今天得想办法挣张床。"
	elif ui.run.overdue() and "late" not in s.inner:
		key="late"
		line="手机震了一下。还有 %d 元没付，得在第 %d 天睡前补上。那张工资条上的数字，今天一分也花不了。"%[ui.run.overdue(),s.deadline_cash]
	elif s.lease_end>0 and s.lease_end==s.day-1 and not s.owner and "renew" not in s.inner:
		key="renew"
		line="七晚过得真快。房东把续租单塞进了门缝。今天起又按晚算了，打开住房看看吧。"
	elif "free" in s.badges and "debt_free" not in s.inner:
		key="debt_free"
		line="余额下面那行欠款，终于变成了零。我关掉还款提醒，又打开看了一遍。明天开始，每一笔收入都能留给自己了。"
	elif s.closed>0 and s.last.get("received",0)>0 and "paid" not in s.inner:
		key="paid"
		line="到账短信我看了三遍。%d 元，这回是真的。该给自己找个能安心睡上七晚的地方了。"%s.last.received if not ui.run.under_contract() else "工资到账。我在备忘录里写下了下一笔要攒的钱。"
	elif s.day==2 and "second" not in s.inner:
		key="second"
		line="老闹钟比手机早响了五分钟。躺着算了两回，还是得给今晚的房钱留出 %d 元。"%ui.run.daily_rate() if not ui.run.under_contract() else "床单上有晒过的味道。我开始有点喜欢这座城了。"
	if not key: return false
	s.inner.append(key)
	ui.persist()
	think(ui,[line],"park_done" if key=="bench" else "")
	return true

static func enter(ui,index:int):
	var s=ui.s
	if not City.at_place(s,City.GARDEN+index): return
	if s.courier:
		ui.notify_user("手上还有配送，按 J 查看或退回余单")
		return
	ui.host=index
	ui.venue_line=People.greet(ui.run,index)
	if People.open(s,index) and index not in s.met:
		s.met.append(index)
		ui.persist()
	ui.show_panel("venue")
	ui.play("door")

static func back(ui):
	if ui.s.hour>=24: ui.required_panel()
	else: enter(ui,ui.host)

static func exit_game(ui,confirm:bool=false):
	var g=ui.s.venue_game
	if not g: return
	if not g.done and g.key not in ["scratch","slots","collect"] and not confirm:
		ui.show_panel("leave_game")
		return
	var was_done=g.done
	V.leave(ui.run)
	ui.persist()
	if was_done: back(ui)
	else:
		ui.play("paid" if g.pay else "rest")
		ui.show_panel("play_room")

static func activate(ui,id:String) -> bool:
	var s=ui.s
	var r=ui.run
	var panel=ui.panel
	if id=="full": return false
	if panel in ["venue","thought","chat","friend","reply_npc","invite","waiting","neighbors","memory_page","gift","housing","sign_house","leave_game"]: ui.play()
	if panel=="phone" and id=="neighbors":
		ui.contact=s.met.back() if s.met else 0
		ui.show_panel("neighbors")
		return true
	if panel in ["neighbors","memory_page"]:
		if id=="close": ui.show_panel("neighbors" if panel=="memory_page" else "phone")
		elif id=="contact_map" and panel=="neighbors": ui.open_map(City.GARDEN+ui.contact)
		elif id.begins_with("meet_") and panel=="neighbors":
			var n=id.substr(5).to_int()
			if n in range(5): ui.contact=n
		elif id=="recall" and s.chapters[ui.contact]>0: ui.show_panel("memory_page")
		return true
	if panel=="promoted" and id in ["next","close"] and not ui.preview and not ui.switched and "raise" not in s.inner:
		s.inner.append("raise")
		ui.persist()
		think(ui,["新工牌上印着「%s」。刚才在电梯里，我把它翻过来看了好几次。每个月多拿 %d 元，终于能喘口气了。"%[r.title(),r.salary()-ui.previous_pay]],"")
		return true
	if panel=="thought":
		if id in ["thought_next","next","close","skip_inner"]:
			if id not in ["skip_inner","close"] and ui.thought_index+1<ui.reflections.size():
				ui.thought_index+=1
				ui.speech_time=0
			elif ui.thought_back in ["agenda","welcome","today"]: ui.show_panel(ui.thought_back)
			else: ui.required_panel()
		return true
	if panel=="morning" and id in ["close","next","mission","today"] and not ui.preview and morning(ui):
		if id=="mission": ui.thought_back="agenda"
		elif id=="today": ui.thought_back="today"
		return true
	if panel=="sleep" and id=="camp_here" and City.at_place(s,City.GARDEN):
		s.outside=not s.outside
		ui.show_panel("sleep")
		return true
	if panel=="sleep" and s.outside and id not in ["settle","bank"]:
		if id=="close":
			if s.hour<24:
				s.outside=false
				ui.persist()
				enter(ui,0)
			return true
		s.outside=false
	if panel in ["housing","sign_house"]:
		if id=="close":
			if panel=="sign_house": ui.show_panel("housing")
			elif ui.house_origin: ui.show_panel(ui.house_origin)
			else: ui.required_panel()
		elif id=="house_back": ui.show_panel("housing")
		elif id in ["lease","own"] and panel=="housing" and not r.house_block(id=="own"):
			ui.buying=id=="own"
			ui.show_panel("sign_house")
		elif id=="house_yes" and panel=="sign_house" and r.sign_house(ui.buying):
			var lines=[r.note]
			if ui.buying:
				lines.append("钥匙转了两圈。门里的每一寸光，从今天起都属于我。")
			elif "unpacked" not in s.inner:
				s.inner.append("unpacked")
				lines.append("签完字，我把那只杯子洗干净，稳稳当当地摆在了窗台上。")
			ui.persist()
			ui.play("bonus")
			think(ui,lines,"home_done")
		return true
	if id=="housing" and panel in ["","sleep","bank","sofa","phone"] and not s.courier and not s.stall and not s.venue_game:
		ui.house_origin=panel
		ui.show_panel("housing")
		return true
	if id=="park_route" and panel=="sleep" and s.hour<24:
		ui.open_map(City.GARDEN)
		return true
	if panel not in ui.VENUE_PANELS: return false
	var who=ui.host
	if panel=="leave_game":
		if id=="abandon_game": exit_game(ui,true)
		elif id in ["close","stay_game"]: ui.show_panel("play_room")
		return true
	if panel=="play_room":
		if id in ["exit_game","close"]: exit_game(ui)
		elif not s.venue_game.done:
			var parts=id.split("_")
			var index=parts[1].to_int() if parts.size()==2 else -1
			var g=s.venue_game
			var prev_score=g.score
			var prev_round=g.round
			if g.key=="pool" and not g.moving and id=="aim":
				g.aim=ui.pointer
			elif g.key=="pool" and not g.moving and parts[0]=="power" and index in [28,65,100]:
				g.power=index
			elif V.input(r,parts[0],index):
				action_feedback(ui,g,parts[0],prev_score,prev_round)
				ui.hits.clear()
				ui.focus=-1
				ui.persist()
		return true
	if id=="venue_exit" or (id=="close" and panel=="venue"):
		ui.required_panel()
		return true
	if id in ["to_host","close"]:
		back(ui)
		return true
	if id=="ask_open" and panel=="venue" and s.hour<People.HOURS[who][0]:
		ui.show_panel("waiting")
	elif panel=="waiting" and id=="wait_venue":
		r.spend_minutes(maxi(0,People.HOURS[who][0]*60-r.now_minute()))
		ui.persist()
		back(ui)
	elif panel=="venue" and People.open(s,who):
		if id=="npc_chat" and s.talked[who]!=s.day and r.now_minute()<=1430:
			ui.social_before=[s.friends[who],s.chapters[who],s.mood]
			if s.chapters[who]==0: ui.show_panel("chat")
			else: answer(ui,People.chat(r,who))
		elif id=="npc_gift" and s.gifted[who]!=s.day and r.now_minute()<=1435:
			ui.gift_page=0
			ui.social_before=[s.friends[who],s.chapters[who],s.mood]
			ui.show_panel("gift")
		elif id=="npc_bio": ui.show_panel("friend")
		elif id=="invite_camp" and who==0:
			s.outside=true
			ui.show_panel("sleep")
		elif id.begins_with("invite_"):
			var k=id.substr(7)
			if k in V.ACTIONS[who] and not V.block(r,k):
				ui.chosen_game=k
				ui.show_panel("invite")
	elif panel=="chat" and id in ["choose_0","choose_1"]:
		answer(ui,People.chat(r,who,id.right(1).to_int()))
	elif panel=="gift":
		if id=="gift_page":
			ui.gift_page=1-ui.gift_page
			ui.hits.clear()
			ui.focus=-1
		elif id.begins_with("gift_"):
			var item=id.substr(5).to_int()
			answer(ui,People.give(r,who,item),item)
	elif panel=="invite" and id=="venue_begin" and V.begin(r,ui.chosen_game):
		ui.persist()
		ui.show_panel("play_room")
		ui.stone_reply=0.0
		ui.next_scrape=0.0
		match ui.chosen_game:
			"cards","scratch": ui.foley("paper",-11,1.28)
			"meal": ui.foley("dish",-10,.89)
	return true

static func action_feedback(ui,g:Dictionary,id:String,score:int,served:int):
	match g.key:
		"cards": ui.foley("paper",-10,1.32)
		"chess":
			ui.foley("wood",-9,.89)
			if not g.done: ui.stone_reply=.21
		"pool": ui.foley("clack",-9,.79+g.power*.002)
		"mix","cook":
			if g.round>served:
				ui.foley("dish",-9,1.14 if g.key=="mix" else .92)
				if not g.done: ui.play("bonus" if g.score>score else "bad")
			elif id=="stir": ui.foley("dish",-15,1.24)
			else: ui.foley("drop",-8,1.13 if g.key=="mix" else .91)
		"collect": ui.foley("paper",-13,1.54)
		_: if not g.done: ui.play()
	if g.done:
		var chance=g.key in ["slots","scratch"]
		if chance: ui.play("paid" if g.pay else "rest")
		else: ui.play("paid" if g.pay else ("rest" if g.get("outcome",1)!=1 else "bonus"))

static func answer(ui,line:String,item:int=-1):
	if not line: return
	var i=ui.host
	var before=ui.social_before
	var gain=ui.s.friends[i]-before[0]
	var feedback="聊了十分钟" if item<0 else "送出"+People.Goods.ITEMS[item][0]+("  ·  正合心意" if item in People.LIKES[i] else "")
	feedback+="    交情 +%d"%gain if gain else "    交情已满"
	if ui.s.mood>before[2]: feedback+="    心情 +%d"%(ui.s.mood-before[2])
	if before[1]!=ui.s.chapters[i]:
		feedback+="    "+(People.FAVORS[i] if ui.s.chapters[i]==3 else "手机手记已更新")
	ui.chat_change=feedback
	ui.chat_line=line
	ui.show_panel("reply_npc")
	ui.play("bonus")
	ui.persist()

static func process(ui,dt:float):
	ui.speech_time+=dt
	if ui.panel!="play_room": return
	var g=ui.s.venue_game
	if not g or g.done: return
	match g.key:
		"pool":
			if not g.moving: return
			var result=V.Table.step(g,dt,ui.table_contact)
			if result:
				V.end_match(ui.run,result)
				ui.play("bonus" if result==1 else "rest")
			if not g.moving: ui.persist()
		"chess":
			if ui.stone_reply>0:
				ui.stone_reply=maxf(0,ui.stone_reply-dt)
				if not ui.stone_reply: ui.foley("wood",-11,1.18)
		"mix":
			if g.picked>=0: g.elapsed+=minf(dt,.1)
		"slots":
			for i in 3:
				var stop=1.0+i*.45
				if g.elapsed<stop and g.elapsed+dt>=stop: ui.foley("clack",-11,.8+i*.1)
			g.elapsed+=dt
			if g.elapsed>=2.18:
				V.reveal(ui.run)
				ui.play("paid" if g.pay else "bad")
				ui.persist()

static func input(ui,e) -> bool:
	if ui.panel not in ui.VENUE_PANELS and ui.panel!="thought": return false
	var g=ui.s.venue_game
	if e is InputEventKey and e.pressed and not e.echo:
		var key=e.keycode
		if key==KEY_ESCAPE:
			ui.activate("close")
			return true
		if key in [KEY_ENTER,KEY_SPACE] and ui.focus<0:
			if ui.panel=="thought":
				ui.activate("thought_next")
				return true
			if ui.panel=="reply_npc":
				ui.activate("to_host")
				return true
			if ui.panel=="invite":
				ui.activate("venue_begin")
				return true
			if ui.panel=="play_room":
				if g.done: ui.activate("exit_game")
				elif g.key in ["cook","pool","mix","scratch","slots"]:
					ui.activate({"cook":"stir","pool":"strike","mix":"stop","scratch":"reveal","slots":"reveal"}[g.key])
				else: return false
				return true
		if ui.panel=="play_room" and key in range(KEY_1,KEY_6):
			# Numeric shortcuts must never select the leave button or a hidden hit target.
			if g.done: return true
			var n=key-KEY_1
			if g.key=="cook" and n<3: ui.activate("pot_"+str(n))
			elif g.key=="mix" and n<4: ui.activate("flavor_"+str(n))
			elif g.key=="cards" and n<2: ui.activate(["hit","stand"][n])
			elif g.key=="walk" and n<2: ui.activate("park_"+str(n))
			elif g.key=="pool" and n<3: ui.activate("power_"+str([28,65,100][n]))
			return true
	if ui.panel!="play_room" or not g or g.done or g.key!="scratch": return false
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		ui.brush=e.pressed
		if not ui.brush: ui.persist()
	if ui.brush and (e is InputEventMouseMotion or e is InputEventMouseButton):
		ui.pointer=e.position
		for j in 6:
			var area=ui.scratch_area(j)
			if not area.has_point(e.position): continue
			var p=e.position-area.position
			var cleared=false
			for n in 48:
				var pos=Vector2(n%8*29+15,floori(n/8.0)*21+10)
				if p.distance_to(pos)<44 and not g.scraped[48*j+n]:
					g.scraped[48*j+n]=true
					cleared=true
			if cleared and ui.clock>=ui.next_scrape:
				ui.foley("paper",-13,1.05)
				ui.next_scrape=ui.clock+.18
			if g.scraped.count(true)>=224:
				V.reveal(ui.run)
				ui.play("paid" if g.pay else "rest")
				ui.persist()
				ui.brush=false
			return true
	return false
