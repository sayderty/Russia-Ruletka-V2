extends SceneTree
var app
var errors={}
func _init():
	call_deferred("test")
func check():
	for child in app.ui.get_children():
		if child is Label or child is Button:
			if child.position.x+child.size.x>1441 or child.position.y+child.size.y>811:
				errors[child.text]=child.size
func test():
	if OS.get_environment("VERA_TEST_ROOT").is_empty() or not OS.get_user_data_dir().begins_with(OS.get_environment("VERA_TEST_ROOT")+"/"):
		push_error("Run via tools/test_ui.sh to isolate the save file")
		quit(1)
		return
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.prof.music=0
	app.prof.sfx=0
	app.prof.fast=true
	for p in ["profile","help","settings","reset"]:
		app.show_panel(p)
		check()
	for style in 3:
		app.run.start(100001,0)
		app.go()
		var s=app.run.s
		var steps=0
		while s.phase!="grade":
			check()
			steps+=1
			assert(steps<100)
			match s.phase:
				"story": app.progress_cut(true)
				"event": app.take_event(style==2 and app.run.event_ok())
				"plan":
					app.show_panel("bag")
					app.back()
					app.tariff(style==1 or (style==2 and s.i%2==1))
					if app.run.paired() and s.h==2: app.flip_pair()
					if steps<4:
						assert(s.phase=="plan")
					var send=style==2 and s.i==5 and app.run.can_send()
					if s.bag.size() and app.run.allowed(s.bag[0],app.bold,app.same):
						app.use_item(0)
					if steps<4:
						app.commit(send)
						var f=FileAccess.open(app.SAVE,FileAccess.READ)
						var recorded=f.get_var()
						assert(recorded.run==s and recorded.run.phase=="receipt")
						while app.locked: await process_frame
					else:
						app.run.commit(app.bold,app.same,app.slot,send)
						app.go()
				"receipt": app.advance()
				"draft": app.upgrade(s.draft[0])
				"shop":
					if style==2:
						for g in [-2,-1]:
							if app.run.buyable(g) and s.cash>=15: app.purchase(g)
					app.travel()
			if s.phase=="choice": app.finish(5 if app.run.unlock() else 4)
			await process_frame
		check()
		var marks=app.prof.marks
		app.draw_screen()
		assert(app.prof.marks==marks)
		app.show_panel("review")
		app.back()
		print("UI completed: ",s.ending," ",app.run.grade())
		app.close_shift()
	print("OVERFLOW: ", errors)
	assert(errors.is_empty())
	app.queue_free()
	await process_frame
	quit()
