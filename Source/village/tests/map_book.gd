extends SceneTree
const Book=preload("res://map_book.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.lobby.config="user://maps_test_"+str(Time.get_ticks_usec())
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_custom")
	var m=v.setup
	var original=v.g
	for k in ["spawn_2","faction","teams_3","style","level_4","mode_1","army_0","biome","stock_2","book","keep_2"]: v.activate(k)
	var code:String=Book.encode(m)
	assert(Book.valid(code) and m.book.slots[2]==code)
	for i in 15:
		var bad:=code.left(i)+str((int(code[i])+1)%10)+code.substr(i+1)
		assert(not Book.decode(m,bad) and Book.encode(m)==code)
	var path=m.terrain.main_path.duplicate()
	for k in ["close","default","book","keep_2"]: v.activate(k)
	assert(m.book.pending==2 and m.book.slots[2]==code)
	v.activate("recall_2")
	assert(m.terrain.main_path==path and code==Book.encode(m))
	for k in ["default","book"]: v.activate(k)
	for d in code: v.activate("digit_"+d)
	v.activate("decode")
	assert(v.g==original and Book.encode(m)==code and not m.book.opened)
	v.activate("apply")
	assert(v.g.rules.clan and v.g.ai.level==4 and v.g.rules.teams==3 and v.g.rules.stock==2 and v.g.rules.beacons)
	print("Saved map settings, check digits, preview and application PASS")
	v.queue_free()
	quit()
