extends RefCounted
## Combat responses use the simulation clock, never move a Piece, and never
## retain one after removal. Captures reference only the last rendered mesh.
const Pose=preload("res://joint_motion.gd")
const Fall=preload("res://fall_motion.gd")
# Shoulder travel and recovery time in ticks. Workers have a separate profile.
const WEIGHT=[.75,1.16,.91,.70,.48,1.08,1.05,.57,.92,.87,.46,.79,1.22]
const SPAN=[1.70,1.87,1.65,1.96,2.2,1.94,1.89,2.08,1.75,1.55,2.45,2.34,1.87]
var hits:={}
var recent:={}
var deaths:={}
var last_tick:=-1

func reset():
	hits.clear()
	recent.clear()
	deaths.clear()
	last_tick=-1

func remember(id:int,tick:int,foot:Vector2,mesh:Array):
	recent[id]=[tick,foot,mesh]

func sample(g):
	if last_tick==g.tick: return
	if last_tick>g.tick: reset()
	last_tick=g.tick
	for id in deaths.keys():
		if g.tick>=deaths[id].expires: deaths.erase(id)
	for id in hits.keys():
		if g.tick-hits[id].tick>=3: hits.erase(id)
	for id in recent.keys():
		if g.tick-recent[id][0]>1: recent.erase(id)
	# Several missiles can resolve on the same tick. Combine their directions
	# and cap the strength, so a volley cannot launch a shieldman off his tile.
	for e in g.effects:
		if e.age!=g.tick or not e.has("unit_id"): continue
		var id:int=e.unit_id
		if e.style=="fall":
			var previous:Array=recent.get(id,[])
			if previous and e.kind==g.WORKER:
				var layers:Array=previous[2]
				if layers.size()==3: previous[2]=layers[0].mesh(layers[1],layers[2])
			var blow:Vector2=hits[id].impulse if hits.has(id) and hits[id].tick==g.tick else Vector2.ZERO
			deaths[id]={"expires":g.tick+e.life,"previous":previous,"blow":blow}
			recent.erase(id)
			hits.erase(id)
			continue
		if not e.has("damage"): continue
		var force:=clampf(.49+e.damage*.024,.56,1.48)
		if e.weapon in [4,10]: force*=1.2
		if e.weapon in [1,8]: force*=.86
		var d:=(Vector2(e.incoming)*Vector2(32,24)).normalized()
		if d==Vector2.ZERO: d=Vector2.DOWN
		var impulse:=d*force
		if hits.has(id) and hits[id].tick==g.tick:
			impulse=(hits[id].impulse+impulse).limit_length(1.65)
		hits[id]={"tick":g.tick,"impulse":impulse,"weapon":e.weapon}

# Signed world-space torso angle, vertical compression, neck lag, hip travel.
# A small counter-motion absorbs the hit before returning to the base pose.
static func recoil(role:int,age:float,impulse:Vector2)->Vector4:
	var t:float=age/SPAN[role]
	if t<0. or t>=1.: return Vector4.ZERO
	var shock:=Pose.pulse(t,.155,.69)
	var settle:=Pose.pulse(t-.26,.37,.74)
	var turn:=shock-.24*settle
	var bend:=Pose.pulse(t-.035,.235,.92)
	var strength:float=clampf(impulse.length(),.42,1.65)*WEIGHT[role]
	var dir:=impulse.normalized()
	var tilt:=dir.x*.112
	# Foreshortened hit: twist a shoulder, compress towards the viewer.
	if absf(dir.x)<.28: tilt+=.042*dir.y
	var dip:=bend*(2.45+dir.y*3.2)-.4*settle
	var neck:=tilt*(.58*shock-.98*Pose.pulse(t-.09,.26,.75))
	return Vector4(tilt*turn,dip,neck,dir.x*(2.75*turn+.86*bend))*strength

func response(v,p)->Vector4:
	if not p.flash: return Vector4.ZERO
	var age:float=v.g.tick+1-p.flash+v.elapsed/v.Sim.STEP
	if age>=3. or age<0.: return Vector4.ZERO
	var role:int=12 if p.kind==v.WORKER else p.variant
	var entry:Dictionary=hits.get(p.id,{})
	var push:Vector2=entry.impulse if entry and entry.tick==p.flash-1 else -Vector2(p.facing).normalized()*.74
	return recoil(role,age,push)

func fall(v,e,progress:float):
	var id:int=e.get("unit_id",-1)
	var data:Dictionary=deaths.get(id,{})
	var previous:Array=data.get("previous",[])
	var point:Vector2=v.loc(e.pos) if not previous else previous[1]
	if not v.FIELD.grow(190.*v.zoom).has_point(v.display_origin+point*v.zoom): return
	var impulse:Vector2=data.get("blow",Vector2.ZERO)
	if impulse.is_zero_approx(): impulse=-Vector2(e.facing).normalized()*.85
	var mirror:=-1. if e.facing.x<0 or (not e.facing.x and impulse.x>0.) else 1.
	var army:=int(e.red!=v.g.rules.clan)
	var mesh:Array=previous[2] if previous else []
	if e.kind>=v.GUARD and e.variant==v.Sim.Corps.AIR:
		Fall.airship(v,point,-1. if e.facing.x<0 else 1.,army,impulse,progress,id,mesh)
		return
	var role:int=11 if e.kind==v.WORKER else e.variant
	Fall.ground(v,point,mirror,army,role,e.facing,impulse,progress,mesh)
