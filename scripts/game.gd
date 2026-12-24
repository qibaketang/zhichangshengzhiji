extends "res://scripts/activities_ui.gd"

const Neighborhood=preload("res://scripts/neighborhood.gd")
var save_path = "user://office_days.save"
var testing=false
var bgm=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var tunes={}
var sneak=AudioStreamPlayer.new()
var cue=AudioStreamPlayer.new()
var groove=AudioStreamPlayer.new()
var reward_fx=AudioStreamPlayer.new()
var desk_fx=AudioStreamPlayer.new()
var next_typing=0.0
var typing_key=0
var stored_run
var from_backup=false
var dirty=false
var save_timer=0.0

func _ready():
	testing=Engine.has_meta("test_run")
	s=run.s
	init_field()
	if not testing: restore()
	get_window().min_size=Vector2i(896,504)
	add_child(bgm)
	add_child(fx)
	add_child(sneak)
	add_child(cue)
	add_child(groove)
	add_child(reward_fx)
	add_child(desk_fx)
	sneak.stream=preload("res://assets/fish/sneak.wav")
	sneak.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	sneak.stream.loop_end=roundi(sneak.stream.get_length()*sneak.stream.mix_rate)
	groove.stream=preload("res://assets/fish/groove.wav")
	groove.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	groove.stream.loop_end=roundi(groove.stream.get_length()*groove.stream.mix_rate)
	for key in ["splash","switch","combo","turn","safe","caught","win","point","proud","cover",
		"ready","rustle","bluff","combo2","combo3","combo4","keys0","keys1","keys2"]:
		tunes[key]=load("res://assets/fish/"+key+".wav")
	for key in ["coast","select","bonus","rest","bad"]:
		var path="res://assets/"+key+".wav"
		if ResourceLoader.exists(path): tunes[key]=load(path)
	tunes.merge(preload("res://scripts/store_audio.gd").effects())
	for key in ["clack","wood","drop","dish","paper"]:
		tunes[key]=load("res://assets/neighborhood/"+key+".wav")
	if tunes.has("coast"):
		bgm.stream=tunes.coast
		bgm.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bgm.stream.loop_end=bgm.stream.get_length()*bgm.stream.mix_rate
		bgm.volume_db=-11
		if music and not testing and DisplayServer.get_name()!="headless": bgm.play()
	show_panel("title")
	if not testing and "--stroll" in OS.get_cmdline_user_args(): preview_street()
	if not testing and "--office" in OS.get_cmdline_user_args(): preview_office()
	if not testing and "--yunfan" in OS.get_cmdline_user_args(): open_pilot()
	if not testing and "--fish" in OS.get_cmdline_user_args(): fish_intro(true)
	get_tree().auto_accept_quit=false

func _exit_tree():
	groove.stop()
	reward_fx.stop()
	desk_fx.stop()
	sneak.stop()
	cue.stop()
	bgm.stop()
	fx.stop()

func play(key="select"):
	if sound and tunes.has(key) and not testing:
		fx.stream=tunes[key]
		fx.volume_db=-9
		fx.play()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready(): pause_fish()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		persist()
		get_tree().quit()

func read_file(path:String):
	if not FileAccess.file_exists(path): return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f: return {}
	var data=f.get_var(false)
	f.close()
	if not data is Dictionary or not data.get("state") is Dictionary: return {}
	return data

func restore():
	locked=false
	from_backup=false
	for path in [save_path,save_path+".bak"]:
		if not FileAccess.file_exists(path): continue
		locked=true
		var data=read_file(path)
		if not data: continue
		if not data.state.get("version",0) is int or data.state.get("version",0)>8: return
		if not run.load_state(data.state): continue
		locked=false
		from_backup=path!=save_path
		existing=true
		s=run.s
		sound=data.get("sound",true)
		music=data.get("music",true)
		if data.get("full",false): get_window().mode=Window.MODE_FULLSCREEN
		return
	if not locked:
		for path in ["user://streetlife.save","user://streetlife.save.bak","user://comeback.save","user://comeback.save.bak","user://career_paths.save","user://career_paths.save.bak","user://first_month.save","user://first_month.save.bak","user://harbor.save","user://harbor.save.bak"]:
			var old=read_file(path)
			if old and old.state.get("version") in [1,2,3,4,5] and Career.new().load_state(old.state):
				legacy=old.state
				break

func persist():
	if testing or preview or not started or locked: return
	var tmp=save_path+".tmp"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	saved_ok=false
	if not f: return
	f.store_var({"state":s,"sound":sound,"music":music,"full":get_window().mode==Window.MODE_FULLSCREEN})
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok: return
	var dir=DirAccess.open("user://")
	if not from_backup and FileAccess.file_exists(save_path) and dir.rename(save_path,save_path+".bak")!=OK: return
	saved_ok=dir.rename(tmp,save_path)==OK
	if saved_ok: from_backup=false
	dirty=not saved_ok

func show_panel(id:String):
	speech_time=0.0
	if s.get("outside",false) and id not in ["sleep","bank","finance","savings","nights","payment","fund","freedom","month"]: s.outside=false
	brush=false
	if id=="market" and price not in Market.prices(s): price=Market.prices(s)[1]
	if id in ["title","pilot_start","morning","creator"]: guided_offer=""
	run.sync_staff()
	field.visible=id=="creator"
	panel=id
	route_stop=-1
	auto_walk=false
	walking=false
	focus=-1
	hits.clear()
	if id!="": toast_time=0
	queue_redraw()
func required_panel():
	if s.venue_game:
		host=s.venue_game.host
		show_panel("play_room")
		return
	if s.outside and not s.result and not s.unread and s.pending<0 and City.at_place(s,City.GARDEN):
		show_panel("sleep")
		return
	if s.stall:
		price=s.stall.price
		restock=false
		method=0
		show_panel("stall")
		return
	if run.expire_delivery():
		persist()
		notify_user(run.note)
	if pilot() and run.fishing():
		fish_trial=false
		fish_round=s.pilot.shift
		Fish.tick(fish_round,0.0,false)
		clear_streak()
		fish_keys=0
		show_panel("fish_pause")
		fish_music()
	elif pilot() and s.pilot.shift:
		piece_flash=0
		show_panel("shift" if s.pilot.shift.speed else "shift_pause")
	elif s.result!="": show_panel("ending")
	elif s.unread: show_panel("month")
	elif s.pending>=0: show_panel("event")
	elif s.hour>=24: show_panel("sleep")
	else: show_panel("")
func notify_user(msg):
	toast=msg
	toast_time=3.5

func visit(zone,p):
	s.zone=zone
	s.pos=p
	show_panel("")
	fade=0.22
	facing_up=false
	persist()
func open_map(stop:int=-1,signed:bool=false):
	signed_route=signed
	if stop<0:
		if s.courier: stop=run.delivery_stop()
		elif pilot() and run.hunger()<20 and Retail.snack(run)<0: stop=City.nearest_store(s)
		elif s.firm>=0 and run.due() and s.zone!="office": stop=City.FIRM+s.firm
		else: stop=City.MARKET if s.zone!="harbor" else City.HOME
	if guided_offer and stop!=run.activity_stop(guided_offer): guided_offer=""
	destination=stop
	show_panel("map")

