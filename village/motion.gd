extends RefCounted
## Five distinct lateral poses per company. Caps are measured across the
## individual rows instead of slicing through the raised weapons.
const STRIKES=[preload("res://art/blueStrike.png"),preload("res://art/redStrike.png"),
	preload("res://art/mageStrike.png"),preload("res://art/eliteStrike.png")]
const CUTS=[[0,250,500,707,993,1254],[0,250,500,751,974,1254],
	[0,251,500,749,983,1254],[0,267,500,771,1015,1254]]

static func strike(page:int,row:int,col:int)->Rect2:
	var x:=[0,250,500,750,1000,1254]
	if page==0 and row==2: x=[0,250,491,750,1000,1254]
	if page==1 and row==3: x=[0,235,476,753,1000,1254]
	if page==1 and row==4 or page==3 and row==3: x=[0,250,494,758,1002,1254]
	var y:Array=CUTS[page]
	return Rect2(x[col]+2,y[row]+3,x[col+1]-x[col]-4,y[row+1]-y[row]-6)

const SHEETS=[preload("res://art/blueMoves.png"),preload("res://art/redMoves.png"),
	preload("res://art/mageMoves.png"),preload("res://art/eliteMoves.png"),
	preload("res://art/turns.png"),preload("res://art/tradeMoves.png"),preload("res://art/siteMoves.png")]
const Y=[[1,254,495,731,1000,1238],[1,243,501,734,967,1246],[1,246,487,716,953,1226],
	[1,266,502,748,989,1225],[1,265,527,758,1034,1253],[1,303,524,806,1021,1253],[1,253,495,746,979,1253]]
const X=[[1,251,502,749,998,1253],[1,247,480,712,985,1253],[1,251,482,703,973,1253],
	[1,252,499,712,992,1253],[1,255,505,754,1004,1253],[1,251,501,751,1001,1253],[1,251,501,748,993,1253]]
const BASE=[[246,490,726,989,1218],[236,492,726,957,1230],[236,477,703,940,1205],
	[249,491,733,970,1198],[259,520,751,1018,1237],[277,500,787,1003,1241],[248,486,737,957,1226]]
const BODY=[[215,218,200,220,177],[209,219,200,218,226],[213,218,172,190,231],
	[215,210,206,200,139],[250,247,218,249,212],[223,218,217,216,217]]
const STAND=[.48,.48,.45,.37,.5]

static func source(page:int,row:int,col:int)->Rect2:
	var x:Array=X[page]
	if page==0 and row==2: x=[1,260,495,692,1028,1253]
	if page==0 and row==3: x=[1,236,486,708,994,1253]
	if page==1 and row<2: x=[1,254,502,724,1014,1253]
	if page==3 and row==0: x=[1,252,506,744,1020,1253]
	var r:=Rect2(x[col]+1,Y[page][row]+1,x[col+1]-x[col]-2,Y[page][row+1]-Y[page][row]-2)
	if page==0 and row==3 and col!=2: r.position.y+=15; r.size.y-=15
	if page==1 and row==3 and col==4: r.position.y+=105; r.size.y-=105
	if page==1 and row==4 and col==4: r.position.y+=94; r.size.y-=94
	return r

static func pose(canvas,page:int,row:int,col:int,at:Vector2,height:float,left:bool,tint:Color,v=null,p=null,falling:=false):
	var src:=source(page,row,col)
	var scale:=height/float(BODY[page][row])
	var base:=float(BASE[page][row])-src.position.y
	var x:=.5 if page>=4 else float(STAND[col])
	if page==2 and row==2 or page==0 and row==4: x=.5
	if left: x=1.-x
	var dest:=Rect2(at-Vector2(x*src.size.x,base)*scale,src.size*scale)
	if left: dest.size.x*=-1
	if v and v.gait.active(v): v.gait.draw(v,p,SHEETS[page],dest,src,tint,page+4,row,col,at if falling else null)
	else: canvas.draw_texture_rect_region(SHEETS[page],dest,src,tint)

