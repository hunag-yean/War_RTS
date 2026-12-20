extends SceneTree
## Matched purchases on open ground. Swap controllers and initiative separately.
## These are deterministic fixtures for combat, not estimates of match win rates.
const S=preload("res://settlement.gd")
const PAIRS:=[
	["line",[0,0,0],[0,0,0]],
	["bows",[0,0,1,1],[0,0,1,1]],
	["charge",[0,3,3],[0,3,3]],
	["pikes",[2,2,1,1],[2,2,1,1]],
	["caster",[0,2,5,6],[0,2,5,6]],
	["air",[0,1,11],[0,1,11]],
	["escort",[0,0,8],[9,3]],
	["shock",[7,3,6],[10,2,1,1]],
	["elite",[7,0,0,8,6],[10,9,2,1,1]],
	["support",[7,3,3,8,5],[10,9,2,1,6]],
]
var g:S
var axis:=Vector2i.RIGHT

func budget(roles:Array)->Vector2i:
	var cost:=Vector2i.ZERO
	for role in roles:
		var fee:Array=S.Corps.PRICE[role]
		cost+=Vector2i(fee[0],fee[1])
	return cost

func deploy(roles:Array,left:bool,gap:int,spread:int):
	var side:=1 if left else -1
	var front:=0
	var back:=0
	for role in roles:
		var ranged:bool=S.Corps.REACH[role]>2
		var pos:=back if ranged else front
		if ranged: back+=1
		else: front+=1
		var offset:=int((pos+1)/2)*(1 if pos%2==1 else -1)
		var at:=Vector2i(32,32)-axis*side*(gap+int(ranged)*2)+Vector2i(-axis.y,axis.x)*spread*offset
		var unit:=g.add(S.GUARD if left else S.RAIDER,at)
		if role: g.equip(unit,role)
		unit.task="attack" if left else "raid"

func play(pair:Array,swap:bool,right_first:bool,gap:int,spread:int)->int:
	g.rules.clan=swap
	g.forces.clear()
	g.things.clear()
	g.occupied.clear()
	g.airspace.clear()
	g.shots.clear()
	g.tick=0
	deploy(pair[2 if swap else 1],true,gap,spread)
	deploy(pair[1 if swap else 2],false,gap,spread)
	for t in 220:
		g.tick+=1
		g.effects.clear()
		g.crossings.clear()
		g.resolve_shots()
		var actors:=g.forces.values()
		if right_first:
			actors=actors.filter(func(a):return a.red)+actors.filter(func(a):return not a.red)
		for actor:S.Piece in actors:
			if actor.hp<=0 or (actor.variant==5 and g.heal(actor)): continue
			var target:S.Piece
			var distance:=1000
			for foe:S.Piece in g.forces.values():
				if actor.red==foe.red or not g.can_hit(actor,foe): continue
				var d:=foe.near(actor.at)
				if d<distance:
					target=foe
					distance=d
			g.engage(actor,target)
		if g.count(S.GUARD)==0 or g.count(S.RAIDER,false,true)==0:
			if g.shots: continue
			break
	var left:=int(g.count(S.GUARD)>0)
	var right:=int(g.count(S.RAIDER,false,true)>0)
	return (right-left) if swap else (left-right)

# Wide sweep: add up to three ordinary units to each set of unique units.
# Enumerate each multiset once, put melee first and skip unanswerable air battles.
func rosters(elite:Array,first:=0,remaining:=3)->Array:
	var options:=[]
	if elite.any(func(role):return S.Corps.REACH[role]<=2):
		var row:=[]
		for front in [true,false]:
			for unit in elite:
				if (S.Corps.REACH[unit]<=2)==front: row.append(unit)
		options.append(row)
	if remaining>0:
		for role in [0,1,2,3,4,5,6,11]:
			if role<first or (role in [4,5] and role in elite): continue
			options.append_array(rosters(elite+[role],role,remaining-1))
	return options

func counters_air(team:Array,enemy:Array)->bool:
	return 11 not in enemy or team.any(func(role):return role in [1,5,6,8,11])

func all_pairs()->Array:
	var cases:=PAIRS.slice(0,6)
	for pair in [[[8],[9]],[[7],[10]],[[7,8],[9,10]],[[8],[10]],[[7],[9]]]:
		var right:=rosters(pair[1])
		for a in rosters(pair[0]):
			var cost:=budget(a)
			for b in right:
				if cost!=budget(b) or not counters_air(a,b) or not counters_air(b,a): continue
				cases.append(["unique "+str(pair)+" "+str(a)+" v "+str(b),a,b])
	return cases

func _initialize():
	g=S.new(60811,1,null,64,false)
	g.things.clear()
	for row in g.terrain: row.fill(0)
	g.refresh_graph()
	var cases:=all_pairs() if "--full" in OS.get_cmdline_user_args() else PAIRS
	for pair in cases:
		assert(budget(pair[1])==budget(pair[2]))
		var result:=[0,0,0]
		var by_player:=[0,0,0]
		for direction in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			axis=direction
			g.fields.clear()
			for gap in [1,3,5]:
				for spread in [1,3]:
					for swap in [false,true]:
						for reverse in [false,true]:
							var winner:=play(pair,swap,reverse,gap,spread)
							result[1-winner]+=1
							by_player[1+(winner if swap else -winner)]+=1
		if pair[0]=="line": assert(by_player[0]==by_player[2] and by_player[0]>0)
		print(pair[0]," ",budget(pair[1])," kingdom / draw / clan ",result," player / draw / AI ",by_player)
	print("Equal-cost formations PASS")
	quit()