func at_stop(stop:int):
	if stop<0 or stop>=City.STOPS.size(): return
	City.doorstep(s,stop)
	show_panel("")
	persist()
	enter_place(City.locations(s,City.district(s)).find(stop))

func start_outdoors():
	var from=City.district(s)
	var start_x=City.road_x(s)
	s.zone=City.ZONES[from]
	s.pos=Vector2(start_x,City.FEET[from])
	show_panel("")

func travel():
	if panel!="map": return
	var q=City.quote(s,destination)
	if not q.walk_ok: return
	if q.near:
		at_stop(destination)
		return
	start_outdoors()
	walk_street(destination)

func walk_to_station():
	if panel not in ["","map"] or not City.station_walk(s).walk_ok: return
	if City.at_station(s):
		show_panel("station")
		return
	start_outdoors()
	var i=City.district(s)
	street_target(i,City.BUS_POLE[i],STATION)

func board_bus(to:int):
	if panel!="station" or not City.at_station(s): return
	var q=City.bus_quote(s,to)
	if q.reason: return
	ride_from=City.district(s)
	ride_to=to
	bus_cost=q.fare
	bus_minutes=q.minutes
	bus_east=ride_to>ride_from
	run.cash(-bus_cost)
	run.spend_minutes(bus_minutes)
	run.log_item("公交  "+City.NAMES[ride_from]+"站 → "+City.NAMES[to]+"站  -%d 元  %d 分钟"%[bus_cost,bus_minutes])
	bus_clock=0
	# Store the disembarkation point with the fare before playing the animation.
	City.arrive_station(s,to)
	persist()
	show_panel("bus")

func finish_bus():
	if panel!="bus": return
	required_panel()
	fade=.18
	if not toast_time: notify_user("已到"+City.NAMES[ride_to]+"站")

func enter_place(i):
	if s.zone=="store":
		if Room.nearby(s)!=i: return
		stock_page=0
		flash_until=0
		match i:
			Room.EXIT:
				if s.retail.basket: show_panel("leave_shop")
				else: exit_retail()
			Room.TILL: show_panel("till")
			_:
				shelf=i
				show_panel("shelf")
		return
	if i==STATION_ID and City.at_station(s):
		show_panel("station")
		return
	if i<0 or i>=spots().size(): return
	if City.street(s):
		var stop=spots()[i]
		if run.expire_delivery():
			persist()
			notify_user(run.note)
		if stop==run.delivery_stop() and City.at_place(s,stop):
			show_panel("handoff")
			return
		if guided_offer and guided_day==s.day and stop==run.activity_stop(guided_offer) and City.at_place(s,stop):
			var local_offer=guided_offer
			guided_offer=""
			if local_offer!="pitch":
				offer_id=local_offer
				origin_panel="today"
				show_panel("activity")
				return
			if s.firm>=0 and stop==City.FIRM+s.firm:
				visit("office",Vector2(768,665))
				if s.clocked:
					offer_id=local_offer
					origin_panel="today"
					show_panel("activity")
				else:
					walk_to(0)
					notify_user("汇报前先打卡，打卡后可按 O 查看邀约")
				return
		if stop>=City.GARDEN:
			Neighborhood.enter(self,stop-City.GARDEN)
			return
		if pilot() and stop>=City.STORE:
			if stop==City.CLINIC:
				if City.at_place(s,stop): show_panel("clinic")
			elif run.enter_store(stop):
				visit("store",s.pos)
				play("door")
			return
		match stop:
			City.HOME:
				if run.homeless(): show_panel("blocked")
				else: visit("home",Vector2(768,665))
			City.CAFE: show_panel("cafe")
			City.COURT: show_panel("court")
			City.DELIVERY: show_panel("delivery")
			City.MARKET: show_panel("market")
			City.BOOKS: show_panel("books")
			_:
				selected=stop-City.FIRM
				chosen_job="dev" if run.dev() else Career.JOB_IDS[selected]
				dev_jobs=chosen_job=="dev"
				if s.firm==selected: visit("office",Vector2(768,665))
				else: show_panel("offer")
	elif i==3:
		var stop=City.HOME if s.zone=="home" else City.FIRM+s.firm
		City.doorstep(s,stop)
		visit(s.zone,s.pos)
	elif s.zone=="office": show_panel(["work","meeting","lounge"][i])
	else: show_panel(["desk","sofa","sleep"][i])

func select_goal():
	if run.overdue() and not panel:
		show_panel("bank")
		return
	if s.firm<0: show_panel("jobs")
	elif run.weekend() and panel in ["","today"]: show_panel("sidejob")
	elif s.zone=="office":
		var meeting=panel in ["profile","roadmap"] or (run.qualifies() and not s.reviewed)
		show_panel("")
		walk_to(1 if meeting else 0)
	else: open_map(City.FIRM+s.firm)

func resolve_action(id,choice=-1):
	if run.reason(id)!="": return
	if id=="quiz" and choice<0:
		s.sprint=false
		s.patch=false
		show_panel("quiz")
		return
	if pilot() and id in Yunfan.WORK:
		launch_shift(id,choice)
		return
	run.perform(id,choice)
	run.check_end()
	persist()
	if id=="quiz":
		play("bad" if run.note.begins_with("未通过") else "bonus")
		show_panel("feedback")
	else:
		if run.notice!="": play("bonus")
		required_panel()
		notify_user(run.note)

func start_creation():
	draft=Career.new()
	field.text=draft.s.player
	page=0
	show_panel("story")

func allocate(state:Dictionary,i:int,amount:int):
	if state.points<amount or state.abilities[i]+amount not in range(7): return
	state.points-=amount
	state.abilities[i]+=amount

func preview_street():
	office_demo=false
	if not preview: stored_run=run
	preview=true
	started=true
	rent_demo=false
	stroll=true
	run=Career.new(12)
	s=run.s
	s.hour=15
	s.minute=15.0
	s.pos.x=825
	last_points=s.points
	reward_time=0
	show_panel("")
	notify_user("按 A / D 沿街走    Shift 跑步    M 查看地图")

func preview_rent():
	office_demo=false
	stroll=false
	rent_demo=true
	if not preview: stored_run=run
	preview=true
	started=true
	run=Career.new(44)
	run.join_company(0,"dev")
	s=run.s
	s.merge({"day":4,"hour":16,"speed":0,"money":670,"energy":52,"debt":4400,
		"paid":true,"done":run.target(),"attended":true,"clocked":true,"trial":false,
		"prepaid":600,"billed_day":3,"wages":2,"base_pay":1460,"perf_pay":240,
		"zone":"harbor","pos":City.position(City.MARKET),"badges":["trial"]},true)
	s.old_rent_end=7
	s.period.merge({"living":150,"principal":600,"paid":750},true)
	s.journal.clear()
	run.log_item("旧约房租挑战 · 今晚要付 1,050 元，手头只有 670 元")
	last_points=s.points
	reward_time=0
	show_panel("today")

