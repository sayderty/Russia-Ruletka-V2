extends Control

const C=preload("res://Content.gd")
const Rules=preload("res://Shift.gd")
const SER=preload("res://art/LiberationSerif-Regular.ttf")
const IT=preload("res://art/LiberationSerif-Italic.ttf")
const MONO=preload("res://art/LiberationMono-Regular.ttf")
const SANS=preload("res://art/LiberationSans-Regular.ttf")
const GOLD=Color("e2be80")
const IVORY=Color("f2e7cf")
const MUTE=Color("b8beb2")
const INK=Color("241e18")
const RED=Color("922e1e")
const RUST=Color("ff927a")
const DEEP=Color("081617ee")
const LINE=Color("977f58")
const SAVE="user://post_v1.dat"
const ROMAN=["I","II","III","IV"]
var run=Rules.new()
var prof={marks=0,owned=[],active=-1,seen=[],music=60,sfx=70,fast=false,soft=false}
var ui:Control
var bg:TextureRect
var dust:Control
var music:AudioStreamPlayer
var track=""
var screen="menu"
var sub=""
var archive_scene=-1
var idx=0
var bold=false
var same=true
var slot=-1
var locked=false
var primary:Button
var codebox:LineEdit
var selected=-1
var ui_error=""
var tutor_hp=2
var tutor_same=true


func _ready():
	bg=TextureRect.new()
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.size=Vector2(1440,810)
	add_child(bg)
	dust=preload("res://Dust.gd").new()
	dust.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(dust)
	music=AudioStreamPlayer.new()
	add_child(music)
	if FileAccess.file_exists(SAVE):
		var f=FileAccess.open(SAVE,FileAccess.READ)
		var data=f.get_var()
		if data is Dictionary and data.has("profile"):
			prof=data.profile
			run.s=data.run
	draw_screen()

func persist():
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f:
		ui_error="Нет доступа к сохранению"
		return
	f.store_var({profile=prof,run=run.s})
	f.close()
	if DirAccess.rename_absolute(SAVE+".tmp",SAVE)!=OK: ui_error="Ошибка сохранения"

func sound(key:String,db:float=-10):
	if prof.sfx==0 or DisplayServer.get_name()=="headless": return
	var a=AudioStreamPlayer.new()
	add_child(a)
	a.stream=load("res://audio/"+key+".ogg")
	a.volume_db=db+linear_to_db(prof.sfx*.01)
	a.finished.connect(a.queue_free)
	a.play()

func soundtrack(key:String):
	if DisplayServer.get_name()=="headless": return
	if key!=track:
		track=key
		var m=load("res://audio/"+key+".ogg")
		m.loop=true
		music.stream=m
		music.play()
	music.volume_db=-14+linear_to_db(prof.music*.01)

func box(x,y,w,h,color,edge=Color.TRANSPARENT,shadow=0):
	var p=Panel.new()
	var a=StyleBoxFlat.new()
	a.bg_color=color
	if edge.a>0:
		a.border_color=edge
		a.set_border_width_all(1)
	a.shadow_size=shadow
	a.shadow_color=Color(0,0,0,.65)
	p.add_theme_stylebox_override("panel",a)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	return p

func label(msg,x,y,w,h,sz=22,col=IVORY,font=SANS,align=1):
	var l=Label.new()
	l.text=msg
	l.add_theme_font_override("font",font)
	l.add_theme_color_override("font_color",col)
	l.add_theme_font_size_override("font_size",sz)
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func style(fill,edge):
	var a=StyleBoxFlat.new()
	a.bg_color=fill
	a.border_color=edge
	a.set_border_width_all(1)
	return a

func btn(msg,x,y,w,h,callback,kind=0,enabled=true,sz=21):
	var b=Button.new()
	b.text=msg
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.add_theme_font_override("font",SANS)
	b.add_theme_font_size_override("font_size",sz)
	var fills=[DEEP,GOLD,Color("00000000"),Color("802b21"),Color("283d34")]
	var edges=[LINE,GOLD,Color.TRANSPARENT,Color("c17453"),GOLD]
	b.add_theme_stylebox_override("normal",style(fills[kind],edges[kind]))
	b.add_theme_stylebox_override("hover",style(Color("f3d9a1"),IVORY))
	b.add_theme_stylebox_override("pressed",style(Color("c29b61"),IVORY))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,IVORY))
	b.add_theme_stylebox_override("disabled",style(Color("111c1be5"),Color("514f3e")))
	b.add_theme_color_override("font_color",INK if kind==1 else (GOLD if kind==4 else IVORY))
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("959c93"))
	b.disabled=not enabled
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	b.pressed.connect(func():
		if locked: return
		sound("tick",-17)
		callback.call())
	ui.add_child(b)
	return b

