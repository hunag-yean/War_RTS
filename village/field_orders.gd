extends RefCounted
## Relative to the direction of travel. Positive depth always trails the vanguard.
const NAMES=["方陣","橫列","楔形","縱隊","分散"]
const TIPS=["前排掩護遠程","展開正面","騎兵居前","狹道行軍","拉開間距"]
const LEASH=[-1,0,3,6,12]
var together:=true
var cooperate:=false
var relieved:={}
const BACK=[1,4,5,6,8]
# Only local, visible threats can interrupt automatic orders. A direct move,
# attack, hold, or relief column keeps priority over the formation.
func support(g,p)->bool:
	if not cooperate or p.kind!=g.GUARD or p.banner or p.task not in ["idle","advance","escort","patrol"] or p.stance==2 or p.leash==0: return false
	var rear:bool=p.variant in BACK
	if not rear and p.variant not in [0,2,9]: return false
	var radius:=5
	var nearest=null
	var dist:=radius+1
	for enemy in g.nearby(p,radius,true):
		if not enemy.red or enemy.kind!=g.RAIDER or enemy.hp<=0: continue
		var gap:int=enemy.near(p.at)
		if gap<dist and g.seen(enemy):
			nearest=enemy
			dist=gap
	if not nearest or dist==1 and not rear: return false
	var ally=null
	var best:=7
	for other in g.nearby(p,6,false):
		if other.red or other==p or other.kind!=g.GUARD or other.hp<=0 or other.banner: continue
		if (other.variant in BACK)==rear or other.near(p.at)>6: continue
		var risk:int=nearest.near(other.at)
		if risk<best:
			ally=other
			best=risk
	if not ally: return false
	if rear:
		var space:=5 if p.variant in [4,5] else 4
		if dist>=space or (best<dist and dist>=3 and p.variant!=5): return false
	elif best>2 or dist<=g.Corps.REACH[p.variant] or p.leash>0 and dist>p.leash: return false
	var cell:Vector2i=p.at
	var score:=-1000
	var pressure:=0
	var dangers:=[]
	if rear:
		for foe in g.nearby(p,5,true):
			if foe.red and foe.kind==g.RAIDER and foe.near(p.at)<=5 and g.seen(foe):
				dangers.append(foe)
				pressure+=[60,25,9,4,1,0][foe.near(p.at)]
	for c in g.graph.edges.get(p.at,[]):
		if g.crossings.has(p.at+c) or (g.detour(p) and not g.dry_graph.open(c)): continue
		var screen=g.forces.get(g.occupied.get(c,0))
		if screen and (not rear or dist!=1 or screen.red or screen.banner or screen.kind!=g.GUARD or screen.variant not in [0,2,9] or screen.task!="idle" or screen.stance==2 or screen.leash==0 or screen.prev!=screen.at or relieved.has(screen.id)): continue
		var gap:int=nearest.near(c)
		if (rear and gap<dist) or (not rear and gap>=dist): continue
		if rear and gap==dist and dist>1: continue
		# Do not keep kiting away from the rest of the squad.
		if ally.near(c)>6 or (p.task=="escort" and c.distance_squared_to(p.home)>36): continue
		var value:int=-ally.near(c)+gap*8 if rear else -ally.near(c)
		if rear:
			var risk:=0
			for foe in dangers: risk+=[60,25,9,4,1,0][mini(5,foe.near(c))]
			if risk>=pressure: continue
			value-=risk
		if value>score:
			score=value
			cell=c
	if cell==p.at or rear and dist>1 and score<=-25: return false
	var replacement=g.forces.get(g.occupied.get(cell,0))
	var old:Vector2i=p.at
	p.deployed=0
	g.stride_to(p,cell)
	if replacement:
		replacement.prev=cell
		replacement.at=old
		replacement.area.position=old
		replacement.facing=old-cell
		g.occupied[old]=replacement.id
		relieved[replacement.id]=true
	return true