func preview_branch():
	office_demo=false
	stroll=false
	rent_demo=false
	if not preview: stored_run=run
	preview=true
	started=true
	run=Career.new(45)
	run.join_company(0,"dev")
	s=run.s
	s.merge({"level":3,"skill":38,"xp":214,"rep":89,"day":8,"closed":1,"money":2650,
		"debt":4000,"opening":2650,"rank":4,"abilities":[2,2,1,2,1],"points":3,
		"zone":"office","pos":Vector2(678,642),"clocked":true,"trial":false,
		"badges":["trial","first_pay","promotion1","promotion2","promotion3"],
		"skills":{"coding":57,"architecture":29,"team":24},"wages":5,
		"headhunt":{"company":"yuanwan","until":12},"headhunted":[1,3]},true)
	s.journal.clear()
	run.log_item("高级工程师 · 晋升体验，不写入存档")
	last_points=s.points
	reward_time=0
	show_panel("branch")

func preview_office():
	stroll=false
	rent_demo=false
	office_demo=true
	if not preview: stored_run=run
	preview=true
	started=true
	run=Career.new(44)
	run.join_company(0,"dev")
	s=run.s
	s.merge({"day":3,"hour":9,"speed":1,"money":600,"opening":1300,"energy":85,"debt":4400,
		"clocked":true,"trial":false,"prepaid":600,"billed_day":2,"wages":2,"base_pay":1460,
		"perf_pay":240,"zone":"office","pos":Vector2(727,625),"badges":["trial"],"skill":4,"xp":41},true)
	s.old_rent_end=7
	s.period.merge({"living":100,"principal":600,"paid":700},true)
	s.office.bonds[0]=[2,1,1]
	s.journal.clear()
	run.log_item("旧租约明晚交租 · 还差 500 元，办公室有急单")
	last_points=s.points
	reward_time=0
	show_panel("brief")

func front_action(id:String) -> bool:
	if id.begins_with("plus") or id.begins_with("minus"):
		var state=draft.s if panel=="creator" else s
		allocate(state,id.right(1).to_int(),1 if id.begins_with("plus") else -1)
		if panel!="creator": persist()
		return true
	if id.begins_with("mode"):
		draft.configure(id.right(1).to_int())
		return true
	match id:
		"office_demo": preview_office()
		"preview": preview_branch()
		"stroll": preview_street()
		"survival": preview_rent()
		"preview_end":
			if not preview: return true
			run=stored_run
			s=run.s
			preview=false
			office_demo=false
			stroll=false
			rent_demo=false
			started=false
			reward_time=0
			show_panel("title")
		"begin":
			if locked: return true
			if existing: activate("restart")
			else: start_creation()
		"title":
			show_panel("title")
		"new": start_creation()
		"resume","inherit":
			if locked: return true
			if id=="inherit":
				if legacy.is_empty() or not run.load_state(legacy): return true
				s=run.s
			started=true
			last_points=s.points
			existing=true
			required_panel()
			if id=="inherit": persist()
		"page":
			page+=1
			if page==STORY.size(): show_panel("creator")
		"skip": show_panel("creator")
		"male","female": draft.s.gender=int(id=="female")
		"auto":
			while draft.s.points:
				allocate(draft.s,draft.s.abilities.find(draft.s.abilities.min()),1)
		"depart":
			if locked and not draft is Yunfan: return true
			draft.s.player=field.text.strip_edges().left(6)
			if draft.s.player.is_empty(): draft.s.player="林小满"
			if draft is Yunfan:
				start_pilot(true)
				return true
			run=draft
			s=run.s
			started=true
			existing=true
			persist()
			play("bonus")
			Neighborhood.intro(self)
		_: return false
	return true

func next_ticket():
	var prefix=["YF-","色号 ","凭证 "][s.firm]
	var value=randi_range(1234,8988)
	ticket=prefix+str(value)
	code_choices=[ticket,prefix+str(value+[1,10,100].pick_random()),prefix+str(value-[1,10,100].pick_random())]
	code_choices.shuffle()
	hits.clear()

func finish_ticket():
	s.challenge_score=code_score
	resolve_action("quiz",0)

func sign_offer():
	var was_inside=s.zone=="office"
	var last_stop=City.FIRM+s.firm
	if run.join_company(selected,chosen_job):
		if was_inside: City.doorstep(s,last_stop)
		play("bonus")
		if City.quote(s,City.FIRM+selected).near:
			visit("office",Vector2(768,663))
			notify_user(run.note)
		else:
			open_map(City.FIRM+selected,true)
			persist()
	else: show_panel("jobs")

func career_action(id:String) -> bool:
	if id.begins_with("train"):
		if run.train(id.right(1).to_int()):
			play("bonus")
			persist()
			required_panel()
			notify_user(run.note)
		return true
	if panel=="circuit" and (id.begins_with("tile") or id=="assist"):
		var completed=board.assist() if id=="assist" else board.turn(id.substr(4).to_int())
		if completed:
			s.challenge_score=1
			resolve_action("quiz",0)
		return true
	match id:
		"skills","branch","roadmap","resign_info","switch_info","contract": show_panel(id)
		"dev_jobs","other_jobs","jobs":
			dev_jobs=id!="other_jobs"
			show_panel("jobs")
		"promote","lead","expert","switch_now":
			if id=="promote" and run.dev() and s.level==3:
				if not run.review_block(): show_panel("branch")
				return true
			previous_pay=run.salary()
			var before=s.level
			switched=id=="switch_now"
			if switched:
				if not run.switch_track(): return true
			else:
				run.promote(id if id!="promote" else "")
				if s.level==before: return true
			play("bonus")
			show_panel("ending" if s.result else "promoted")
			persist()
		"sign": sign_offer()
		"resign":
			if run.resign():
				required_panel()
				persist()
				notify_user(run.note)
		"link_intro":
			if run.dev() and not run.reason("quiz"):
				board_limit=20+run.skill_rank("architecture")*2
				show_panel("link_intro")
		"link_start":
			if run.dev() and not run.reason("quiz"):
				s.sprint=false
				s.patch=true
				s.challenge_score=0
				timer=board_limit
				board.start(s.seed+s.day*117+s.quiz*31,s.level,run.skill_rank("coding"))
				show_panel("circuit")
		_: return false
	return true