func main_btn(msg,x,y,w,h,cb,kind=1,enabled=true):
	primary=btn(msg,x,y,w,h,cb,kind,enabled)
	return primary

func backdrop(room:int):
	if room==-1: bg.texture=preload("res://art/press.png")
	else:
		var atlas=AtlasTexture.new()
		atlas.atlas=preload("res://art/rooms.png")
		var d=atlas.atlas.get_size()*.5
		atlas.region=Rect2(Vector2(room%2,room/2)*d+Vector2(2,2),d-Vector2(4,4))
		bg.texture=atlas
	bg.position=Vector2.ZERO
	bg.scale=Vector2.ONE
	bg.modulate=Color.WHITE

func draw_screen():
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	ui=Control.new()
	ui.size=Vector2(1440,810)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	primary=null
	codebox=null
	var s=run.s
	var playing=screen=="run"
	var phase=s.phase if playing else ""
	backdrop(s.r if playing and not (phase=="story" and s.scene==0) else -1)
	soundtrack("menu" if not playing or (phase=="story" and s.scene==0) else ("shore" if s.ending==5 else ("pair" if phase=="plan" and run.paired() else "night")))
	if sub!="":
		box(0,0,1440,810,Color("01090bb0"))
		panel(sub)
	elif not playing: menu()
	else:
		match phase:
			"plan","receipt": desk(phase=="receipt")
			"story": cut(s.scene,s.step)
			"event": event_screen()
			"draft": draft_screen()
			"shop": shop()
			"choice": choice()
			"grade": grade()
	if ui_error!="": label(ui_error,0,772,1440,32,18,RUST)
	if phase!="plan" and phase!="receipt" and sub=="":
		ui.modulate.a=.1
		ui.create_tween().tween_property(ui,"modulate:a",1.,.28)

func show_panel(which:String):
	sub=which
	selected=-1
	draw_screen()

func home():
	screen="menu"
	sub=""
	draw_screen()

func go():
	sub=""
	screen="run"
	bold=run.forced()
	same=true
	slot=-1
	persist()
	draw_screen()

func begin(code:int=0):
	run.start(code if code else randi_range(100000,999999),-1 if code else prof.active,code>0)
	go()

func request_new():
	if run.s.is_empty(): begin()
	else: show_panel("reset")

func menu():
	box(102,88,61,1,GOLD)
	label("О Т Д Е Л Е Н И Е    №  2 4",175,69,298,38,18,GOLD,MONO,0)
	box(491,88,61,1,GOLD)
	label("Живым",96,119,580,105,107,IVORY,SER,0)
	label("не вручать",96,211,619,115,105,IVORY,IT,0)
	label("Последняя смена Веры",104,346,460,38,25,GOLD,IT,0)
	var cont=not run.s.is_empty()
	main_btn("Продолжить смену" if cont else "Начать смену",104,432,366,62,go if cont else request_new)
	var y=505
	if cont:
		btn("Новая смена",104,y,366,43,request_new,2)
		y+=45
	btn("Как играть",104,y,366,45,show_panel.bind("help"),2)
	btn("Профиль и архив",104,y+47,366,45,show_panel.bind("profile"),2)
	btn("Настройки",104,y+94,366,45,show_panel.bind("settings"),2)
	if not OS.has_feature("web"): btn("Выход",104,y+141,366,45,get_tree().quit,2)
	label("МАРКИ  %02d    /    КОНЦОВКИ  %d ИЗ 3"%[prof.marks,prof.seen.size()],104,747,510,28,16,MUTE,MONO,0)

