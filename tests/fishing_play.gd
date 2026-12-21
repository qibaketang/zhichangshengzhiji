extends SceneTree
# Real-time integration test on a desktop renderer. No game save is opened or modified.
var game
var capture=AudioEffectCapture.new()
var began
var previous=""
var reaction=0.0
var down=false
var mouse=true
var max_sample=0.0
var frames=0
var audio_frames=0
var turns=[]
var kept=0
var good_cues=true
var layers=false

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func hold(pressed):
	var e
	if mouse:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=Vector2(545,794)
	else:
		e=InputEventKey.new()
		e.keycode=KEY_SPACE
	e.pressed=pressed
	root.push_input(e,true)
	down=pressed

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.testing=false
	AudioServer.add_bus_effect(0,capture)
	game.activate("fish_demo")
	await create_timer(.55).timeout
	game.activate("fish_go")
	# A deterministic run with all four kinds of head turn.
	game.fish_round=game.Fish.start(11)
	began=Time.get_ticks_msec()
	var a=game.fish_round
	while not a.result and Time.get_ticks_msec()-began<160000:
		await process_frame
		frames+=1
		if game.panel=="fish_pause": game.activate("fish_go")
		if a.phase!=previous:
			var was=previous
			previous=a.phase
			if was=="turn" and game.Fish.open_phase(a.phase):
				if down and a.chain>0: kept+=1
			elif a.phase=="away":
				if not down: mouse=not mouse
				reaction=a.elapsed+.5
			elif a.phase=="turn":
				good_cues=good_cues and game.cue.stream==game.tunes.turn and game.Fish.chance(a)>0
				good_cues=good_cues and is_equal_approx(game.cue.pitch_scale,1.45 if a.kind=="snap" else 1.0)
				turns.append(a.kind)
				reaction=a.elapsed+.28
			elif a.phase=="watch":
				good_cues=good_cues and game.cue.stream in [game.tunes.cover,game.tunes.proud]
		if game.sneak.playing and game.groove.playing and game.groove.volume_db>-20: layers=true
		if not a.result and a.elapsed>=reaction:
			if game.Fish.open_phase(a.phase):
				var want=game.Fish.chance(a)<40
				if down!=want: hold(want)
			elif down and a.phase=="turn" and a.kind!="feint":
				hold(false)
		var n=capture.get_frames_available()
		if n>0:
			audio_frames+=n
			for sample in capture.get_buffer(n): max_sample=maxf(max_sample,absf(sample.x))
	var actual=(Time.get_ticks_msec()-began)/1000.0
	var ok=game.panel=="fish_end" and a.result=="win" and actual<=135 and kept>0 and "normal" in turns and "quick" in turns and "snap" in turns and layers and good_cues and max_sample>.01 and max_sample<1.0
	print("CUES matched ",good_cues," turns ",turns," kept ",kept," dynamic music ",layers)
	print("PLAY ",a.result," elapsed ",a.elapsed," wall ",actual," checks ",a.checks," frames ",frames," audio frames ",audio_frames," peak ",max_sample," ok ",ok)
	# Let the win sting finish, then stop playback before releasing the mixer.
	await create_timer(1.2).timeout
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	game.queue_free()
	await create_timer(.2).timeout
	quit(0 if ok else 1)