func handle_app(id:String) -> bool:
	if id.begins_with("speed"):
		s.speed=id.right(1).to_int()
		persist()
		return true
	if id.begins_with("job") and id!="jobs":
		selected=id.right(1).to_int()
		chosen_job="dev" if dev_jobs else Career.JOB_IDS[selected]
		show_panel("offer")
		return true
	if id.begins_with("reply"):
		if id.right(1).to_int()==interview()[4]:
			if s.firm>=0: show_panel("contract")
			else: sign_offer()
		else:
			s.attempts+=1
			reply=interview()[5]
			show_panel("rejected")
			play("bad")
		return true
	if id.begins_with("stop_") and panel=="map":
		var stop=id.substr(5).to_int()
		if stop in range(City.STOPS.size()) and stop in City.locations(s,City.STOPS[stop][2]):
			destination=stop
			if guided_offer and stop!=run.activity_stop(guided_offer): guided_offer=""
			signed_route=false
		return true
	if id.length()==5 and id.begins_with("sell") and id.right(1).is_valid_int():
		var item=Career.UPGRADES[id.right(1).to_int()]
		if item[0] in s.upgrades:
			s.upgrades.erase(item[0])
			run.cash(int(item[2]*0.6))
			run.log_item("出售"+item[1]+" +%d 元"%int(item[2]*0.6))
			play("bonus")
			persist()
			show_panel("bank")
		return true
	if id.begins_with("repay"):
		ticket=id.substr(5)
		show_panel("payment")
		return true
	if id.begins_with("match") and panel=="sprint":
		if code_choices[id.right(1).to_int()]==ticket: code_score+=1
		else:
			code_miss+=1
			play("bad")
		if code_score>=6 or code_miss>=3: finish_ticket()
		else: next_ticket()
		return true
	match id:
		"goals","phone","bank","bag","ability","interview","sidejob","month","savings": show_panel(id)
		"punch":
			run.punch()
			if s.firm<0:
				required_panel()
				notify_user(run.note)
			else: show_panel("work")
			persist()
		"do_regular":
			if run.reason("regular"): return true
			work_elapsed=0.0
			show_panel("working")
		"fast":
			if run.reason("quiz"): return true
			code_score=0
			code_miss=0
			timer=20.0+mini(10,int(s.skill/3.0))
			s.sprint=true
			s.patch=false
			next_ticket()
			show_panel("sprint")
		"pay":
			run.repay(int(ticket))
			play("bonus")
			persist()
			show_panel("bank")
		"save_more","withdraw_all":
			run.transfer(mini(50000,s.money) if id=="save_more" else -s.deposit)
			persist()
		"put","take":
			run.transfer(500 if id=="put" else -500)
			persist()
		"read":
			if s.unread:
				s.unread=false
				persist()
				if preview or s.result or s.pending>=0 or not Neighborhood.morning(self): required_panel()
			else: show_panel("bank")
		_: return false
	return true

func street_job_click(id:String) -> bool:
	if not started or panel in ["title","pilot_start","pilot_reset","creator","story","restart"]: return false
	if id=="offer_venue" and panel=="activity":
		var stop=run.activity_stop(offer_id)
		if stop>=0:
			guided_day=s.day
			guided_offer=offer_id
			open_map(stop)
		return true
	if id in ["take_rush","take_relief"] and panel=="activity" and offer_id in ["rush","relief"]:
		offer_id=id.substr(5)
		life_click("accept_offer")
		return true
	if id in ["do_side","do_freelance"] and run.commit_warning() and panel!="gig_conflict" and run.missed_job() and not run.gig_used() and run.now_minute()<=(13 if run.escrow() else 19)*60:
		conflicting_job=id
		show_panel("gig_conflict")
		return true
	if panel=="gig_conflict" and id=="accept_conflict":
		resolve_action(conflicting_job.substr(3))
		return true
	if s.stall:
		if panel=="wrap_up":
			if id=="finish_stall":
				var unopened=s.stall.history.is_empty()
				if run.close_stall():
					persist()
					play("paid" if unopened or run.job_receipt.revenue>=run.job_receipt.cost else "bad")
					if unopened:
						required_panel()
						notify_user(run.note)
					else: show_panel("market_done")
			elif id in ["close","back_stall"]: show_panel("stall")
			return true
		if panel!="stall": return true
		if id.begins_with("method_"):
			var choice=id.substr(7).to_int()
			if choice in range(Market.METHODS.size()): method=choice
		elif id.begins_with("price_"):
			var p=id.substr(6).to_int()
			if p in Market.prices(s): price=p
		elif id=="restock": restock=not restock
		elif id=="eat_skewer" and pilot() and run.eat_skewer():
			play("rest")
			persist()
		elif id in ["wrap_up","close"]: show_panel("wrap_up")
		elif id=="sell_hour" and run.sell_hour(price,method,restock):
			persist()
			play("market_sale" if s.stall else ("paid" if run.job_receipt.revenue>=run.job_receipt.cost else "bad"))
			restock=false
			method=0
			show_panel("stall" if s.stall else "market_done")
		return true
	if panel=="market":
		if pilot() and id=="market_food":
			open_map(City.SUPERMARKET)
			return true
		if id.begins_with("stock_"):
			var count=id.substr(6).to_int()
			if count in Market.STOCK: stock=count
			return true
		if id.begins_with("price_"):
			var p=id.substr(6).to_int()
			if p in Market.prices(s): price=p
			return true
		if id=="open_stall":
			if run.open_stall(stock,price):
				method=0
				restock=false
				play("supply")
				persist()
				show_panel("stall")
			return true
		if id=="ask_wait":
			if run.now_minute()<Market.START: show_panel("wait_market")
			return true
	if panel=="wait_market":
		if id=="wait_open" and run.wait_for_market(): persist()
		show_panel("market")
		return true
	if panel=="delivery" and id.begins_with("route_"):
		selected_route=id.substr(6)
		if not run.dispatch_block(run.dispatch(selected_route)): show_panel("route_info")
		return true
	if id=="take_route" and panel=="route_info":
		if run.take_delivery(selected_route):
			play("dispatch")
			persist()
			open_map(run.delivery_stop())
		else: show_panel("delivery")
		return true
	if id=="dispatch_map":
		open_map(City.DELIVERY)
		return true
	if not s.courier: return false
	if id=="waybill" or (id=="mission" and panel=="") or (id=="close" and panel=="return_order"):
		show_panel("handoff" if City.at_place(s,run.delivery_stop()) else "waybill")
		return true
	if id in ["return_order","sleep","settle"]:
		stop_for_sleep=id!="return_order"
		show_panel("return_order")
		return true
	if id=="return_ok" and panel=="return_order":
		run.cancel_delivery()
		persist()
		if stop_for_sleep: show_panel("sleep")
		else:
			required_panel()
			notify_user(run.note)
		return true
	if id=="guide_order":
		open_map(run.delivery_stop())
		return true
	if id in ["dropoff","help_dropoff","add_stop"]:
		if panel in ["handoff","waybill"] and run.deliver(id=="help_dropoff",id=="add_stop"):
			persist()
			play("signature" if s.courier else "paid")
			show_panel("delivery_done")
		else: required_panel()
		return true
	return false