func header():
	var s=run.s
	box(0,0,1440,92,Color("041110ed"))
	box(0,91,1440,1,LINE)
	label("КОМНАТА  "+ROMAN[s.r]+"   /   ПИСЬМО  %02d/06"%(s.i+1),45,10,430,26,16,GOLD,MONO,0)
	label(C.ROOMS[s.r],44,36,480,44,33,IVORY,SER,0)
	for i in 4:
		label("ВЕРА"[i] if i<s.h else "—",516+36*i,20,36,52,36,IVORY if i<s.h else RUST,SER)
	label("ТРЕВОГА   %d"%s.t,707,16,182,32,17,RUST if s.t>=75 else IVORY,MONO,0)
	box(708,54,149,5,Color("404e48"))
	box(708,54,149*s.t/100.,5,RUST if s.t>=75 else GOLD)
	label("МОНЕТЫ   %02d"%s.cash,913,13,310,30,19,GOLD,MONO,0)
	label("КВИТ. %d/3   ЗАМОК %d/6"%[s.q,mini(6,s.b)],913,44,300,30,16,IVORY,MONO,0)
	btn("Сумка  %d"%s.bag.size(),1182,23,123,46,show_panel.bind("bag"),0,true,18)
	btn("Пауза",1316,23,96,46,show_panel.bind("pause"),0,true,18)

func modal(title,tag,top=118,height=582):
	box(0,0,1440,810,Color("02080954"))
	box(253,top,934,height,Color("0a1919f7"),LINE,26)
	box(262,top+9,916,height-18,Color.TRANSPARENT,Color("544c37"))
	label(tag,280,top+27,880,34,17,GOLD,MONO)
	label(title,279,top+62,882,62,48,IVORY,SER)
	box(589,top+145,262,1,LINE)

func cut(n,page):
	var scene=C.SCENES[n]
	var owner=ui
	box(0,0,1440,810,Color("06101644"))
	box(0,493,1440,317,Color("041011ed"))
	box(0,493,1440,1,LINE)
	label(scene[0].to_upper()+"     /     %02d   —   %02d"%[page+1,scene.size()-1],70,526,1310,32,19,GOLD,MONO,0)
	label(scene[page+1],69,576,1316,105,34,IVORY,SER,0)
	btn("Пропустить",887,710,193,52,progress_cut.bind(true),2)
	main_btn("Далее",1100,710,266,52,progress_cut.bind(false))
	var span=[18.,11.,14.,9.,15.,21.][n]/(scene.size()-1)
	var bar=box(0,492,1,2,GOLD)
	var tw=owner.create_tween()
	tw.tween_property(bar,"size:x",1440.,span)
	tw.tween_callback(progress_cut.bind(false))
	if not prof.soft:
		var zoom=owner.create_tween().set_parallel()
		zoom.tween_property(bg,"scale",Vector2(1.055,1.055),span)
		zoom.tween_property(bg,"position",Vector2(-45,-21),span)
	sound("turn",-14)

func progress_cut(skip:bool):
	if sub=="archive":
		idx+=1
		if skip or idx>=C.SCENES[archive_scene].size()-1: show_panel("profile")
		else: draw_screen()
		return
	run.next_story(skip)
	go()

func event_screen():
	var s=run.s
	var e=C.EVENTS[s.rooms[s.r].event]
	modal(e[0],"ВХОД   /   "+ROMAN[s.r]+"    "+C.ROOMS[s.r].to_upper(),163,514)
	label(e[1],291,327,858,70,23,IVORY,SER)
	label("Буквы  %d/4     Тревога  %d     Сумка  %d/%d"%[s.h,s.t,s.bag.size(),run.capacity()],290,407,860,44,18,MUTE,MONO)
	btn(e[2],349,477,742,60,take_event.bind(true),1,run.event_ok())
	btn("Пройти мимо",494,556,452,54,take_event.bind(false),2)
	if not run.event_ok(): label("Нет места в сумке или имя уже цело",272,622,896,32,18,RUST)
	if run.paired(): label("В трубе ждёт письмо из прошлой комнаты.",200,700,1040,54,24,IVORY,IT)

func take_event(yes):
	run.event(yes)
	go()

func strip(sheet,y,flip,u):
	var l=C.LETTERS[sheet.id]
	label(l[0].to_upper()+"   /   "+("СРОЧНОЕ" if sheet.bold else "ОБЫЧНОЕ"),365,y,555,30,18,RED,MONO,0)
	label("«"+l[sheet.room+1]+"»",365,y+28,665,42,32,INK,IT,0)
	for j in 20:
		var danger=j>=20-sheet.k if flip else j<sheet.k
		var x=365+j*32
		box(x,y+81,28,30,RED if danger else Color("ad996d66"),Color("836942"))
		if j==u:
			label("●",x,y+74,28,40,31,Color.BLACK,SANS)
			box(x,y+113,28,4,INK)
		elif danger: label("×",x,y+77,28,36,23,IVORY,SANS)
	label("%d%%"%(5*sheet.k),1007,y+76,82,39,24,RED,MONO)