const POWER_DURATION:=40
const POWER_COOLDOWN:=225
const POWERS=[["盾陣","齊射"],["戰吼","破城"]]

# Rebuild on input as well as draw. A selection may have changed since the last frame.
class SkillGroup:
	var ready:Array=[]
	var total:=0
	var active:=[0,0]
	var soonest:=POWER_COOLDOWN

func skill_group(g,ids:Array)->SkillGroup:
	if ids.is_empty(): return null
	var group:=SkillGroup.new()
	var role:=-1
	var seen:={}
	for id in ids:
		if seen.has(id): continue
		var p=g.forces.get(id)
		if not can_use(g,p,0) or (role!=-1 and p.variant!=role): return null
		role=p.variant
		seen[id]=true
		group.total+=1
		var cooldown:=remaining(g,p)
		group.soonest=mini(group.soonest,cooldown)
		if cooldown==0:
			group.ready.append(p)
		else:
			var slot:=active_slot(g,p)
			if slot>=0: group.active[slot]+=1
	return group

func can_use(g,p,slot:int)->bool:
	if not p or p.kind!=g.GUARD or p.red or p.banner or p.hp<=0 or g.forces.get(p.id)!=p: return false
	return slot==0 or (slot==1 and (g.rules.clan or p.variant in [1,6,8]))

func remaining(g,p)->int:
	return maxi(0,POWER_COOLDOWN-(g.tick-p.skill_tick)) if p.skill_tick>=0 else 0

func active_slot(g,p)->int:
	if p.skill_tick<0 or g.tick-p.skill_tick>=POWER_DURATION: return -1
	return p.skill_slot if can_use(g,p,p.skill_slot) else -1

func siege_bonus(p)->int:
	return 45 if p.variant in [4,10] else 25

func benefit(g,p,slot:int)->String:
	if g.rules.clan: return "自身攻擊 +8" if slot==0 else "對建築 +%d"%siege_bonus(p)
	return "自身減傷 8" if slot==0 else "自身攻擊 +12"

# Only the caster trades their formation bonus for the temporary skill.
func cover_value(g,p)->int:
	if p.banner or p.kind<g.GUARD or p.red!=g.rules.clan or p.variant not in [1,5,6,8]: return 0
	if active_slot(g,p)>=0: return 0
	for ally in g.nearby(p,2,p.red):
		if ally.kind>=g.GUARD and ally.red==p.red and not ally.banner and ally.hp>0 and ally.variant==0 and ally.near(p.at)<=2: return 3
	return 0

func formation_bonus(g,p,foe)->int:
	if p.kind<g.GUARD or p.banner or active_slot(g,p)>=0: return 0
	if p.red==g.rules.clan:
		return 6 if p.variant==8 and cover_value(g,p)>0 else 0
	if p.variant!=3 or foe.kind<g.GUARD or foe.variant==2: return 0
	# A flanking rider needs a second attacker on a different side of the target.
	var approach:Vector2i=p.at-foe.at
	for ally in g.nearby(p,3,p.red):
		if ally==p or ally.red!=p.red or ally.kind<g.GUARD or ally.hp<=0 or ally.banner: continue
		if foe.near(ally.at)<=1 and Vector2(approach).dot(Vector2(ally.at-foe.at))<=0: return 12
	return 0

func power_bonus(g,p,target)->int:
	match active_slot(g,p):
		0: return 8 if g.rules.clan else 0
		1:
			if not g.rules.clan: return 12
			if target.kind<=g.BARRACKS: return siege_bonus(p)
	return 0

static func rank_of(role:int,shape:int)->int:
	if shape==2 and role in [3,7]: return -1
	return [0,2,0,1,4,3,3,1,2,0,0,2][role]