func life_click(id:String) -> bool:
	if id.begins_with("ride_"):
		if id.substr(5).is_valid_int(): board_bus(id.substr(5).to_int())
		return true
	if id.begins_with("act_"):
		if not run.activity(id.substr(4)): return true
		offer_id=id.substr(4)
		if panel!="activity": origin_panel=panel
		show_panel("activity")
		return true
	if id.begins_with("invest_"):
		if run.fund_buy(int(id.substr(7))): persist()
		return true
	match id:
		"today","fund","freedom","finance","nights","court","books","delivery","market": show_panel(id)
		"map": open_map()
		"harbor": open_map(City.MARKET)
		"cafe_route": open_map(City.CAFE)
		"food_job": open_map(City.DINER)
		"bar_job": open_map(City.BAR)
		"garden_route": open_map(City.GARDEN)
		"station": walk_to_station()
		"east","west": next_street(1 if id=="east" else -1)
		"walk_route": travel()
		"arrive": finish_bus()
		"accept_offer":
			var a=run.activity(offer_id)
			var paid_stake=run.escrow()
			if run.life_action(offer_id):
				receipt_title="行动完成"
				receipt_line=activity_stats(a)
				if offer_id=="tender": receipt_line="明天 13 点前开工，留出 5 小时和 45 体力，违约损失全部垫款。"
				elif offer_id=="contract": receipt_line="明天 19 点前开始交付，留出 3 小时和 25 体力。"
				elif paid_stake and offer_id=="finish": receipt_line="收回垫款 %d 元，额外净赚 %d 元。"%[paid_stake,a.cash-paid_stake]
				elif a.npc>=0: receipt_line+="    "+Career.PEOPLE[a.npc]+" 交情 %d / 3"%s.contacts[a.npc]
				play("bonus")
				persist()
				show_panel("receipt")
			else: required_panel()
		"advance_pay","bridge","redeem":
			var ok=false
			if id=="advance_pay": ok=run.draw_salary()
			elif id=="bridge": ok=run.borrow()
			else: ok=run.fund_exit()
			if ok:
				play("bonus")
				persist()
				show_panel("bank")
		_: return false
	return true

func office_action(id:String) -> bool:
	if s.firm<0 or s.zone!="office": return false
	if id=="staff":
		show_panel("staff")
	elif id=="to_work":
		show_panel("work")
	elif id=="brief":
		if not run.request_block(): show_panel("brief")
		else: show_panel("staff")
	elif id.begins_with("talk_"):
		conversation=id.substr(5)
		if panel=="" and conversation=="0" and not run.request_block():
			show_panel("brief")
		elif panel=="" and conversation=="0" and not run.office_block("late"):
			conversation="late"
			show_panel("talk")
		elif panel=="" and not run.office_block("news") and int(conversation)==run.headline()[0]:
			conversation="news"
			show_panel("talk")
		else: show_panel("talk")
	elif id.begins_with("bid_") and panel=="brief":
		if run.accept_request(id.substr(4)):
			office_reply="已接下急单" if s.deadline else "今天不接单"
			show_panel("office_summary")
			persist()
	elif id.begins_with("decide") and panel=="talk":
		office_reply=run.office_scene(conversation)[1]
		if run.decide(conversation,id.right(1).to_int()):
			run.check_end()
			if s.firm<0:
				required_panel()
				notify_user(run.note)
			else:
				play("bonus")
				show_panel("office_summary")
			persist()
	else: return false
	return true

func open_pilot():
	pilot_old={"run":run,"path":save_path,"backup":from_backup,"locked":locked,"saved":saved_ok,
		"started":started,"panel":panel,"existing":existing,"stock":stock,"price":price,"jobs":dev_jobs}
	candidate=null
	pilot_backup=false
	pilot_error=false
	if not testing:
		for path in [pilot_save,pilot_save+".bak"]:
			if not FileAccess.file_exists(path): continue
			pilot_error=true
			var value=read_file(path)
			if not value: continue
			var schema=value.state.get("version",0)
			if not schema is int or schema>8: break
			var info=value.state.get("pilot",{})
			if not info is Dictionary or not info.get("revision",0) is int: continue
			if info.get("revision",0)>1: break
			var restored=Yunfan.new()
			if restored.load_state(value.state):
				candidate=restored
				pilot_backup=path!=pilot_save
				pilot_error=false
				break
	show_panel("pilot_start")

func start_pilot(fresh:bool):
	if not pilot_old or pilot_error: return
	run=draft if fresh else candidate
	if fresh: run.begin()
	s=run.s
	save_path=pilot_save
	from_backup=pilot_backup
	locked=false
	started=true
	preview=false
	stock=12
	price=15
	last_points=s.points
	reward_time=0
	saved_ok=true
	dev_jobs=true
	dirty=false
	persist()
	required_panel()
	if fresh: Neighborhood.intro(self)

func leave_pilot():
	if not pilot_old: return
	if pilot():
		persist()
		if not saved_ok:
			notify_user("保存失败，进度已保留在当前窗口。")
			return
	var prior=pilot_old
	pilot_old={}
	run=prior.run
	s=run.s
	save_path=prior.path
	locked=prior.locked
	existing=prior.existing
	saved_ok=prior.saved
	from_backup=prior.backup
	started=prior.started
	stock=prior.stock
	price=prior.price
	dev_jobs=prior.jobs
	reward_time=0
	last_points=s.points
	dirty=false
	draft=Career.new()
	show_panel("title")

func launch_shift(key:String,choice:int=-1):
	if run.begin_shift(key,choice,stock,price):
		shown_order=-1
		piece_flash=0
		persist()
		show_panel("shift")
	else:
		required_panel()
		notify_user("当前无法开始，检查时间、体力和饱腹。")

func follow_step():
	var id=run.next_step().id
	match id:
		"commute": open_map(City.FIRM)
		"supply": open_map(City.nearest_store(s))
		"work","meeting","lounge":
			if s.zone!="office": open_map(City.FIRM)
			else:
				show_panel("")
				walk_to(["work","meeting","lounge"].find(id))
		"late":
			conversation="late"
			show_panel("talk")
		_: activate(id)

func pilot_action(id:String) -> bool:
	match id:
		"pilot":
			if not pilot(): open_pilot()
		"pilot_quick":
			if candidate or pilot_error: return true
			draft=Yunfan.new()
			for i in 5: allocate(draft.s,i,1)
			start_pilot(true)
		"pilot_create","pilot_confirm":
			if candidate and id=="pilot_create":
				show_panel("pilot_reset")
			else:
				draft=Yunfan.new()
				field.text=draft.s.player
				show_panel("creator")
		"pilot_resume":
			if candidate: start_pilot(false)
		"pilot_exit","shift_exit": leave_pilot()
		"pilot_back":
			var origin=pilot_old.panel
			pilot_old={}
			draft=Career.new()
			show_panel(origin)
		"pilot_menu": show_panel("pilot_start")
		"title":
			if pilot_old and draft is Yunfan: show_panel("pilot_start")
			else: return false
		_:
			if not pilot(): return false
			if panel in ["shift","shift_pause"]:
				shift_input(id)
				return true
			if id=="mission" and panel in ["","morning","payout","work","today"]:
				if s.pending>=0 or s.unread or s.result or s.hour>=24: required_panel()
				else: show_panel("agenda")
				return true
			if id=="follow_step" and panel=="agenda":
				follow_step()
				return true
			if id.begins_with("eat_"):
				var item=id.substr(4).to_int()
				if panel==("clinic" if item==4 else "till") and run.eat(item):
					persist()
					play("rest")
					required_panel()
					notify_user(run.note)
				return true
			match id:
				"bike","agenda": show_panel(id)
				"help": show_panel("pilot_help")
				"buy_bike":
					if run.buy_bike():
						play("bonus")
						required_panel()
						notify_user(run.note)
						persist()
				"do_regular": launch_shift("regular")
				"decide0":
					if conversation!="late" or panel!="talk": return false
					launch_shift("late")
				"accept_offer":
					if offer_id in ["finish","consult"]: launch_shift(offer_id)
					else: return false
				_: return false
	return true