static func direction_column(facing:Vector2i)->int:
	return [2,1,0,1,2,3,4,3][posmod(roundi(Vector2(facing).angle()*4/PI),8)]

static func heading(p)->int:
	return direction_column(p.facing)

static func extra(v,p,foot:Vector2,tint:Color)->bool:
	var role:int=11 if p.kind==v.WORKER else p.variant
	var clan:=int(p.red!=v.g.rules.clan)
	var t:float=v.g.tick+v.elapsed/v.Sim.STEP
	var h:=heading(p)
	var left:bool=p.facing.x<0
	var moving:bool=p.at!=p.prev
	var age:float=t-p.last_strike
	var prep:float=p.wait-t
	var row:=-1
	if role==11:
		if clan and p.cargo and p.cargo_kind==v.TREE:
			pose(v.surface,5,4,h,foot,59,left,tint,v,p)
			return true
		if p.work and p.task in ["build","gather"] and (clan or h!=2):
			var cycle:=4 if p.task=="build" else 5
			var phase:float=(posmod(p.work-1,cycle)+v.elapsed/.2)/cycle
			if phase<.85:
				if clan and h==2 and (p.cargo_kind!=v.MINE or p.task=="build"):
					pose(v.surface,1,0,2+int(phase>.48),foot,59,left,tint,v,p)
				else: pose(v.surface,5,2*clan+int(phase>.48),h,foot,58,left,tint,v,p)
				v.Actions.chips(v,foot,-1 if left else 1,(phase-.48)*4.,p.cargo_kind==v.MINE)
				return true
		if not clan: return false
	if role==0:
		if h==2: return false
		if moving and posmod(floori(2*t)+p.id,4)==1: row=2 if clan else 0
		elif age<1.45 and clan: row=4
		elif age>2. and age<7. and prep>0. and prep<1.6: row=3 if clan else 1
		if row<0: return false
		pose(v.surface,4,row,h,foot,76,left,tint,v,p)
		return true
	if h!=2:
		if moving or role==11 or age<0. or age>=1.5: return false
		var page:int=v.Ranks.SETS[clan][role]
		var src:=strike(page,v.Ranks.ROW[clan][role],h)
		var size:=src.size*float(v.Ranks.HEIGHT[role])*1.1/src.size.y
		var dest:=Rect2(foot-size*Vector2(.5,.97),size)
		if left: dest.size.x*=-1.
		if v.gait.active(v): v.gait.draw(v,p,STRIKES[page],dest,src,tint,page+10,v.Ranks.ROW[clan][role],h)
		else: v.surface.draw_texture_rect_region(STRIKES[page],dest,src,tint)
		return true
	var col:=-1
	if moving: col=posmod(floori(t)+p.id,2)
	elif age>=0. and age<1.5: col=3
	elif age>2. and age<15. and prep>0 and prep<1.65: col=2
	if col<0: return false
	pose(v.surface,v.Ranks.SETS[clan][role],v.Ranks.ROW[clan][role],col,foot,v.Ranks.HEIGHT[role],left,tint,v,p)
	return true

static func fallen(v,e,at:Vector2,progress:float,tint:Color):
	var role:int=11 if e.kind==v.WORKER else e.variant
	var clan:=int(e.red!=v.g.rules.clan)
	var sign_x:float=-1 if e.facing.x>=0 else 1
	var shift:=Vector2(sign_x*smoothstep(0.,.34,progress)*12.,0)
	var col:=4 if progress>.13 else 1
	pose(v.surface,v.Ranks.SETS[clan][role],v.Ranks.ROW[clan][role],col,at+shift,v.Ranks.HEIGHT[role],sign_x>0,tint,v,e,true)

static func site(v,kind:int,clan:bool,stage:int,r:Rect2,tint:Color):
	var row:=4 if kind==v.FARM else int(clan)*2+int(kind==v.BARRACKS)
	var src:=source(6,row,stage)
	v.surface.draw_texture_rect_region(SHEETS[6],r,src,tint)