static func position(index:int,n:int,shape:int)->Vector2i:
	var cols:=ceili(sqrt(n*1.5))
	var pitch:=4 if shape==4 else 2
	if shape==1: cols=mini(n,18)
	if shape==3: cols=1 if n<=12 else (2 if n<=32 else 3)
	var row:=floori(float(index)/cols)
	if shape==2:
		# Fill from the tip outward. Wrap large wedges into successive chevrons.
		var wing:=index%13
		var depth:=ceili(wing*.5)
		return Vector2i((1 if wing%2 else -1)*depth*2,depth+8*(index/13))
	var width:=mini(cols,n-row*cols)
	return Vector2i(roundi((index%cols-(width-1)*.5)*pitch),row*pitch)

static func slots(troops:Array,cell:Vector2i,shape:int)->Array:
	var result:=[]
	if not troops: return result
	var middle:=Vector2.ZERO
	for p in troops: middle+=Vector2(p.at)
	var diff:=Vector2(cell)-middle/float(troops.size())
	var forward:=Vector2i(signi(roundi(diff.x)),0) if absf(diff.x)>absf(diff.y) else Vector2i(0,1 if diff.y>=0 else -1)
	var right:=Vector2i(-forward.y,forward.x)
	troops.sort_custom(func(a,b):
		var ra:=rank_of(a.variant,shape)
		var rb:=rank_of(b.variant,shape)
		if ra!=rb: return ra<rb
		var delta:Vector2i=a.at-b.at
		var side:=delta.x*right.x+delta.y*right.y
		return side<0 if side else a.id<b.id)
	var last:=position(troops.size()-1,troops.size(),shape).y
	for i in troops.size():
		var local:=position(i,troops.size(),shape)
		result.append(cell+right*local.x-forward*(local.y-last/2))
	return result

func pace(troops:Array)->int:
	if not together or troops.size()<2: return 0
	if troops.any(func(p):return p.variant==4): return 2
	if troops.all(func(p):return p.variant in [3,7]): return 0
	return 1

func protect(g,ids:Array,mark,include_workers:=false)->int:
	if not mark or mark.red or mark.banner or not g.forces.has(mark.id): return 0
	var count:=0
	for id in ids:
		var p=g.forces.get(id)
		if not p or p.red or p.banner or p==mark: continue
		if p.kind!=g.GUARD and not (include_workers and p.kind==g.WORKER): continue
		p.stop()
		p.task="escort"
		p.escort=mark.id
		p.home=mark.area.get_center()
		count+=1
	return count

func cover(g,p):
	var mark=g.forces.get(p.escort)
	if not mark or mark.red:
		p.stop()
		return null
	var distance:int=mark.near(p.at)
	p.home=mark.area.get_center()
	if p.kind==g.WORKER:
		if distance>2: g.approach(p,mark)
		return null
	var leash:int=4 if p.leash<0 else p.leash
	var reach:int=g.Corps.REACH[p.variant]
	if distance<=maxi(4,leash+2):
		var best=null
		var nearest:=999
		for enemy in g.forces.values():
			if not enemy.red or enemy.kind!=g.RAIDER or not g.can_hit(p,enemy): continue
			var gap:int=enemy.near(p.at)
			if gap>=nearest or (gap>reach and mark.near(enemy.at)>leash) or not g.seen(enemy): continue
			nearest=gap
			best=enemy
		if best: return best
	var spacing:=3 if p.variant in [1,4,5,6,8] else 2
	if distance>spacing: g.approach(p,mark)
	return null

func capture(g)->Dictionary:
	var units:={}
	var skills:={}
	for p in g.forces.values():
		if remaining(g,p)>0: skills[p.id]=Vector2i(p.skill_slot,p.skill_tick)
		if p.escort or p.leash!=-1 or p.pace: units[p.id]=Vector3i(p.escort,p.leash,p.pace)
	return {"units":units,"cooperate":cooperate,"sync":together,"skills":skills}