func shift_input(id:String):
	var a=s.pilot.shift
	if id in ["shift_pause","shift_resume","close"]:
		a.speed=int(panel=="shift_pause")
		show_panel("shift" if a.speed else "shift_pause")
		persist()
		return
	if id=="shift_abandon" and panel=="shift_pause":
		run.abandon_shift()
		persist()
		required_panel()
		notify_user("已放弃本班，未消耗时间、体力和现金。")
		return
	if id=="shift_finish" and a.good>=2:
		run.commit_shift()
	elif panel=="shift" and id.begins_with("piece"):
		# Ignore buffered clicks for a board that has already been replaced.
		if shown_order!=a.round: return
		var previous=a.good
		piece_right=run.hit_piece(int(id.right(1)))
		piece_flash=.75
		if not piece_right: play("bad")
		if a.good==previous: return
		hits.clear()
	else: return
	play("bonus")
	persist()
	if not s.pilot.shift: show_panel("payout")

func fish_music():
	var active=panel.begins_with("fish")
	bgm.stream_paused=active
	if not active or panel in ["fish_pause","fish_end"]:
		cue.stop()
		desk_fx.stop()
		reward_fx.stop()
	if not active or not music or (panel=="fish_end" and fish_round.result=="caught"):
		sneak.stop()
		groove.stop()
		return
	if not testing and DisplayServer.get_name()!="headless":
		if not sneak.playing:
			sneak.play()
			groove.play()
		sneak.stream_paused=panel=="fish_pause"
		groove.stream_paused=sneak.stream_paused
		sneak.volume_db=-13 if panel=="fish" else -19
		groove.volume_db=-60

func play_sample(player:AudioStreamPlayer,key:String,db:float,pitch:float=1.0):
	if not sound or testing: return
	player.stream=tunes[key]
	player.pitch_scale=pitch
	player.volume_db=db
	player.play()

# Minigames are mutually exclusive. Foley and outcome cues use separate players.
func foley(key:String,db:float=-10.0,pitch:float=1.0):
	play_sample(desk_fx,key,db,pitch)

func table_contact(kind:String,force:float):
	if kind=="pocket":
		play_sample(cue,"wood",-6,.71)
	elif clock>=next_clack:
		next_clack=clock+.052
		var strength=clampf(force/1250.0,0.0,1.0)
		play_sample(cue,"clack",-16.0+strength*10.0,1.04+strength*.19)

func fish_cue(key:String):
	play_sample(cue,key,-5 if key=="caught" else -8)

func clear_streak():
	fish_start_score=fish_round.score
	fish_gain=0.0
	fish_flash=0.0
	fish_gain_time=0.0
	fish_bluff=0.0
	next_typing=.55

func mix_fish(dt:float):
	var turning=fish_round.phase=="turn"
	var tier=Fish.tier(fish_round)
	if music and not testing:
		var target=-16.0+tier*1.7 if fish_keys else -60.0
		groove.volume_db=move_toward(groove.volume_db,target,dt*90)
		sneak.volume_db=move_toward(sneak.volume_db,-16.0 if turning else -13.0,dt*56)
	if not fish_keys and not turning:
		next_typing-=dt
		if next_typing<=0:
			play_sample(desk_fx,"keys"+str(typing_key%3),-8 if fish_round.phase=="watch" else -11)
			next_typing=[1.15,.76,1.48,.93][typing_key%4]
			typing_key+=1

func fish_intro(trial:bool):
	if not trial and (not pilot() or run.fish_block()): return
	fish_round=Fish.start(randi())
	clear_streak()
	fish_summary={}
	fish_trial=trial
	fish_keys=0
	show_panel("fish_ready")
	fish_music()

func pause_fish():
	if panel!="fish": return
	fish_keys=0
	Fish.tick(fish_round,0.0,false)
	clear_streak()
	show_panel("fish_pause")
	cue.stop()
	fx.stop()
	fish_music()
	if not fish_trial: persist()

func fish_action(id:String) -> bool:
	if id=="fish_demo" and panel=="title":
		fish_intro(true)
		return true
	if id=="do_fish" and panel=="work" and pilot():
		fish_intro(false)
		return true
	if not panel.begins_with("fish"): return false
	match id:
		"fish_pause": pause_fish()
		"fish_go","fish_again":
			if panel=="fish_ready" and not fish_trial:
				if not run.begin_fish(): return true
				fish_round=s.pilot.shift
				persist()
			elif panel=="fish_end" and id=="fish_again" and fish_trial:
				fish_round=Fish.start(randi())
			elif panel not in ["fish_ready","fish_pause"]: return true
			var resumed=panel=="fish_pause"
			fish_keys=0
			clear_streak()
			shift_save=0
			show_panel("fish")
			if not resumed: fish_cue("ready")
			fish_music()
		"fish_leave":
			if fish_trial: show_panel("title")
			elif panel=="fish_pause": leave_pilot()
			elif panel=="fish_ready": show_panel("work")
			elif panel=="fish_end": required_panel()
			if not panel.begins_with("fish"):
				fish_trial=false
				fish_round={}
				fish_summary={}
			fish_music()
		"music","sound","full": return false
	return true

func hold_fish(mask:int,down:bool):
	var previous=fish_keys
	if down: fish_keys|=mask
	else: fish_keys&=~mask
	if bool(previous)==bool(fish_keys): return
	if fish_keys:
		clear_streak()
		desk_fx.stop()
		if fish_round.phase!="watch": play("splash")
	else:
		fish_gain_time=1.15 if fish_gain>=.05 else 0.0
		fish_flash=0.0
		next_typing=.23
		play("switch")
	update_fish(0.0)

func fish_input(event) -> bool:
	if panel=="fish" and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=event.position
		if event.pressed and Rect2(1453,5,75,66).has_point(pointer): pause_fish()
		else: hold_fish(1,event.pressed)
		return true
	if not event is InputEventKey: return false
	var key=event.keycode
	if key==KEY_F11: return false
	if event.echo: return true
	if panel=="fish":
		if key==KEY_ESCAPE and event.pressed: pause_fish()
		elif key==KEY_SPACE: hold_fish(2,event.pressed)
		return true
	if not event.pressed: return true
	if key==KEY_ESCAPE:
		activate("fish_go" if panel=="fish_pause" else "fish_leave")
		return true
	if key==KEY_ENTER and focus<0:
		activate(("fish_again" if fish_trial else "fish_leave") if panel=="fish_end" else "fish_go")
		return true
	return false

