extends RefCounted
## One ordered, untextured triangle list per repeated motif. Godot GL submits
## each antialiased polyline as three separate polygon draws. Keep the same
## samples, joins, alpha fringes and caps, then translate the entire motif.
## Never reorder graphics across sprites or reuse a pose from a previous frame.
const FEATHER:=1.25
var vertices:=PackedVector2Array()
var colors:=PackedColorArray()
var indices:=PackedInt32Array()

func quad(a:int,b:int,c:int,d:int):
	indices.append(a)
	indices.append(b)
	indices.append(c)
	indices.append(c)
	indices.append(b)
	indices.append(d)

func pair(a:Vector2,b:Vector2,ink:Color,edge:Vector2):
	var clear:=Color(ink,0.)
	vertices.append(a+edge)
	vertices.append(a)
	vertices.append(b)
	vertices.append(b-edge)
	colors.append(clear)
	colors.append(ink)
	colors.append(ink)
	colors.append(clear)

func connect_pairs():
	var j:=vertices.size()-8
	for i in range(j,j+3): quad(i,i+1,i+4,i+5)

# Match the apparent width of Godot 4.7's feathered strokes.
static func core(width:float)->float:
	var f:=clampf((width-2.*FEATHER)/(2.*FEATHER),0.,1.)
	return lerpf(width*.5,width-FEATHER*.5,f)

func arc(radius:Vector2,count:int,ink:Color,width:float,start:=0.,sweep:=TAU):
	var closed:=sweep==TAU
	var step:=sweep/(count-1)
	var w:=core(width)
	var fade:=FEATHER*minf(w,1.)
	var at:=Vector2.from_angle(start)*radius
	var prev:=(at-Vector2.from_angle(start-step)*radius).normalized()
	for i in count:
		var next:=Vector2.from_angle(start+(i+1)*step)*radius
		var dir:=(next-at).normalized()
		var end_cap:=not closed and i==count-1
		var start_cap:=not closed and i==0
		if start_cap: prev=dir
		if end_cap: dir=prev
		var normal:=(dir+prev).orthogonal().normalized()
		normal/=normal.dot(dir.orthogonal())
		var a:=at+normal*(w*.5)
		var b:=at-normal*(w*.5)
		var edge:=normal*fade
		if start_cap: pair(a-dir*fade,b-dir*fade,Color(ink,0.),edge)
		pair(a,b,ink,edge)
		if i>0 or start_cap: connect_pairs()
		if end_cap:
			pair(a+dir*fade,b+dir*fade,Color(ink,0.),edge)
			var j:=vertices.size()-8
			# Both outer cap triangles share the inside corner.
			quad(j,j+4,j+1,j+5)
			quad(j+1,j+2,j+5,j+6)
			quad(j+3,j+2,j+7,j+6)
		at=next
		prev=dir

# Keep the engine's full 64-segment filled circle for each trail sample.
func disc(pos:Vector2,radius:float,ink:Color):
	var base:=vertices.size()
	vertices.append(pos)
	colors.append(ink)
	for j in 65:
		vertices.append(pos+Vector2.from_angle(j*TAU/64.)*radius)
		colors.append(ink)
		if j:
			indices.append(base)
			indices.append(base+j)
			indices.append(base+j+1)

func draw(s:Node2D,center:Vector2,angle:=0.):
	var transform:=Transform2D(angle,center)
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),indices,transform*vertices,colors)