func restore(g,data)->bool:
	if not data is Dictionary or not data.get("units",{}) is Dictionary or not data.get("sync",true) is bool: return false
	if g.formations<0 or g.formations>=NAMES.size(): return false
	if not data.get("alternate",false) is bool: return false
	# Older global orders have no identifiable owner. Do not copy them to the roster.
	var skills=data.get("skills",{})
	if not skills is Dictionary or skills.size()>g.forces.size(): return false
	for id in skills:
		var entry=skills[id]
		if not id is int or not entry is Vector2i or entry.y<0 or entry.y>g.tick: return false
		var caster=g.forces.get(id)
		if not can_use(g,caster,entry.x): return false
		caster.skill_slot=entry.x
		caster.skill_tick=entry.y
	if not data.get("cooperate",false) is bool: return false
	cooperate=data.get("cooperate",false)
	together=data.get("sync",true)
	for id in data.get("units",{}):
		var info=data.units[id]
		if not g.forces.has(id) or not info is Vector3i or info.y not in LEASH or info.z not in [0,1,2]: return false
		var p=g.forces[id]
		p.escort=info.x
		p.leash=info.y
		p.pace=info.z
	return true

func menu(v):
	var g=v.g
	var ids:Array=v.filtered(g.GUARD)
	v.panel(Rect2(204,80,872,602))
	v.text(Vector2(204,131),"部隊戰術　·　%d 名"%ids.size(),25,v.GOLD,872)
	for i in 5:
		var r:=Rect2(237+i*163,161,153,151)
		v.button(r,"","shape"+str(i),"",i==g.formations)
		for j in 9:
			var p:=position(j,9,i)
			var sc:=4 if i==3 else 6
			var offset:=Vector2(p.x,p.y-position(8,9,i).y*.5)*sc
			v.draw_circle(r.get_center()+offset-Vector2(0,26),3.7,v.GOLD if j<4 else v.MINT)
		v.text(r.position+Vector2(0,106),NAMES[i],18,v.CREAM,153)
		v.text(r.position+Vector2(0,131),TIPS[i],14,v.MUTED,153)
	v.text(Vector2(240,354),"追擊距離",17,v.GOLD)
	var lead=g.forces.get(ids[0]) if ids else null
	for i in LEASH.size():
		v.button(Rect2(348+i*142,324,134,44),["依姿態","不追擊","3 格","6 格","12 格"][i],"chase_"+str(i),"",lead and lead.leash==LEASH[i])
	v.button(Rect2(236,386,351,48),"同步行軍　"+("依最慢兵種" if together else "各自移動"),"sync","",together)
	v.button(Rect2(599,386,444,48),"混編協同　"+("前排攔截、後排讓位" if cooperate else "已關閉"),"cooperate","",cooperate)
	v.text(Vector2(204,470),"護衛後點選友軍或建築。撤退會中斷戰鬥，向指定位置重新集結。",16,v.CREAM,872)
	for i in 3:
		v.button(Rect2(236+i*272,493,263,49),["護衛目標","撤退至指定點","原地整隊"][i],["escort","retreat","regroup"][i])
	var clan:=int(g.rules.clan)
	var detail:="距盾衛 2 格內，後排減傷 3、弩兵攻擊 +6。" if not clan else "狼騎與近戰夾擊 +12，長槍免疫。巨獸對建築三倍傷害。"
	v.text(Vector2(204,586),detail,16,v.CREAM,872)
	v.button(Rect2(540,613,200,44),"返回 Esc","close")

func control(v,key:String):
	var ids:Array=v.filtered(v.GUARD)
	var g=v.g
	if key=="cooperate": cooperate=not cooperate
	elif key=="sync": together=not together
	elif key.begins_with("shape"):
		g.formations=int(key.right(1))
	elif key.begins_with("chase_"):
		for id in ids: g.forces[id].leash=LEASH[int(key.right(1))]
	else:
		v.cancel()
		if not ids: return
		if key in ["retreat","escort"]: v.action=key
		elif key=="regroup":
			var center:=Vector2.ZERO
			for id in ids: center+=Vector2(g.forces[id].at)
			v.give_order(ids,Vector2i((center/ids.size()).round()))