func update_fish(dt:float):
	var old_phase=fish_round.phase
	var before=Fish.tier(fish_round)
	var old_second=floori(fish_round.chain+Fish.EPS)
	var old_turn_time=fish_round.turn_time
	dt=minf(dt,.1)
	fish_flash=maxf(0.0,fish_flash-dt)
	fish_bluff=maxf(0.0,fish_bluff-dt)
	fish_gain_time=maxf(0.0,fish_gain_time-dt)
	Fish.tick(fish_round,dt,fish_keys!=0)
	if fish_keys: fish_gain=fish_round.score-fish_start_score
	shift_save+=dt
	if fish_round.result:
		fish_keys=0
		if not fish_trial:
			fish_summary=run.finish_fish()
			persist()
		show_panel("fish_end")
		fx.stop()
		fish_music()
		fish_cue("win" if fish_round.result=="win" else "caught")
		return
	mix_fish(dt)
	if fish_round.phase!=old_phase:
		match fish_round.phase:
			"away","suspect":
				if old_phase=="turn":
					# A feint may return straight to high risk, with no fresh safety window.
					var kept=fish_keys and fish_round.chain>=old_turn_time
					fish_bluff=1.0 if kept or not fish_keys else 0.0
					if kept: fish_cue("bluff")
				elif old_phase=="watch":
					fish_cue("safe")
				elif fish_round.phase=="suspect":
					play_sample(desk_fx,"rustle",-12)
					next_typing=.5
			"turn":
				desk_fx.stop()
				play_sample(cue,"turn",-8,1.45 if fish_round.kind=="snap" else 1.0)
			"watch":
				fish_cue("cover" if fish_gain_time>0 else "proud")
	if fish_keys:
		var tier=Fish.tier(fish_round)
		if tier>before:
			fish_flash=.95
			play_sample(reward_fx,"combo" if tier==1 else "combo"+str(tier),-7)
		elif floori(fish_round.chain+Fish.EPS)>old_second:
			play_sample(reward_fx,"point",-13,1.0+tier*.12)
	if not fish_trial and shift_save>=4.0:
		shift_save=0.0
		persist()

func exit_retail():
	run.leave_store()
	visit(s.zone,s.pos)
	play("door")

func retail_action(id:String) -> bool:
	if not pilot(): return false
	var inside=s.zone=="store"
	if id=="bag" and panel!="groceries":
		stock_page=0
		show_panel("groceries")
		return true
	if panel in ["groceries","basket","till"]:
		if id in ["stock_prev","stock_next"]:
			stock_page+=1 if id=="stock_next" else -1
			hits.clear()
			focus=-1
			return true
	if panel=="groceries" and id.begins_with("discard_"):
		discard_id=id.substr(8).to_int()
		if s.retail.bag.has(discard_id): show_panel("discard_item")
		return true
	if panel=="discard_item" and id in ["discard_one","keep_item","close"]:
		if id=="discard_one" and s.retail.bag.has(discard_id):
			Retail.remove_one(s.retail.bag,discard_id)
			persist()
		show_panel("groceries")
		return true
	if panel=="groceries" and id.begins_with("consume_"):
		var item=id.substr(8).to_int()
		if Retail.use_item(run,item):
			persist()
			play("rest")
			required_panel()
			notify_user(run.note)
		return true
	if not inside: return false
	if id=="shop_speed":
		s.speed=[1,2,4,0][[0,1,2,4].find(s.speed)]
		persist()
		return true
	if id=="basket" and panel=="":
		stock_page=0
		show_panel("basket")
		return true
	if id=="to_till" and panel in ["basket","shelf","leave_shop"]:
		show_panel("")
		walk_to(Room.TILL)
		return true
	if id=="put_back" and panel=="leave_shop":
		exit_retail()
		return true
	if id.begins_with("pick_") and panel=="shelf":
		var item=id.substr(5).to_int()
		if Retail.pick(s,item):
			shopping_flash=Retail.ITEMS[item][0]+"   +1    已放入购物篮"
			play("scan")
			persist()
		else:
			shopping_flash="购物篮满了，先去结账吧"
			play("bad")
		flash_until=clock+1.3
		return true
	if id.begins_with("less_") and panel in ["basket","shelf","till"]:
		var item=id.substr(5).to_int()
		if s.retail.basket.has(item):
			Retail.remove_one(s.retail.basket,item)
			flash_until=0
			focus=-1
			hits.clear()
			persist()
		return true
	if id=="store_pay" and panel=="till":
		receipt_items=s.retail.basket.duplicate()
		register_total=Retail.total(s)
		if Retail.checkout(run):
			show_panel("shop_paid")
			persist()
			play("paid")
		return true
	return false

func activate(id:String):
	if Neighborhood.activate(self,id): return
	if s.pending>=0 and panel in ["receipt","payout","feedback","market_done","fish_end"] and id in ["today","mission","next","close"]:
		required_panel()
		return
	play()
	if fish_action(id) or retail_action(id) or street_job_click(id): return
	if pilot_action(id) or front_action(id) or office_action(id) or career_action(id) or life_click(id) or handle_app(id): return
	if id.begins_with("go") and id.length()==3:
		show_panel("")
		walk_to(id.right(1).to_int())
		return
	if id.begins_with("do_"):
		resolve_action(id.substr(3))
		return
	if id.begins_with("answer"):
		resolve_action("quiz",id.right(1).to_int())
		return
	if id.begins_with("choice"):
		run.respond(id.right(1).to_int())
		if s.pending<0:
			required_panel()
			notify_user(run.note)
			persist()
		return
	if id.begins_with("buy"):
		var i=id.right(1).to_int()
		if Career.UPGRADES[i][0] in s.upgrades or s.money<Career.UPGRADES[i][2]:return
		run.buy(i)
		show_panel("")
		play("bonus")
		notify_user(run.note)
		persist()
		return
	match id:
		"interact":
			if City.at_station(s): show_panel("station")
			elif nearby()>=0: enter_place(nearby())
			else: notify_user("走近地点按 E 互动，或直接点击建筑")
		"close","next": required_panel()
		"mission": select_goal()
		"project":
			if s.level>=1 or s.office.kind: show_panel("project")
		"support","stretch","standard":
			if run.project_reason(): return
			if id=="support": run.hire_support()
			else: run.take_project(id=="stretch")
			required_panel()
			play("bonus")
			notify_user(run.note)
			persist()
		"profile","settings","sleep","help","shop": show_panel(id)
		"ledger":
			history_page=0
			show_panel("ledger")
		"more": history_page=mini(history_page+1,int((s.journal.size()-1)/7.0))
		"prev": history_page=maxi(0,history_page-1)
		"settle":
			run.settle()
			play("rest" if not s.result else "bad")
			show_panel("ending" if s.result else ("month" if s.unread else "morning"))
			persist()
		"continue":
			s.result=""
			required_panel()
			persist()
		"restart":
			prev_panel=panel
			show_panel("restart")
		"cancel": show_panel(prev_panel)
		"quit":
			persist()
			get_tree().quit()
		"music":
			music=not music
			if music and bgm.stream: bgm.play()
			else: bgm.stop()
			fish_music()
			persist()
		"sound":
			sound=not sound
			if sound: play()
			else:
				fx.stop()
				cue.stop()
				reward_fx.stop()
				desk_fx.stop()
			persist()
		"full":
			get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			persist()
		"save":
			persist()
			show_panel("")
			notify_user("进度已保存" if saved_ok else "存档失败，请检查可用空间")