func desk(receipt:bool):
	var s=run.s
	var info=s.receipt
	var pair=info.pair if receipt else run.paired()
	var together=info.same if receipt else same
	var item=s.bag[slot] if slot>=0 and not receipt else -1
	var fresh=info.newer if receipt else run.letter(bold,item)
	var u=info.u if receipt else -1
	header()
	var y=125 if pair else 195
	var h=337 if pair else 228
	box(309,y+9,822,h,Color("947852"),INK,20).rotation_degrees=-.5
	var paper=box(305,y,830,h,IVORY)
	paper.material=ShaderMaterial.new()
	paper.material.shader=preload("res://Paper.gdshader")
	box(321,y+14,798,h-28,Color.TRANSPARENT,Color("98794f"))
	box(327,y+20,786,h-40,Color.TRANSPARENT,Color("a98b64"))
	if pair:
		strip(info.prior if receipt else s.old,y+30,false,u)
		box(358,y+166,723,1,Color("997647"))
		strip(fresh,y+183,not together,u)
	else:
		strip(fresh,y+56,false,u)
	var seal=TextureRect.new()
	seal.texture=preload("res://art/seal.svg")
	seal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	seal.position=Vector2(1011,y+26)
	seal.size=Vector2(59,59)
	seal.rotation=.14
	seal.modulate=Color(.95,.86,.75,.9)
	ui.add_child(seal)
	box(0,487,1440,323,Color("061414f5"))
	box(0,487,1440,1,LINE)
	if receipt:
		var heading="Отложено до следующей комнаты" if info.sent else ("Чистый оттиск" if not info.hits else ("Имя стёрто" if not s.h else ("Защита сработала" if not info.damage else "Буква стёрта")))
		if info.damage==2 and s.h: heading="Две буквы стёрты"
		if info.damage and s.h==1: heading="Осталась одна буква"
		var title=label(heading,110,509,1220,66,47,RUST if info.damage else GOLD,SER)
		title.pivot_offset=title.size/2
		if not prof.soft:
			title.scale=Vector2(1.25,1.25)
			title.create_tween().tween_property(title,"scale",Vector2.ONE,.22)
		var left="В пути" if info.sent else ("Прокол %02d / 20"%[u+1])
		label(left+"      Монеты +%d      Буквы %+d      Тревога %+d"%[info.money,s.h-info.before,info.dt],20,587,1400,42,22,IVORY,MONO)
		var hint="Письмо вернётся в паре. Его риск уже запечатан." if info.sent else ("Три квитанции откроют дело." if pair and s.h else "Приёмщик ждёт следующего письма.")
		if pair: hint=("Вместе" if together else "Врозь")+"   /   При перевороте было бы потеряно букв: "+str(info.alt)
		if not s.h and not pair: hint="«Получатель больше не числится среди живых»."
		if s.h and not pair and not info.sent:
			var remarks=[
				["В документах ошибок не бывает.","Вы, кажется, уже приходили. Лет двадцать назад.","Здесь живые не расписываются.","А мать тоже начинала с обычных.","Вы уверены, что вас тогда спасли?","Распишитесь за себя."],
				["Не разъединяйте письма.","В мешке кто-то дышит.","Кто там шепчет ваше имя?","Ваш почерк почти как у неё.","Прошу не задерживать очередь.","Лифт только вниз."],
				["Здесь у нас сухо.","Красные варежки. Помните?","Вода прибывает.","Опись не сходится.","Мать тоже искала оригинал.","На сегодня осталась одна квартира."],
				["Чайник ещё тёплый.","Вас здесь давно ждут.","Вы слишком похожи.","Ваша очередь, Вера.","Осталось одно отправление.","Получатель на месте."]]
			hint="Приёмщик  /  «"+remarks[s.r][s.i]+"»"
			if s.h==1: hint="Твой голос из трубы  /  «Для подписи хватит и одной буквы»."
		label(hint,30,637,1380,41,23,MUTE,IT)
		main_btn("Далее" if s.i==5 or not s.h else "Следующее письмо",500,697,440,64,advance)
		if s.t>=25 and not s.silent and not prof.soft and not info.sent:
			haunt(s.t)
		return
	var odds=run.preview(fresh,together)
	btn("1    Обычное     +1",225,514,313,57,tariff.bind(false),4 if not bold else 0,not run.forced())
	btn("2    Срочное     +3",553,514,313,57,tariff.bind(true),4 if bold else 0)
	if pair:
		btn("F    "+("Вместе     +2" if same else "Врозь"),881,514,331,57,flip_pair,4)
	else:
		btn("C    Под копирку" if run.can_send() else ("Пересылка закрыта" if s.r==3 else "Письмо в пути"),881,514,331,57,commit.bind(true),0,run.can_send())
	var note="Один прокол на два листа. Премия +2 за два чистых вместе." if pair else ("Красные клетки стирают букву. Пресс выберет одну клетку из 20.")
	if s.t>=75: note="Высокая тревога. К риску нового письма добавлено 5 п.п."
	if run.forced(): note="Условие записи. Первое письмо только срочное."
	if s.event==7 and s.i<2: note="За возвращённую букву риск вырос на 10 п.п. на два хода."
	if slot>=0: note=C.ITEMS[item][0]+"   /   "+C.ITEMS[item][2]
	label(note,10,581,1420,38,21,MUTE)
	label("Чисто  %d%%      −1 буква  %d%%      −2 буквы  %d%%"%[odds[0],odds[1],odds[2]],112,622,886,48,22,IVORY,MONO)
	label("ГИБЕЛЬ   %d%%"%odds[3],974,622,300,48,23,RUST if odds[3] else GOLD,MONO)
	main_btn("ПРОБИТЬ    /    Enter",490,687,460,68,commit.bind(false),3)
	label("I  Сумка      /      Esc  Пауза      /      ?  Правила",20,757,1400,32,16,MUTE,MONO)

