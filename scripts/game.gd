extends "res://scripts/panels.gd"

var save_path = "user://harbor.save"
var testing=false
var bgm=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var tunes={}
var dirty=false
var save_timer=0.0

func _ready():
	testing=Engine.has_meta("test_run")
	s=run.s
	if not testing: restore()
	get_window().min_size=Vector2i(896,504)
	add_child(bgm)
	add_child(fx)
	for key in ["coast","select","bonus","rest","bad"]:
		var path="res://assets/"+key+".wav"
		if ResourceLoader.exists(path): tunes[key]=load(path)
	if tunes.has("coast"):
		bgm.stream=tunes.coast
		bgm.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bgm.stream.loop_end=bgm.stream.get_length()*bgm.stream.mix_rate
		bgm.volume_db=-11
		if music and not testing: bgm.play()
	required_panel()
	get_tree().auto_accept_quit=false

func play(key="select"):
	if sound and tunes.has(key) and not testing:
		fx.stream=tunes[key]
		fx.volume_db=-9
		fx.play()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		persist()
		get_tree().quit()

func restore():
	for path in [save_path,save_path+".bak"]:
		if not FileAccess.file_exists(path): continue
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null: continue
		var data=f.get_var(false)
		f.close()
		if not data is Dictionary or not data.has("state") or not data.state is Dictionary: continue
		var state=data.state
		if state.get("version")!=1 or not state.has_all(s.keys()): continue
		if not state.zone in BACKGROUNDS or state.firm not in [-1,0,1,2] or state.level not in range(5): continue
		run.s=state
		s=run.s
		sound=data.get("sound",true)
		music=data.get("music",true)
		if data.get("full",false): get_window().mode=Window.MODE_FULLSCREEN
		return

func persist():
	if testing: return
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
	if FileAccess.file_exists(save_path) and dir.rename(save_path,save_path+".bak")!=OK: return
	saved_ok=dir.rename(tmp,save_path)==OK
	dirty=not saved_ok

func show_panel(id:String):
	panel=id
	auto_walk=false
	walking=false
	focus=-1
	hits.clear()
	if id!="": toast_time=0
	queue_redraw()
func required_panel():
	if s.result!="": show_panel("ending")
	elif s.pending>=0: show_panel("event")
	elif s.hour>=22: show_panel("sleep")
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
func enter_place(i):
	match s.zone:
		"town":
			if i<3:
				selected=i
				if s.firm==i: visit("office",Vector2(768,665))
				else: show_panel("offer")
			elif i==3: show_panel("cafe")
			elif i==4: visit("home",Vector2(768,665))
		"office":
			if i==3: visit("town",TOWN[s.firm][3])
			else: show_panel(["work","meeting","lounge"][i])
		"home":
			if i==3: visit("town",TOWN[4][3])
			else: show_panel(["desk","sofa","sleep"][i])

func select_goal():
	if s.firm<0: show_panel("jobs")
	elif s.zone=="office":
		var meeting=panel=="profile" or (run.qualifies() and not s.reviewed)
		show_panel("")
		walk_to(1 if meeting else 0)
	else:
		if s.zone=="home": visit("town",TOWN[4][3])
		show_panel("")
		walk_to(s.firm)

func resolve_action(id,choice=-1):
	if run.reason(id)!="": return
	if id=="quiz" and choice<0:
		show_panel("quiz")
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

func activate(id:String):
	play()
	if id.begins_with("go"):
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
			if nearby()>=0: enter_place(nearby())
			else: notify_user("走近地点按 E 互动，或直接点击建筑")
		"close","next": required_panel()
		"mission": select_goal()
		"project":
			if s.level>=1: show_panel("project")
		"support","stretch","standard":
			if run.project_reason(): return
			if id=="support": run.hire_support()
			else: run.take_project(id=="stretch")
			required_panel()
			play("bonus")
			notify_user(run.note)
			persist()
		"profile","jobs","settings","sleep","help","shop": show_panel(id)
		"ledger":
			history_page=0
			show_panel("ledger")
		"more": history_page=mini(history_page+1,int((s.journal.size()-1)/7.0))
		"prev": history_page=maxi(0,history_page-1)
		"join":
			run.join_company(selected)
			if s.firm==selected:
				visit("office",Vector2(768,663))
				play("bonus")
				notify_user(run.note)
		"promote":
			var before=s.level
			run.promote()
			if s.level!=before:
				play("bonus")
				show_panel("ending" if s.won else "promoted")
				persist()
		"settle":
			run.settle()
			play("rest" if not s.result else "bad")
			show_panel("ending" if s.result else "morning")
			persist()
		"continue":
			s.result=""
			required_panel()
			persist()
		"restart":
			prev_panel=panel
			show_panel("restart")
		"cancel": show_panel(prev_panel)
		"new":
			run=Career.new()
			s=run.s
			show_panel("")
			persist()
		"quit":
			persist()
			get_tree().quit()
		"music":
			music=not music
			if music and bgm.stream: bgm.play()
			else: bgm.stop()
			persist()
		"sound":
			sound=not sound
			if sound: play()
			persist()
		"full":
			get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			persist()
		"save":
			persist()
			show_panel("")
			notify_user("进度已保存" if saved_ok else "存档失败，请检查可用空间")

func _input(event):
	if event is InputEventMouseMotion:
		pointer=event.position
		focus=-1
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=event.position
		for i in range(hits.size()-1,-1,-1):
			if hits[i][1].has_point(pointer):
				activate(hits[i][0])
				return
		if not panel and pointer.y>=437: path_to(pointer)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode
		if k==KEY_F11:
			activate("full")
		elif k==KEY_ESCAPE:
			if panel=="": activate("settings")
			elif panel=="restart": activate("cancel")
			elif panel not in ["ending","event"]: activate("close")
		elif panel=="":
			match k:
				KEY_E,KEY_ENTER,KEY_SPACE: activate("interact")
				KEY_J: activate("mission")
				KEY_P: activate("project")
				KEY_C: activate("profile")
				KEY_B: activate("ledger")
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
				elif panel in ["morning","promoted","feedback"]: activate("next")
				else: focus=1 if hits[0][0]=="close" and hits.size()>1 else 0
			elif k>=KEY_1 and k<=KEY_5:
				var index=k-KEY_1+(1 if hits[0][0]=="close" else 0)
				if index<hits.size(): activate(hits[index][0])

func _process(delta):
	clock+=delta
	toast_time=maxf(0,toast_time-delta)
	fade=maxf(0,fade-delta)
	if panel=="":
		tick(delta)
		if walking:
			dirty=true
			save_timer=1.0
		if arrived>=0:
			var a=arrived
			arrived=-1
			play()
			enter_place(a)
		if dirty and save_timer>0:
			save_timer-=delta
			if save_timer<=0: persist()
	queue_redraw()

func _draw():
	hits.clear()
	scenery()
	hud()
	toast_draw()
	if panel: panels()
	if fade>0: fill(0,0,1536,864,Color(0.09,0.08,0.2,fade*2.5))
