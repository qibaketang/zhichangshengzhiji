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
	began=Time.get_ticks_msec()
	var a=game.fish_round
	while not a.result and Time.get_ticks_msec()-began<195000:
		await process_frame
		frames+=1
		if game.panel=="fish_pause": game.activate("fish_go")
		if a.phase!=previous:
			previous=a.phase
			reaction=a.elapsed+(.29 if a.phase=="away" else .32)
			if a.phase=="away": mouse=not mouse
			if a.phase=="turn": print("Turn ",a.elapsed," progress ",a.score," risk ",game.Fish.chance(a))
		if not a.result and a.elapsed>=reaction:
			var want=a.phase=="away" and game.Fish.chance(a)<56
			if down!=want: hold(want)
		var n=capture.get_frames_available()
		if n>0:
			audio_frames+=n
			for sample in capture.get_buffer(n): max_sample=maxf(max_sample,absf(sample.x))
	var actual=(Time.get_ticks_msec()-began)/1000.0
	var ok=game.panel=="fish_end" and a.result=="win" and actual<=185 and max_sample>.01 and max_sample<1.0
	print("PLAY ",a.result," elapsed ",a.elapsed," wall ",actual," checks ",a.checks," frames ",frames," audio frames ",audio_frames," peak ",max_sample," ok ",ok)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	quit(0 if ok else 1)
