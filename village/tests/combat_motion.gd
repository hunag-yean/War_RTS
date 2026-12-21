extends SceneTree
## The painted attacks keep the original contact distance. Only ranged cues
## need to remember a facing after release, never a new animation on a unit.
const S=preload("res://settlement.gd")
const A=preload("res://action_art.gd")
const Store=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	v.muted=true
	v.refined=true
	v.royal_style=true
	v.action_preview=true
	assert(v.gait.active(v))
	var g:S=v.g
	var p:S.Piece=g.forces[v.ids(S.GUARD)[0]]
	var foe:=g.add(S.RAIDER,p.at+Vector2i(4,0))
	for clan in [false,true]:
		g.rules.clan=clan
		for role in S.Corps.BLUE.size():
			v.gait.reset()
			g.equip(p,role)
			g.tick+=12
			p.last_strike=g.tick
			p.wait=g.tick+S.Corps.RATE[role]
			p.facing=foe.at-p.at
			var ranged:=role in [1,4,5,6,8,S.Corps.AIR]
			if ranged: g.launch(p,foe,12,role)
			var before:=Store.capture(v)
			v.gait.sample(g)
			assert(v.gait.in_melee.has(p.id)==(role==0))
			v.elapsed=.18
			for dir in S.Flow.STEPS:
				p.facing=dir
				var offset:=A.contact(v,p)
				var expected:float=-14.*dir.x if role==0 and dir.y==0 else 0.
				assert(is_equal_approx(offset,expected))
			p.facing=foe.at-p.at
			v.elapsed=0.
			if role==0:
				var first:=10 if clan and g.tick%12<6 else 6
				assert(A.combat_frame(p,g.tick,clan)==first)
				assert(A.combat_frame(p,g.tick+.8,clan)==first+1)
			assert(before==Store.capture(v))
			if ranged:
				var shot:Array=g.shots.back()
				var launch:Vector3=v.gait.combat.flight(v,shot)
				assert(launch.z>0 and launch.z<shot[3] and launch.x>0)
				p.facing=-p.facing
				assert(v.gait.combat.flight(v,shot)==launch)
				g.tick+=7
				v.gait.sample(g)
				assert(v.gait.combat.flight(v,shot)==Vector3.ZERO)
			else: assert(v.gait.combat.launches.is_empty())
	print("Both armies, painted attacks, eight facings, spacing, launch cues and saves PASS")
	v.queue_free()
	await process_frame
	quit()
