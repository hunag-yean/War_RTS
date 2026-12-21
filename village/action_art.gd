extends RefCounted
const Motion=preload("res://motion.gd")
## Hand-positioned boot pivots for the three lateral sheets. Reuse the exact
## simulation clock for impacts, work cycles, pause, fast-forward and replay.
const GUARD=preload("res://art/guard294.png")
const AXE=preload("res://art/red294.png")
const LABOUR=preload("res://art/worker294.png")
const FARM=preload("res://art/build294.png")
const PIVOTS=[
	[167,162,164,161,166,147,125,122,160,149,127,143,159,173,130,134],
	[157,158,160,162,146,155,132,123,171,147,137,118,163,150,119,135],
	[170,168,174,158,172,159,133,118,162,159,128,111,154,152,126,109]
]
const BASE=[[290,604,912,1212],[298,613,911,1216],[294,608,917,1221]]
const SCALE=[.324,.303,.224]
const ROW=[[1,311,626,942,1253],[1,310,632,944,1253],[1,310,620,924,1253]]

static func region(who:int,row:int,col:int)->Rect2:
	var y:int=ROW[who][row]
	var src:=Rect2(314*col+1,y,311,ROW[who][row+1]-y-1)
	if who==0 and row==1 and col==2: src.size.x+=10
	if who==0 and row==1 and col==3:
		src.position.x+=11
		src.size.x-=11
	return src

static func draw_pose(canvas,who:int,frame:int,left:bool,foot:Vector2,tint:Color,v=null,p=null,falling:=false):
	var row:=frame/4
	var col:=frame%4
	var src:=region(who,row,col)
	var pivot:=Vector2(314*col+PIVOTS[who][frame],BASE[who][row])-src.position
	if left: pivot.x=src.size.x-pivot.x
	var rect:=Rect2(foot-pivot*SCALE[who],src.size*SCALE[who])
	if left: rect.size.x*=-1
	var sheet:Texture2D=[GUARD,AXE,LABOUR][who]
	if v and v.gait.active(v): v.gait.draw(v,p,sheet,rect,src,tint,15+who,row,col,foot if falling else null)
	else: canvas.draw_texture_rect_region(sheet,rect,src,tint)

static func lateral(p)->bool:
	return absi(p.facing.x)>absi(p.facing.y)

static func contact(v,p)->float:
	if not v.action_preview or not v.royal_style or v.atlas or p.kind<v.GUARD or not lateral(p) or p.at!=p.prev: return 0.
	var age:float=v.g.tick+v.elapsed/v.Sim.STEP-p.last_strike
	if p.variant:
		if not v.gait.active(v) or not p.variant in [2,3,7,9,10]: return 0.
		var end:=maxf(2.,p.wait-p.last_strike)
		if age>end+1.: return 0.
		var start:int=v.gait.in_melee.get(p.id,p.last_strike)
		var distance:float=[0.,0.,13.,32.,0.,0.,0.,33.,0.,21.,33.][p.variant]
		return -signi(p.facing.x)*distance*smoothstep(0.,.77,v.g.tick+v.elapsed/v.Sim.STEP-start)*(1.-smoothstep(end,end+1.,age))
	if age>7.: return 0.
	# At melee distance the two logical cells are narrower than the two sprites.
	var settle:=1.
	if v.gait.active(v):
		var first:int=v.gait.in_melee.get(p.id,p.last_strike)
		settle=smoothstep(0.,.64,v.g.tick+v.elapsed/v.Sim.STEP-first)
	# Leave room for a visible blade between the two breastplates.
	var reach:=22. if v.gait.active(v) and v.gait.in_melee.has(p.id) else 14.
	return -signi(p.facing.x)*reach*settle*(1.-smoothstep(5.9,7.,age))

static func combat_frame(p,t:float,enemy:bool)->int:
	var age:float=t-p.last_strike
	var prep:float=p.wait-t
	var swing:=8 if enemy and p.last_strike%12<6 else 4
	if not enemy and age>=.6 and p.flash>t: return 10
	if age>=0. and age<1.3: return swing+2 if age<.57 else swing+3
	if p.flash>t: return 12 if enemy else 10
	if age>2. and age<7. and prep>0. and prep<=1.85:
		var next:=8 if enemy and p.wait%12<6 else 4
		return next+int(prep<.95)
	if age>6.9: return -1
	if not enemy: return 9 if age<2.1 else 8
	return 9 if age<3.7 else 8

