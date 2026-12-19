extends RefCounted
## Sample the actual structure beneath the scaffold, including each gate state.
## Rows are masonry height, scaffold height and side of the damaged roof.
const SHAPE={3:[.32,.61,1],5:[.28,.68,-1],6:[.31,.75,1],7:[.27,.63,-1],8:[.33,.6,1],
	9:[.26,.59,-1],10:[.36,.68,1],11:[.31,.71,-1],12:[.22,.71,1],13:[.22,.71,-1],15:[.35,.71,1]}

static func beam(s,a:Vector2,b:Vector2,w:float,tint:Color):
	s.draw_line(a,b,Color("30201b")*tint,w+1.5,true)
	s.draw_line(a,b,Color("885435")*tint,w,true)
	s.draw_line(a-Vector2(.5,.6),b-Vector2(.5,.6),Color("d8a560")*tint,w*.29,true)

static func site(v,id:int,clan:bool,state:int,r:Rect2,tint:Color,working:bool):
	var s=v.surface
	var wall:=id in [11,12,13]
	var table:Array=SHAPE[id]
	var texture:Texture2D
	var src:Rect2
	if wall:
		texture=v.Sim.Industry.RAMPARTS
		src=Rect2(591*(id-11)+6,443*int(clan)+13,579,396)
		var size:=Vector2(r.size.x*(1.09 if r.size.x>100 and id==11 else 1.),0)
		size.y=minf(size.x*.684,r.size.y)
		r=Rect2(r.get_center().x-size.x*.5,r.end.y-size.y,size.x,size.y)
	else:
		var tile:int=14 if id==15 else v.Ranks.BLD[id]
		src=Rect2((tile%4)*313.5+1,(tile/4)*313.5+1,311.5,311.5)
		texture=v.Ranks.TOWNS[int(clan)]
	var pitch:=r.size.x/145.
	var accent:=Color("b63923" if clan else "2b59a2")*tint
	var level:float=table[state] if state<2 else (1. if state==2 else (.81 if state==3 else .24))
	var flank:float=table[2]*(-1. if clan else 1.)
	var at:=r.position+Vector2(0,(1.-level)*r.size.y)
	if state<2 or state==4:
		var rubble:Rect2=v.Frontier.CUTS[int(clan)][id%3][4 if state==4 else 0]
		var h:=r.size.y*(.42 if state==4 else .36)
		s.draw_texture_rect_region(v.Frontier.SHEETS[int(clan)],Rect2(r.position.x,r.end.y-h,r.size.x,h),rubble,tint)
	if state in [3,4]:
		# A broken stepped edge cuts through the tower, wall or workshop itself.
		var pts:=PackedVector2Array([Vector2(0,1)])
		for j in 13:
			var x:=j/12.
			var y:=1.-level+sin(j*7.7+id)*.082
			y+=smoothstep(.22,.72,x if flank>0 else 1.-x)*(.28 if state==3 else .10)
			pts.append(Vector2(x,clampf(y,.04,.96)))
		pts.append(Vector2(1,1))
		var uv:=PackedVector2Array()
		for j in pts.size():
			uv.append((src.position+pts[j]*src.size)/texture.get_size())
			pts[j]=r.position+pts[j]*r.size
		s.draw_polygon(pts,[tint*Color("bca8a0" if state==3 else "776357")],uv,texture)
		if state==4:
			for n in 3:
				var root:=r.position+r.size*Vector2(.22+.22*n,.84+.04*sin(n))
				beam(s,root,root+Vector2(19.*flank,-9.-7*sin(id+n))*pitch,4*pitch,tint)
	else:
		var slice:=Vector2(0,1.-level)
		s.draw_texture_rect_region(texture,Rect2(at,r.end-at),Rect2(src.position+src.size*slice,src.size*(Vector2.ONE-slice)),tint)
	if state<2:
		var y:=at.y-4*pitch
		var x:=r.position.x+r.size.x*.16
		var end:=r.position.x+r.size.x*.84
		var base:=r.end.y-r.size.y*.14
		var n:=2 if wall or id in [6,7,8] else 3
		for j in n+1:
			var a:=lerpf(x,end,float(j)/n)
			beam(s,Vector2(a,base),Vector2(a,y-(9 if clan else 5)*pitch),4*pitch,tint)
			if j<n: beam(s,Vector2(a,base),Vector2(a+(end-x)/n,y),2.5*pitch,tint)
		beam(s,Vector2(x-5*pitch,y),Vector2(end+5*pitch,y),5*pitch,tint)
		var flag:=Vector2(x if flank<0 else end,y)
		s.draw_colored_polygon([flag,flag+Vector2(-13,0)*pitch,flag+Vector2(-7,18)*pitch],accent)
		if working and v.enhanced:
			for j in 4:
				var f:=fposmod(v.g.tick*.24+v.elapsed*1.2+.25*j,1.)
				s.draw_circle(at+Vector2(lerpf(x,end,.23*j)-at.x,-f*18),3.+3*f,Color(.84,.72,.53,.36*(1-f)))
	if id in [7,8] and state in [2,3]:
		var hub:=r.get_center()
		var tip:=hub+Vector2(23,10)*pitch
		if id==8:
			s.draw_line(hub,tip,Color("242121")*tint,14*pitch,true)
			s.draw_line(hub,tip,Color("685e54")*tint,9*pitch,true)
			s.draw_circle(tip,7*pitch,Color("b1844b")*tint)
			s.draw_circle(tip,4*pitch,Color("221918")*tint)
		else:
			s.draw_arc(hub,14*pitch,-1.,1.7,16,Color("d8b479")*tint,3*pitch,true)
			beam(s,hub,tip,1.5*pitch,tint)
