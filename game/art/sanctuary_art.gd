## The stone court is cached in projected ground space. Uprights share a feet-sorted pass.
class_name SanctuaryArt
extends RefCounted

const LABELS := {
	"baku": ["rest", "Big Baku · Rest"], "portal": ["portal", "Exit · Dream Realms"],
	"codex": ["book", "Codex"], "workshop": ["card", "Card Workshop"],
	"alcove": ["bed", "Sleeping alcove"], "shop": ["bag", "Shop"],
}
const TREES := [Vector2(235,190), Vector2(1235,335), Vector2(180,562), Vector2(294,714)]
const LAMPS := [Vector2(550,382),Vector2(808,382),Vector2(495,491),Vector2(925,490),
	Vector2(891,165),Vector2(1004,165),Vector2(520,630),Vector2(930,637)]
const AMBER := "baku_glow"
const BANK_TREE := preload("res://assets/sanctuary/common_tree_1.png")
const BANK_BUSH := preload("res://assets/sanctuary/bush_common_flowers.png")
# Each orthographic bake puts the model's ground origin at the same pixel.
const PLANT_ORIGIN := Vector2(80,100)
const PLANT_FRAME := Vector2(160,160)
const BANK_PLANTS := [
	[Vector2(698,543), BANK_TREE],
	[Vector2(569,588), BANK_BUSH],
	[Vector2(860,577), BANK_BUSH],
]


static func base(id: String) -> Vector2:
	return World.STATIONS[id] + Vector2.UP * (38 if id == "portal" else 47)