static func chips(v,b:Vector2,dir:int,t:float,metal:bool):
	if not v.enhanced or t<0 or t>=1.: return
	for i in 5:
		var offset:=Vector2(dir*(24.-t*(6+4*i)),(-8 if metal else -19)-sin(t*PI)*(6+i*2)+t*6)
		var a:=b+offset
		var color:=Color("f9d45a") if metal else Color("e6ad65")
		v.surface.draw_line(a,a+Vector2(2+i%3,i-2),Color(color,1.-t),2.,true)

static func actor(v,p,at:Vector2,tint:Color)->bool:
	if not v.action_preview or v.atlas: return false
	if Motion.extra(v,p,at,tint): return true
	if p.variant: return false
	if not lateral(p) and not (p.kind==v.WORKER and p.work and p.facing.x): return false
	var enemy:bool=p.red!=v.g.rules.clan
	var worker:bool=p.kind==v.WORKER
	if worker and enemy: return false
	var t:float=v.g.tick+v.elapsed/v.Sim.STEP
	var left:bool=p.facing.x<0
	var who:=2 if worker else int(enemy)
	var frame:=-1
	if p.at!=p.prev:
		frame=posmod(floori(2.*t)+p.id*2,4)
	elif worker and p.work>0 and p.task in ["build","gather"]:
		var phase:=preload("res://joint_motion.gd").work_phase(v,p)
		var row:=3 if p.task=="build" else (2 if p.cargo_kind==v.MINE else 1)
		# Hold the raised tool briefly, then accelerate through contact.
		var beats:=[.21,.47,.62] if row!=2 else [.18,.39,.68]
		frame=row*4+int(phase>=beats[0])+int(phase>=beats[1])+int(phase>=beats[2])
		chips(v,at,-1 if left else 1,(phase-(.75 if row==2 else .53))*4.,row==2)
	elif not worker: frame=combat_frame(p,t,enemy)
	if frame<0: return false
	draw_pose(v.surface,who,frame,left,at,tint,v,p)
	return true

static func falling(v,e,at:Vector2,t:float,tint:Color)->bool:
	if not v.action_preview or not v.royal_style or v.atlas: return false
	if e.kind==v.WORKER or e.variant:
		Motion.fallen(v,e,at,t,tint)
		return true
	var left:bool=e.facing.x<0
	draw_pose(v.surface,int(e.red!=v.g.rules.clan),12+mini(3,int(t*5.5)),left,at+Vector2(16 if left else -16,0),tint,v,e,true)
	return true

static func cottage(v,stage:int,r:Rect2,tint:Color):
	var src:=Rect2(512*(stage%3)+4,512*(stage/3)+4,504,494)
	v.surface.draw_texture_rect_region(FARM,r,src,tint)

static func worksite(v,p,r:Rect2,tint:Color):
	var index:=int(p.progress>=.29)+int(p.progress>=.66)
	if p.kind==v.FARM and p.red==v.g.rules.clan: cottage(v,index,r,tint)
	else: Motion.site(v,p.kind,p.red!=v.g.rules.clan,index,r,tint)
	if not v.enhanced or v.atlas: return
	for i in 4:
		var phase:=fposmod(p.progress*9.+i*.22,1.)
		var a:=r.end-Vector2(r.size.x*(.28+i*.18),10.+phase*20.)
		v.surface.draw_circle(a,2+phase*6,Color(.92,.82,.58,.21*(1-phase)))

static func leaves(v,p,at:Vector2):
	if not v.action_preview or not v.enhanced or v.atlas or v.zoom<.6 or p.id%3!=0: return
	var t:=fposmod(v.g.tick*.2+v.elapsed+p.id*.377,6.)/6.
	var a:=at+Vector2(28.*sin(p.id)+18.*t+6.*sin(t*14.),-87.+81.*t)
	var hue:=Color("bdcf57") if v.g.rules.biome!=3 else Color("dcecff")
	v.surface.draw_line(a,a+Vector2(3.*cos(t*16),2.),Color(hue,.85*sin(t*PI)),1.8,true)
