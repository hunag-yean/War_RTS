extends RefCounted
## Row tables are shared by field, portraits and the recruit screen.
const ELITE=preload("res://art/elite29.png")
const RANKS=preload("res://art/ranks29.png")
const FANG=preload("res://art/fang29.png")
const SPELL=preload("res://art/mystic29.png")
const TOWNS=[preload("res://art/bluebuild29.png"),preload("res://art/clanbuild29.png")]
const SETS=[[0,0,0,0,0,2,2,3,3,3,3,0],[1,1,1,1,2,2,2,3,3,3,3,1]]
const ROW=[[0,1,2,3,4,0,1,0,1,2,3,0],[1,2,3,4,2,3,4,0,1,2,3,0]]
const HEIGHT=[77,68,79,91,78,72,73,96,78,83,106,58]
const BLD=[2,6,7,8,9,10,11,7,7,12,13]
static var spells:Texture2D
static func sheet(index:int)->Texture2D:
	if index==3: return ELITE
	if index!=2: return FANG if index else RANKS
	if spells==null:
		# Remove the faint paper matte on the casters before generating mipmaps.
		var img:=SPELL.get_image()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		var bytes:=img.get_data()
		for i in range(3,img.get_width()*img.get_height()*4,4):
			bytes[i]=clampi((bytes[i]-92)*8/5,0,255)
		img=Image.create_from_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,bytes)
		img.fix_alpha_edges()
		img.generate_mipmaps()
		spells=ImageTexture.create_from_image(img)
	return spells

static func region(f:int,i:int,col:int)->Rect2:
	var index:int=SETS[f][i]
	var y:Array=[[0,251,498,751,1003,1254],[0,251,502,751,1003,1254],[0,251,502,734,984,1254],[0,248,506,750,998,1254]][index]
	var row:int=ROW[f][i]
	var x:Array=[0,251,497 if index==1 else 502,752,1003,1254]
	return Rect2(x[col]+2,y[row]+2,x[col+1]-x[col]-4,y[row+1]-y[row]-4)

static func portrait(v,clan:bool,i:int,r:Rect2):
	var f:=int(clan)
	var src:=region(f,i,1)
	if i not in [3,4,7,10]: src=Rect2(src.position+Vector2(37,0),Vector2(177,176))
	v.draw_texture_rect_region(sheet(SETS[f][i]),r,src)

static func unit(v,p,at:Vector2,tint:Color):
	var f:=int(p.red!=v.g.rules.clan)
	var i:int=11 if p.kind==v.WORKER else p.variant
	var h:=posmod(roundi(Vector2(p.facing).angle()*4/PI),8)
	var col:int=[2,1,0,1,2,3,4,3][h]
	var src:=region(f,i,col)
	var t:float=v.g.tick+v.elapsed/.2
	var moving:bool=p.at!=p.prev
	var hit:float=t-p.last_strike
	var dir:=Vector2(p.facing).normalized()
	if hit<2.2:
		at+=dir*sin(hit*PI/2.2)*(-4. if i==4 else 6.)
	elif moving:
		at.y-=absf(sin(t*PI))*(3. if i==3 else 1.8)
	elif i!=4: at.y-=.7*sin(t*.89+p.id)
	if i==11 and p.animation>v.g.tick:
		at+=dir*absf(sin(t*PI*.6))*4.
	var dim:=src.size*float(HEIGHT[i])/src.size.y
	var rect:=Rect2(at-Vector2(dim.x*.5,dim.y),dim)
	if h in [3,4,5]: rect.size.x*=-1
	if i!=11 or not v.Actions.actor(v,p,v.foot(p),tint):
		if v.gait.active(v): v.gait.draw(v,p,sheet(SETS[f][i]),rect,src,tint,SETS[f][i],ROW[f][i],col)
		else: v.surface.draw_texture_rect_region(sheet(SETS[f][i]),rect,src,tint)
	if i==11 and p.cargo and not (v.action_preview and not v.atlas and f and p.cargo_kind==v.TREE):
		goods(v,p,at,dir)
	if i==4 and p.deployed:
		for side in [-1,1]: v.surface.draw_line(at+Vector2(17*side,-18),at+Vector2(35*side,0),v.GOLD,4,true)

static func goods(v,p,at:Vector2,dir:Vector2):
	var load_at:=at+Vector2(15 if dir.x<0 else -15,-26)
	for j in 3:
		var c:=load_at+Vector2(4*j-4,-3*abs(j-1))
		var end:=c+Vector2(6,-16) if p.cargo_kind==v.TREE else c+Vector2(1,-6)
		v.surface.draw_line(c,end,Color("4b301a"),8,true)
		v.surface.draw_line(c,end,Color("935628") if p.cargo_kind==v.TREE else v.GOLD,6,true)
		v.surface.draw_circle(end,2.6,Color("ffe7aa"))

static func fallen(v,p,at:Vector2,tint:Color):
	var role:int=p.variant
	var src:=region(int(p.red!=v.g.rules.clan),role,2)
	var dim:=Vector2(60,60)
	v.surface.draw_set_transform(v.display_origin+at*v.zoom,-1.35,Vector2.ONE*v.zoom)
	v.surface.draw_texture_rect_region(ELITE,Rect2(-30,-30,dim.x,dim.y),src,tint)
	v.surface.draw_set_transform(v.display_origin,0,Vector2.ONE*v.zoom)

static func site(v,clan:bool,id:int,r:Rect2,tint:Color):
	var src:=Rect2((id%4)*313.5+1,(id/4)*313.5+1,311.5,311.5)
	if id in [7,11]: r=Rect2(r.position+Vector2(r.size.x*.13,0),r.size*Vector2(.74,1))
	v.surface.draw_texture_rect_region(TOWNS[int(clan)],r,src,tint)

static func rising(v,p,r:Rect2,tint:Color):
	var clan:bool=p.red!=v.g.rules.clan
	site(v,clan,3,r,tint)
	var phase:=smoothstep(.35,1.,p.progress)
	if phase<=0.: return
	tint.a*=phase
	if p.kind==v.FARM and p.variant: v.Sim.Industry.render(v,p.variant,r,tint,p.red)
	else: v.show_house(p.kind,r,p.red,tint)