static func ground(ci: CanvasItem, v: ViewProjection) -> void:
	var outline := PackedVector2Array(World.ISLAND)
	var rim := v.lin * outline
	# Subdivide the outer lip into hanging, irregular basalt facets.
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i+1) % rim.size()]
		var count := ceili(a.distance_to(b) / 42.0)
		for j in count:
			var left := a.lerp(b, float(j)/count)
			var right := a.lerp(b, float(j+1)/count)
			var seam := Vector2.DOWN * (42 + posmod(i*43+j*17,29))
			var next_seam := Vector2.DOWN * (42 + posmod(i*43+(j+1)*17,29))
			var tip := left.lerp(right, 0.62) + Vector2.DOWN * (62 + posmod(i*43+j*17,26))
			ci.draw_colored_polygon([left,right,right+next_seam,tip,left+seam], ArtPalette.c("env_cliff"))
			ci.draw_colored_polygon([left,tip,left+seam], ArtPalette.c("env_trim"))
	ci.draw_set_transform_matrix(v.ground_xform())
	ci.draw_colored_polygon(outline, ArtPalette.c("env_floor"))
	outline.append(outline[0])
	ci.draw_polyline(outline, ArtPalette.c("env_wall_top"), 8)
	# Inlaid kawung rosettes, each made from four opposing seed-shaped petals.
	for y in range(90,760,52):
		for x in range(74 + (y/52%2)*26,1360,52):
			var at := Vector2(x,y)
			if World.sanctuary_walkable(at,20):
				_rosette(ci, at, 11, ArtPalette.c("env_inlay",0.23))
	var crossing := World.BIG_BAKU + Vector2.DOWN * 107
	for path in [[crossing,World.STATIONS.codex], [crossing,World.STATIONS.workshop],
		[crossing,World.STATIONS.alcove], [World.STATIONS.workshop,World.STATIONS.shop],
		[World.STATIONS.workshop,World.PORTAL], [World.STATIONS.alcove,World.stone(0)],
		[World.stone(6),World.STATIONS.shop], [crossing,World.BIG_BAKU]]:
		var start: Vector2 = path[0]
		var end: Vector2 = path[1]
		var steps := ceili(start.distance_to(end)/28)
		var direction := start.direction_to(end)
		var normal := direction.orthogonal()*21
		for j in steps:
			var a := start.lerp(end,float(j)/steps)+direction
			var b := start.lerp(end,float(j+1)/steps)-direction
			ci.draw_colored_polygon([a-normal,b-normal,b+normal,a+normal], ArtPalette.c("env_wall_top",0.68))
	for id: String in World.STATIONS:
		var at := base(id)
		var width := 242 if id == "baku" else 162
		var dais := Rect2(at-Vector2(width/2,46),Vector2(width,95))
		ci.draw_rect(dais.grow(6), ArtPalette.c("env_grout"))
		ci.draw_rect(dais, ArtPalette.c("env_wood"))
		for y in range(7,93,9):
			ci.draw_line(dais.position+Vector2(1,y),dais.position+Vector2(width-1,y),ArtPalette.c("env_grout",0.35),1)
		ci.draw_rect(dais, ArtPalette.c(AMBER,0.7),false,2)
		for j in 3:
			ci.draw_rect(Rect2(at+Vector2(-42-j*3,48+j*6),Vector2(84+j*6,5)), ArtPalette.c("env_wall_top"))
	var court := World.BIG_BAKU + Vector2.DOWN*107
	ci.draw_arc(court,54,0,TAU,64,ArtPalette.c(AMBER,0.6),2)
	_rosette(ci,court,44,ArtPalette.c(AMBER,0.65))
	ci.draw_arc(court,48,0,TAU,64,ArtPalette.c(AMBER,0.45),1)
	ci.draw_circle(court,6,ArtPalette.c(AMBER,0.65))
	ci.draw_set_transform_matrix(v.ground_xform() * Transform2D(0,Vector2(1,World.POND_RADII.y/World.POND_RADII.x),0,World.POND))
	ci.draw_circle(Vector2.ZERO,163,ArtPalette.c("env_wall_top"))
	ci.draw_circle(Vector2.ZERO,160,ArtPalette.c("fx_water"))
	ci.draw_arc(Vector2.ZERO,151,0,TAU,80,ArtPalette.c("env_paper",0.3),2)
	ci.draw_set_transform_matrix(v.ground_xform())
	for j in 7:
		var at := World.stone(j)
		ci.draw_set_transform_matrix(v.ground_xform() * Transform2D(0,Vector2(1,0.64),0,at))
		ci.draw_circle(Vector2(0,4),30,ArtPalette.c("env_cliff"))
		ci.draw_circle(Vector2.ZERO,30,ArtPalette.c("env_wall_top"))
	ci.draw_set_transform_matrix(v.ground_xform())
	for offset in [Vector2(-90,-33),Vector2(-33,46),Vector2(59,-43),Vector2(99,28)]:
		var at: Vector2 = World.POND + offset
		ci.draw_circle(at,15,ArtPalette.c("env_leaf"))
		_flower(ci,at,4)
	for at: Vector2 in LAMPS:
		for radius in [40,29,18]:
			ci.draw_circle(at,radius,ArtPalette.c(AMBER,0.055))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _rosette(ci: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	for k in 4:
		var petal := PackedVector2Array()
		for n in 13:
			var angle := n*TAU/12
			var p := Vector2((1+cos(angle))*0.48,sin(angle)*0.22)*size
			petal.append(at+p.rotated(PI/4+k*PI/2))
		ci.draw_polyline(petal,color,1.4,true)


static func draw(canvas: WorldView, t: float) -> void:
	var v := canvas.view
	var p := canvas.world.P
	var items := []
	for id: String in World.STATIONS:
		var at := base(id)
		items.append([v.ground(at).y, _station.bind(canvas,id,v.ground(at),t)])
	for at: Vector2 in TREES:
		items.append([v.ground(at).y,_tree.bind(canvas,v.ground(at))])
	for plant in BANK_PLANTS:
		var feet := v.ground(plant[0])
		items.append([feet.y,_bank_plant.bind(canvas,feet,plant[1])])
	for at: Vector2 in LAMPS:
		items.append([v.ground(at).y,_lamp.bind(canvas,v.ground(at),t)])
	var baku := canvas._pose("baku",base("baku")+Vector2.DOWN*4,0,Vector2.LEFT,"rest",t)
	baku.s = 2.15
	items.append([baku.feet.y,canvas.art.draw.bind(canvas,baku)])
	var loom := base("workshop") + Vector2(-22,31)
	var weaver := canvas._pose("weaver",loom,0,Vector2.RIGHT,"idle",t)
	weaver.s = 1.35
	items.append([weaver.feet.y,canvas.art.draw.bind(canvas,weaver)])
	var sleeper := canvas._pose("sleeper",p.pos(),0,Vector2(p.fx,p.fy),"run" if p.velocity.length()>1 else "idle",t)
	sleeper.s = 1.45
	items.append([sleeper.feet.y,canvas.art.draw.bind(canvas,sleeper)])
	items.sort_custom(func(a,b): return a[0]<b[0])
	for item in items:
		item[1].call()
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 32:
		var tree: Vector2 = TREES[i%TREES.size()]
		var drift := fmod(t*0.15 + i*0.317,1.0)
		var at := v.ground(tree)+Vector2(sin(i*7.0)*50+drift*45+sin(t+i)*6,-90+drift*110)
		canvas.draw_line(at,at+Vector2(3,1).rotated(t+i),ArtPalette.c("env_paper",sin(drift*PI)*0.75),2,true)
	for id: String in World.STATIONS:
		var at := v.ground(World.STATIONS[id])
		WorldView.draw_exit_marker(canvas,at,LABELS[id][0],LABELS[id][1],1.1,1,at+Vector2(0,28), AMBER)


static func _bank_plant(canvas: WorldView, feet: Vector2, texture: Texture2D) -> void:
	var v := canvas.view
	var frame := ViewProjection.MODES.find(v.mode)
	var region := Rect2(Vector2(frame * PLANT_FRAME.x,0), PLANT_FRAME)
	var target := Rect2(feet - PLANT_ORIGIN * v.zoom, PLANT_FRAME * v.zoom)
	var player := v.ground(canvas.world.P.pos())
	var tint := Color.WHITE # palette-exempt: neutral multiplier preserves the baked colors.
	if player.y <= feet.y and absf(player.x - feet.x) < 35 * v.zoom and feet.y - player.y < 75 * v.zoom:
		tint.a = 0.35
	canvas.draw_texture_rect_region(texture,target,region,tint)


static func _station(ci: CanvasItem, id: String, at: Vector2, t: float) -> void:
	ci.draw_set_transform(at)
	var gold := ArtPalette.c(AMBER)
	var timber := ArtPalette.c("env_wood")
	if id == "portal":
		ci.draw_set_transform(at-Vector2(0,39),0,Vector2(0.70,1))
		ci.draw_circle(Vector2.ZERO,44,ArtPalette.c("env_trim"))
		ci.draw_arc(Vector2.ZERO,44,0,TAU,56,gold,5,true)
		for i in 3:
			var r := 12.0+i*9
			ci.draw_arc(Vector2.ZERO,r,t*0.6+i,t*0.6+i+PI*1.5,32,ArtPalette.c("baku_mane"),2,true)
		return
	var scale_factor := 1.35 if id=="baku" else (0.78 if id=="shop" else 0.93)
	ci.draw_set_transform(at,0,Vector2.ONE*scale_factor)
	# Open timber bays. The sloped lower eave carries a much steeper upper joglo roof.
	for side in [-1,1]:
		var x: int = side*72
		ci.draw_rect(Rect2(x-4,-66,8,71),timber)
		ci.draw_rect(Rect2(x-6,-4,12,8),gold.darkened(0.32))
		ci.draw_colored_polygon([Vector2(x,-65),Vector2(x-side*25,-65),Vector2(x-side*6,-30)],ArtPalette.c("env_wall"))
		ci.draw_line(Vector2(x-side*22,-64),Vector2(x-side*5,-34),gold,1.5)
	var ridge := -124 if id=="baku" else -98
	var roof := PackedVector2Array([Vector2(-93,-62),Vector2(-52,-77),Vector2(-27,-88),Vector2(-16,ridge),Vector2(16,ridge),Vector2(29,-88),Vector2(53,-77),Vector2(93,-62)])
	ci.draw_colored_polygon(roof,ArtPalette.c("env_cliff"))
	ci.draw_colored_polygon([roof[0],roof[1],roof[2],Vector2(-35,-66)],ArtPalette.c("env_trim"))
	ci.draw_colored_polygon([roof[2],roof[3],roof[4],roof[5]],ArtPalette.c("env_wall"))
	for band in 4:
		var f := (band+1)/5.0
		ci.draw_line(roof[3].lerp(roof[2],f),roof[4].lerp(roof[5],f),ArtPalette.c("env_trim"),1.8)
	ci.draw_line(roof[2],roof[5],gold.darkened(0.3),2)
	for side in [-1,1]:
		ci.draw_polyline([Vector2(side*11,ridge),Vector2(side*19,ridge-1),Vector2(side*23,ridge-8)],gold,2,true)
		for j in 3:
			ci.draw_circle(Vector2(side*(65+j*2),-59+j*7),1.6,gold)
	ci.draw_rect(Rect2(-90,-63,180,5),timber)
	ci.draw_polyline(roof,gold.darkened(0.22),2,true)
	for j in range(-4,5):
		ci.draw_line(Vector2(j*6,-86),Vector2(j*18,-63),ArtPalette.c("env_wall_top"),1.4,true)
	ci.draw_line(roof[0],roof[-1],gold,2.5)
	match id:
		"codex":
			for row in 2:
				var y := -3-row*20
				ci.draw_rect(Rect2(-41,y,82,4),timber)
				for j in 10:
					var h := 10+(j*7%8)
					ci.draw_rect(Rect2(-38+j*8,y-h,5,h),ArtPalette.c(["baku_coat","env_paper","env_wall"][j%3]))
		"workshop":
			ci.draw_rect(Rect2(-44,-8,88,11),timber)
			for j in 3:
				ci.draw_set_transform(at+Vector2((j-1)*21,-23), (j-1)*0.19)
				ci.draw_rect(Rect2(-8,-13,16,25),ArtPalette.c("baku_coat"))
				ci.draw_rect(Rect2(-8,-13,16,25),gold,false,2)
				_rosette(ci,Vector2.ZERO,6,gold)
		"alcove":
			ci.draw_rect(Rect2(-50,-15,100,21),timber)
			ci.draw_rect(Rect2(-47,-24,93,17),ArtPalette.c("baku_mane"))
			ci.draw_rect(Rect2(-46,-26,21,13),ArtPalette.c("env_paper"))
			for j in 4:
				_rosette(ci,Vector2(-12+j*14,-15),6,gold)
		"shop":
			ci.draw_rect(Rect2(-56,-19,112,25),timber)
			for j in 5:
				ci.draw_circle(Vector2(-39+j*19,-23),6+j%3,ArtPalette.c(["fx_door","env_paper","baku_coat"][j%3]))
			for j in 8:
				ci.draw_rect(Rect2(-64+j*16,-60,16,12+j%2*4),ArtPalette.c("baku_mane" if j%2 else "baku_coat"))


static func _flower(ci: CanvasItem, at: Vector2, size: float) -> void:
	for j in 5:
		ci.draw_circle(at+Vector2.RIGHT.rotated(j*TAU/5)*size,size*0.77,ArtPalette.c("env_paper"))
	ci.draw_circle(at,size*0.5,ArtPalette.c(AMBER))


static func _tree(ci: CanvasItem, at: Vector2) -> void:
	ci.draw_set_transform(at)
	var wood := ArtPalette.c("env_wood")
	ci.draw_polyline([Vector2.ZERO,Vector2(-8,-29),Vector2(2,-54),Vector2(-12,-83)],wood,10,true)
	for j in 7:
		var tip := Vector2((j-3)*13,-70-25*sin(j*PI/6))
		ci.draw_line(Vector2(-3,-46),tip,wood,5,true)
		ci.draw_circle(tip,18,ArtPalette.c("env_leaf"))
		for k in 3:
			_flower(ci,tip+Vector2(cos(k*2+j),sin(k*2+j))*12,2.8)


static func _lamp(ci: CanvasItem, at: Vector2, t: float) -> void:
	ci.draw_set_transform(at)
	ci.draw_rect(Rect2(-5,-4,10,5),ArtPalette.c("env_wall_top"))
	ci.draw_rect(Rect2(-2,-25,4,23),ArtPalette.c("env_wood"))
	var light := Vector2(0,-29)
	for radius in [21,14,9]:
		ci.draw_circle(light,radius,ArtPalette.c(AMBER,0.065+0.01*sin(t*2+at.x)))
	ci.draw_rect(Rect2(-4,-33,8,9),ArtPalette.c("env_lamp",0.9))
	ci.draw_colored_polygon([Vector2(-8,-34),Vector2(0,-40),Vector2(8,-34)],ArtPalette.c("env_cliff"))