func haunt(t):
	if t>=75:
		var shadow=box(1152,201,216,119,Color("bdc4afb0"),MUTE,9)
		shadow.rotation_degrees=-11
		var haunt_tween=shadow.create_tween().set_parallel()
		haunt_tween.tween_property(shadow,"position:y",279.,1.6)
		haunt_tween.tween_property(shadow,"modulate:a",0.,1.5)
	if t>=75 or (t>=50 and run.s.i%2==1):
		var ghost=label("В Е Р А" if t<100 else "КТО ТЫ?",58,302,214,65,33,Color("c4e7e1"),SER)
		ghost.modulate.a=0
		var tw=ghost.create_tween()
		tw.tween_property(ghost,"modulate:a",.6,.6)
		tw.tween_property(ghost,"modulate:a",0.,1.1)
		sound("ghost",-17)
		if t==100:
			music.volume_db=-80
			var hush=ui.create_tween()
			hush.tween_interval(2.)
			hush.tween_property(music,"volume_db",-14+linear_to_db(prof.music*.01),.45)
	elif run.s.i%3==2: sound("knock",-13)

func tariff(value):
	if run.forced() and not value: return
	bold=value
	refresh_item()

func flip_pair():
	if not run.paired(): return
	same=not same
	sound("turn")
	refresh_item()

func refresh_item():
	if slot>=0 and not run.allowed(run.s.bag[slot],bold,same): slot=-1
	draw_screen()

func commit(send:bool):
	if locked or (send and not run.can_send()): return
	locked=true
	run.commit(bold,same,slot,send)
	persist()
	slot=-1
	var factor=.26 if prof.fast else 1.
	sound("turn" if send else "tick")
	var shade=box(0,0,1440,810,Color("02080468"))
	var press=preload("res://Press.gd").new()
	press.position=Vector2(330,-179)
	ui.add_child(press)
	var caption=label("О Т Д Е Л Е Н И Е     №  2 4",86,58,568,48,23,GOLD,MONO)
	caption.reparent(press,false)
	var tw=ui.create_tween().set_parallel()
	tw.tween_property(shade,"modulate:a",.1,.7*factor)
	if not send and not prof.soft:
		tw.tween_property(press,"position:y",45.,.7*factor).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(sound.bind("tick",-12))
		tw.chain().tween_property(press,"position:y",242. if run.s.receipt.pair else 168.,.68*factor).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	else:
		press.hide()
		tw.chain().tween_interval(.68*factor)
	tw.chain().tween_callback(blow.bind(send))
	tw.chain().tween_interval(.3*factor)
	tw.chain().tween_callback(reveal)

func blow(send):
	if send: return
	sound("impact",-4)
	if not prof.soft:
		ui.position.y=8
		ui.create_tween().tween_property(ui,"position:y",0.,.16)

func reveal():
	if not run.s.receipt.sent:
		sound("erased" if run.s.receipt.hits else "clean",-11)
	locked=false
	draw_screen()

func advance():
	run.advance()
	go()

