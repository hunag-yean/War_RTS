extends SceneTree
## Run the optional guide using only buttons drawn by the game.
const Scene=preload("res://village.tscn")
const Sim=preload("res://settlement.gd")
var failed:=false

func check(value:bool,label:String) -> void:
	if not value:
		push_error(label)
		failed=true

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.enhanced=false
	await process_frame
	for n in [60811,60812]:
		game.restart(n)
		game.muted=true
		game.activate("play")
		var g:Sim=game.g
		var used:={}
		var started:=false
		var resources:=false
		for i in 850:
			if i%10==0 and not started:
				game.refresh_display(0,[])
				await process_frame
				await process_frame
				for zone in game.zones:
					var key:String=zone[1]
					if not key.begins_with("quick_"): continue
					for pressed in [true,false]:
						var input:=InputEventMouseButton.new()
						input.button_index=MOUSE_BUTTON_LEFT
						input.pressed=pressed
						input.position=zone[0].get_center()
						game._input(input)
					used[key]=true
					if key=="quick_attack":
						started=true
						check(game.following,"follow the attacking squad")
					break
			game._process(Sim.STEP)
			if g.delivered>0 and g.things[2].hp<2200: resources=true
			if g.result!="": break
		check(resources,"home mine used and cargo delivered")
		check(used.has_all(["quick_gather","quick_1","quick_2","quick_train","quick_attack"]),"complete guided opening")
		check(g.built==2 and g.recruited>=4,"farmer construction and paid training")
		check(g.conquered and g.result=="won","destroy keep on map %d"%n)
		print(n," guided result ",g.result," trained ",g.recruited," tick ",g.tick)
	game.queue_free()
	await process_frame
	print("Opening ", "FAIL" if failed else "PASS")
	quit(int(failed))