func _input(event):
	if not s.is_empty() and Neighborhood.input(self,event): return
	if panel.begins_with("fish") and fish_input(event): return
	if event is InputEventMouseMotion:
		pointer=event.position
		focus=-1
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=event.position
		for i in range(hits.size()-1,-1,-1):
			if hits[i][1].has_point(pointer):
				activate(hits[i][0])
				return
		if not panel and pointer.y>=(337 if s.zone=="store" else 437): path_to(pointer)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode
		if field.has_focus():
			if k==KEY_ESCAPE: field.release_focus()
			return
		if s.zone=="store" and panel=="" and k!=KEY_F11:
			match k:
				KEY_ESCAPE:
					if auto_walk: show_panel("")
					else: walk_to(Room.EXIT)
				KEY_E,KEY_ENTER,KEY_SPACE: activate("interact")
				KEY_B: activate("basket")
				KEY_I: activate("bag")
				KEY_0: activate("speed0" if s.speed else "speed1")
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7:
					walk_to(k-KEY_1)
			return
		if panel=="groceries" and k==KEY_I:
			activate("close")
			return
		if panel=="shelf" and k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			var items=Retail.goods(s,shelf)
			if k-KEY_1<items.size(): activate("pick_"+str(items[k-KEY_1]))
			return
		if pilot() and panel=="agenda" and k==KEY_M:
			open_map(City.nearest_store(s) if run.hunger()<20 and Retail.snack(run)<0 else -1)
			return
		if pilot() and panel=="agenda" and k==KEY_J:
			activate("close")
			return
		if pilot() and panel=="agenda" and k==KEY_ENTER and focus<0:
			activate("follow_step")
			return
		if panel=="shift" and k!=KEY_F11:
			if k>=KEY_1 and k<=KEY_5: activate("piece"+str(k-KEY_1))
			elif k in [KEY_SPACE,KEY_ESCAPE,KEY_0]: activate("shift_pause")
			elif k==KEY_ENTER and s.pilot.shift.good>=2: activate("shift_finish")
			return
		if panel=="shift_pause" and k in [KEY_ESCAPE,KEY_SPACE,KEY_0]:
			activate("shift_resume")
			return
		if panel=="bus":
			if k in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE,KEY_E]: activate("arrive")
			return
		if k==KEY_F11:
			activate("full")
		elif k==KEY_ESCAPE:
			if panel in ["title","working","sprint","circuit"]: return
			elif panel=="pilot_start": activate("pilot_back")
			elif panel=="pilot_reset": activate("pilot_menu")
			elif panel=="month": activate("read")
			elif panel=="event": activate("choice2")
			elif panel in ["creator","story"]: activate("title")
			elif panel=="" and auto_walk: show_panel("")
			elif panel=="": activate("settings")
			elif panel=="restart": activate("cancel")
			elif panel not in ["ending","event"]: activate("close")
		elif k==KEY_F and panel in ["work","meeting","lounge","project"] and s.zone=="office":
			activate("staff")
		elif panel=="":
			match k:
				KEY_E,KEY_ENTER,KEY_SPACE: activate("interact")
				KEY_J: activate("mission")
				KEY_F:
					if s.zone=="office": activate("staff")
					else: notify_user("进公司后按 F 查看部门动态")
				KEY_P: activate("project")
				KEY_C: activate("profile")
				KEY_I: activate("bag")
				KEY_K: activate("skills")
				KEY_R: activate("roadmap")
				KEY_B: activate("bank")
				KEY_O: activate("today")
				KEY_M: activate("map")
				KEY_T: activate("phone")
				KEY_G: activate("goals")
				KEY_0: activate("speed0" if s.speed else "speed1")
				KEY_H: activate("help")
				KEY_N: activate("sleep")
				_:
					if k>=KEY_1 and k<=KEY_5: walk_to(k-KEY_1)
		elif not hits.is_empty():
			pointer=Vector2(-100,-100)
			if k in [KEY_TAB,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP]:
				var direction=-1 if k in [KEY_LEFT,KEY_UP] or event.shift_pressed else 1
				focus=posmod(focus+direction,hits.size())
				play()
			elif k in [KEY_ENTER,KEY_SPACE,KEY_E]:
				if focus>=0 and focus<hits.size(): activate(hits[focus][0])
				elif panel=="title": activate("resume" if existing else "begin")
				elif panel=="pilot_start": activate("pilot_resume" if candidate else "pilot_quick")
				elif panel=="story": activate("page")
				elif panel in ["morning","promoted","feedback","receipt","office_summary","payout","market_done","delivery_done"]: activate("next")
				else: focus=1 if hits[0][0]=="close" and hits.size()>1 else 0
			elif k>=KEY_1 and k<=KEY_5:
				var index=k-KEY_1+(1 if hits[0][0]=="close" else 0)
				if index<hits.size(): activate(hits[index][0])

func _process(delta):
	Neighborhood.process(self,delta)
	clock+=delta
	toast_time=maxf(0,toast_time-delta)
	fade=maxf(0,fade-delta)
	if started and run and s.points>last_points and last_points>=0:
		reward_time=3.2
		reward_amount=s.points-last_points
	last_points=s.points if started else -1
	reward_time=maxf(0,reward_time-delta)
	if panel=="fish": update_fish(delta)
	elif panel=="shift": piece_flash=maxf(0,piece_flash-delta)
	elif panel=="bus":
		bus_clock+=delta
		if bus_clock>=1.2: finish_bus()
	elif panel=="working":
		work_elapsed+=delta
		if work_elapsed>=1.4: resolve_action("regular")
	elif panel=="circuit":
		timer-=delta
		if timer<=0: resolve_action("quiz",0)
	elif panel=="sprint":
		timer-=delta
		if timer<=0: finish_ticket()
	elif panel=="":
		tick(minf(delta,0.12))
		if run.expire_delivery():
			persist()
			notify_user(run.note)
		if s.hour>=24:
			arrived=-1
			required_panel()
			persist()
			return
		if walking:
			dirty=true
			save_timer=1.0
		if arrived>=0:
			var a=arrived
			arrived=-1
			if City.street(s): persist()
			play()
			enter_place(a)
		if dirty and save_timer>0:
			save_timer-=delta
			if save_timer<=0: persist()
	queue_redraw()

func _draw():
	hits.clear()
	if neighborhood_draw(): return
	if panel.begins_with("fish"):
		draw_fish()
		return
	if panel in ["pilot_start","pilot_reset"]:
		draw_texture_rect(BAY,Rect2(0,0,1536,864),false)
		if panel=="pilot_start": pilot_start_panel()
		else:
			dialog("另开云帆试点","flag",345,770,false)
			txt("新角色出发时会替换原试点存档，标准旅程不受影响。",768,top+48,24,INK,1)
			duo("pilot_menu","保留原档","pilot_confirm","创建新角色",top+136)
		return
	if panel in ["title","story","creator"] or (panel=="restart" and prev_panel=="title"):
		draw_front()
		return
	if s.zone=="store":
		draw_shop()
		shop_hud()
	else:
		scenery()
		hud()
	toast_draw()
	if panel: panels()
	if fade>0: fill(0,0,1536,864,Color(0.09,0.08,0.2,fade*2.5))