func draft_screen():
	modal("Выберите улучшение","КОМНАТА ЗАКРЫТА   /   НА ЭТУ СМЕНУ")
	for j in 2:
		var p=run.s.draft[j]
		var y=298+j*128
		btn(C.PERKS[p][0],355,y,730,59,upgrade.bind(p),4)
		label(C.PERKS[p][1],310,y+64,820,38,21,MUTE)
	btn("Пропустить",540,574,360,60,upgrade.bind(-1),2)

func upgrade(p):
	run.upgrade(p)
	go()

func shop():
	var s=run.s
	modal("Дежурка","МОНЕТЫ %02d / 26     БУКВЫ %d     ТРЕВОГА %d     ПОКУПКИ %d / %d"%[s.cash,s.h,s.t,s.buys,3 if s.buys==3 or s.ticket else 2],42,724)
	var y=209
	for g in s.goods:
		var name_="Вернуть букву" if g==-2 else ("Горячий чай" if g==-1 else C.ITEMS[g][0])
		var text="+1 к имени" if g==-2 else ("−22 тревоги" if g==-1 else C.ITEMS[g][2])
		label(name_,312,y,316,31,24,GOLD,SER,0)
		var tag="УСЛУГА" if g<0 else ("ОБЫЧН." if g<4 else ("НЕОБЫЧН." if g<7 else "РЕДКИЙ"))
		label(tag+"    "+text,312,y+31,630,31,17,MUTE,SANS,0)
		btn("Купить   %d"%run.price(g),924,y+3,193,51,purchase.bind(g),0,run.buyable(g),19)
		y+=68
	label("Для выкупа нужны 26 монет, 3 квитанции и 6 чистых срочных.",279,619,882,37,19,MUTE)
	btn("Сумка   %d/%d"%[s.bag.size(),run.capacity()],314,677,300,55,show_panel.bind("bag"))
	main_btn("В лифт     →     "+ROMAN[s.r+1],632,677,487,55,travel)

func purchase(g):
	run.buy(g)
	sound("coin")
	go()

func travel():
	run.travel()
	sound("knock")
	go()

func choice():
	var s=run.s
	modal("Подпись получателя","ПОСЛЕДНЕЕ ИЗВЕЩЕНИЕ")
	label("Вернуть письмо, как делала мама,\nили открыть архив и исправить ошибку?",300,287,840,96,31,IVORY,SER)
	label("Квитанции %d/3    Срочные %d/6    Монеты %d/26"%[s.q,s.b,s.cash],300,402,840,44,21,GOLD,MONO)
	btn("Вернуть извещение",379,472,682,64,finish.bind(4))
	btn("Выкупить оригинал   /   26 монет",379,551,682,64,finish.bind(5),1,run.unlock())

func finish(n):
	run.finish(n)
	go()

func grade():
	var s=run.s
	var result=run.grade()
	if not s.get("paid",false):
		if not s.practice:
			if s.ending not in prof.seen: prof.seen.append(s.ending)
			prof.marks+=result.reward
		s.paid=true
		persist()
	modal(C.SCENES[s.ending][0],"СМЕНА № %d     /     %s"%[s.code,"ТРЕНИРОВКА" if s.practice else "ВЕДОМОСТЬ"],54,700)
	label(result.rank,315,241,304,205,172,GOLD,SER)
	label("%d / 100"%result.points,315,453,304,60,31,IVORY,MONO)
	for i in 5:
		label(["Комнаты","Срочные","Квитанции","Буквы","Спокойствие"][i],666,245+50*i,305,44,23,MUTE,SANS,0)
		label("+%d"%result.parts[i],975,245+50*i,116,44,23,IVORY,MONO,2)
	label("МАРКИ   +%d"%result.reward,610,510,528,45,21,GOLD,MONO)
	btn("Разбор пар",324,594,246,59,show_panel.bind("review"),0,s.history.size()>0)
	btn("В меню",590,594,218,59,close_shift)
	main_btn("Новая смена",828,594,286,59,begin)
	if not s.h: label("После гибели оценка ограничена 59 баллами.",265,676,910,37,19,MUTE)

func close_shift():
	run.s={}
	persist()
	home()

func back():
	show_panel("")

func panel(which):
	var s=run.s
	match which:
		"pause":
			modal("Пауза","СМЕНА № %d    /    СОХРАНЕНО"%s.code)
			main_btn("Продолжить",453,309,534,57,back)
			btn("Как играть",453,382,534,57,show_panel.bind("help"))
			btn("Настройки",453,455,534,57,show_panel.bind("settings"))
			btn("В главное меню",453,528,534,57,home)
		"settings":
			modal("Настройки","ЗВУК   /   ДОСТУПНОСТЬ")
			for i in 2:
				var k=["music","sfx"][i]
				var y=303+67*i
				label(["Музыка","Эффекты"][i],359,y,369,46,24,IVORY,SANS,0)
				btn("−",762,y,57,46,change.bind(k,-10))
				label(str(prof[k])+"%",825,y,113,46,22,GOLD,MONO)
				btn("+",945,y,57,46,change.bind(k,10))
			btn("Быстрый пресс     "+("Вкл" if prof.fast else "Выкл"),359,445,718,56,change.bind("fast",0))
			btn("Щадящий режим     "+("Вкл" if prof.soft else "Выкл"),359,511,718,56,change.bind("soft",0))
			btn("Назад",510,600,420,53,back,1)
		"reset":
			modal("Заменить смену?","ПРЕДУПРЕЖДЕНИЕ")
			label("Текущая смена будет потеряна без награды.",275,324,890,68,29,IVORY,SER)
			btn("Вернуться",342,485,349,60,back,1)
			btn("Начать заново",721,485,365,60,begin,3)
		"help":
			modal("Правила смены","ПАМЯТКА ДЕЖУРНОЙ",34,742)
			var rows=[
				"Проведи 24 письма через пресс. Сохрани хотя бы одну букву имени.",
				"Красные клетки стирают букву и дают +18 тревоги. Прокол случаен.",
				"Обычное даёт 1 монету и −3 тревоги. Срочное даёт 3 монеты и +4.",
				"С 75 тревоги и с третьей комнаты риск растёт на 5 п.п. за условие.",
				"Раз в комнату отправь лист под копирку. В следующей комнате он",
				"вернётся в паре. Один прокол решит всё. За выживание — квитанция.",
				"Чтобы выкупить дело, собери 26 монет, 3 квитанции и 6 чистых срочных."]
			for i in rows.size(): label(rows[i],315,196+i*36,817,36,21,IVORY,SANS,0)
			box(317,463,801,1,LINE)
			label("Пробная пара   /   два риска по 25%",303,473,834,49,28,GOLD,SER)
			btn("Буквы    "+str(tutor_hp),338,537,203,50,tutorial.bind(0))
			btn("Вместе" if tutor_same else "Врозь",561,537,210,50,tutorial.bind(1))
			var risk=(25 if tutor_same else (50 if tutor_hp==1 else 0))
			label("Гибель  %d%%"%risk,805,537,297,50,24,RUST,MONO)
			label("Вместе можно потерять две буквы. За два чистых дают ещё 2 монеты." if tutor_same else "Врозь можно потерять только одну букву, зато удар случается чаще.",285,602,870,45,21,MUTE)
			main_btn("Понятно",510,674,420,57,back)
		"profile":
			modal("Личное дело","МАРКИ   %02d    /    ОДНА ЛЬГОТА НА НОВУЮ СМЕНУ"%prof.marks,25,759)
			for i in 4:
				var y=187+i*76
				label(C.PERKS[i][0],322,y,470,34,26,IVORY,SER,0)
				label(C.PERKS[i][1],322,y+34,535,32,18,MUTE,SANS,0)
				var active=prof.active==i
				var owned=i in prof.owned
				btn(("Снять" if active else "Выбрать") if owned else "Купить за %d"%(3+i),871,y+6,244,51,equip.bind(i),4 if active else 0,owned or prof.marks>=i+3)
			label("АРХИВ   /   ФИНАЛЫ",306,497,826,33,17,GOLD,MONO)
			for i in 3:
				var opened=i+3 in prof.seen
				btn(C.SCENES[i+3][0] if opened else "Закрыто",282+293*i,545,285,49,replay.bind(i+3),0,opened,18)
			if s.is_empty():
				codebox=LineEdit.new()
				codebox.placeholder_text="Код смены"
				codebox.max_length=6
				codebox.position=Vector2(323,615)
				codebox.size=Vector2(222,50)
				codebox.add_theme_font_size_override("font_size",19)
				ui.add_child(codebox)
				btn("Тренировка по коду   /   без марок",566,615,546,50,practice)
			else: label("Для тренировки по коду закончи текущую смену.",290,615,864,48,20,MUTE)
			btn("Назад",520,694,400,53,back,1)
		"archive": cut(archive_scene,idx)
		"review":
			modal("Разбор пар","ТОТ ЖЕ ПРОКОЛ   /   ДРУГОЕ ПОЛОЖЕНИЕ")
			for i in s.history.size():
				var p=s.history[i]
				var y=292+i*97
				label("%s     /     %s     /     Прокол %d"%[ROMAN[i+1],"Вместе" if p.same else "Врозь",p.u+1],309,y,820,38,25,GOLD,SER)
				label("Потери: %d    При перевороте: %d    До удара: %d"%[p.damage,p.alt,p.before],309,y+41,820,34,20,IVORY,MONO)
			btn("Назад",510,607,420,52,back,1)
		"bag": bag()

func tutorial(n):
	if n==0: tutor_hp=3-tutor_hp
	else: tutor_same=not tutor_same
	draw_screen()

func practice():
	if codebox.text.is_valid_int() and codebox.text.to_int()>0: begin(codebox.text.to_int())
	else:
		codebox.clear()
		codebox.placeholder_text="Введите число"

func equip(i):
	if i not in prof.owned:
		if prof.marks<i+3: return
		prof.marks-=i+3
		prof.owned.append(i)
	prof.active=-1 if prof.active==i else i
	persist()
	draw_screen()

func replay(n):
	archive_scene=n
	idx=0
	show_panel("archive")

func change(k,delta):
	if delta: prof[k]=clampi(prof[k]+delta,0,100)
	else: prof[k]=not prof[k]
	persist()
	draw_screen()

func bag():
	var s=run.s
	modal("Сумка","МЕСТА  %d / %d    •    ОДИН ПРЕДМЕТ НА ХОД"%[s.bag.size(),run.capacity()],55,697)
	if s.bag.is_empty(): label("Пока пусто. Загляни в дежурку после шестого письма.",310,270,820,66,26,IVORY,SER)
	for j in s.bag.size():
		var g=s.bag[j]
		var y=225+j*94
		label(C.ITEMS[g][0],315,y,409,36,26,GOLD,SER,0)
		label(C.ITEMS[g][2],315,y+38,490,34,19,IVORY,SANS,0)
		btn("Снять" if j==slot else "Выбрать",801,y+11,151,51,use_item.bind(j),4 if slot==j else 0,s.phase=="plan" and run.allowed(g,bold,same),18)
		btn("Точно?" if j==selected else "Убрать",962,y+11,151,51,discard.bind(j),3 if selected==j else 0,true,18)
	var info="Серые кнопки требуют подходящего тарифа, пары или потери буквы."
	if s.phase!="plan": info="Использовать предметы можно перед пробоем."
	elif s.event==6 and s.i<2: info="Руки заняты чашкой. Предметы недоступны."
	elif selected>=0: info="Нажми «Точно?», чтобы выбросить предмет."
	label(info,297,506,840,38,19,MUTE)
	var names=[]
	if s.benefit>=0: names.append(C.PERKS[s.benefit][0])
	for p in s.perks: names.append(C.PERKS[p][0])
	label("УЛУЧШЕНИЯ СМЕНЫ",280,558,880,33,16,GOLD,MONO)
	label("  •  ".join(names) if names else "Нет улучшений",278,594,884,45,18,IVORY)
	btn("Назад",510,662,420,54,back,1)

func use_item(j):
	slot=j if slot!=j else -1
	back()

func discard(j):
	if selected!=j:
		selected=j
		draw_screen()
	else:
		run.s.bag.remove_at(j)
		slot=-1
		selected=-1
		persist()
		draw_screen()

func _input(e):
	if locked:
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or not e.pressed or e.echo: return
	if e.keycode==KEY_ESCAPE:
		if sub=="archive": show_panel("profile")
		elif sub!="": back()
		elif screen=="run":
			if run.s.phase=="story": progress_cut(true)
			elif run.s.phase=="grade": close_shift()
			else: show_panel("pause")
		get_viewport().set_input_as_handled()
		return
	if e.keycode==KEY_ENTER and is_instance_valid(primary) and not get_viewport().gui_get_focus_owner():
		primary.pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if sub!="" or screen!="run": return
	if e.physical_keycode==KEY_I and run.s.phase in ["plan","shop","receipt"]: show_panel("bag")
	elif e.physical_keycode==KEY_SLASH or e.keycode==KEY_F1: show_panel("help")
	elif run.s.phase=="plan":
		match e.physical_keycode:
			KEY_1: tariff(false)
			KEY_2: tariff(true)
			KEY_C: commit(true)
			KEY_F: flip_pair()
