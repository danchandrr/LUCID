class_name NightMarket
extends RefCounted

const CARDS := ["mirror_step","milktooth","first_light","footfall"]
const RELICS := {
	"lotus_purse": ["Lotus Purse",12,"Earn 1 extra Dream Shard after a run that cleared a room."],
	"weavers_bobbin": ["Weaver’s Bobbin",14,"Each card upgrade costs 1 fewer Dream Shard."],
}


static func restock(book: Dictionary) -> void:
	var night := int(book.total)
	var stock := []
	for j in CARDS.size():
		var id: String = CARDS[(night*2+j)%CARDS.size()]
		if id not in book.unlocks and stock.size() < 2:
			stock.append(id)
	var relics := RELICS.keys()
	for j in relics.size():
		var id: String = relics[(night+j)%relics.size()]
		if id not in book.relics:
			stock.append(id)
			break
	book.stock = stock


static func price(id: String) -> int:
	return int(RELICS[id][1]) if id in RELICS else 6


static func label(id: String, db: CardDb) -> String:
	return RELICS[id][0] if id in RELICS else db.card(id).name


static func buy(book: Dictionary, id: String) -> bool:
	if id not in book.stock or id in book.unlocks or id in book.relics or book.shards < price(id):
		return false
	var next := book.duplicate(true)
	next.shards -= price(id)
	next.stock.erase(id)
	if id in RELICS:
		next.relics.append(id)
	else:
		next.unlocks.append(id)
	return RunLog.commit_purchase(book, next)


static func equip(book: Dictionary, id: String, slot: int) -> bool:
	if slot < 0 or slot >= book.pocket.size() or (id not in World.START_POCKET and id not in book.unlocks):
		return false
	var next := book.duplicate(true)
	var old_slot: int = next.pocket.find(id)
	if old_slot >= 0:
		next.pocket[old_slot] = next.pocket[slot]
	next.pocket[slot] = id
	return RunLog.commit_purchase(book, next)


static func blocks(page: String, book: Dictionary, db: CardDb) -> Array:
	var rows := []
	if page == "shop":
		rows.append({"kind":"h2","text":"Night market · %d Dream Shards" % int(book.shards)})
		rows.append(_button("Return to the court","resume"))
		for id in book.stock:
			rows.append(_button("%s · %d Shards" % [label(id,db),price(id)],"offer:"+id))
		if book.stock.is_empty():
			rows.append({"kind":"p","text":"Sold out for this night."})
		rows.append(_button("Set starting Pocket","wardrobe"))
		for id in book.relics:
			rows.append({"kind":"p","text":"%s · %s" % [label(id,db),RELICS[id][2]]})
	elif page.begins_with("offer:"):
		var id := page.trim_prefix("offer:")
		rows.append({"kind":"h2","text":label(id,db)})
		var benefit: String = RELICS[id][2] if id in RELICS else CardText.TEXT[id].d + " · Unlock for the starting Pocket."
		rows.append({"kind":"p","text":benefit})
		rows.append({"kind":"p","text":"%d Dream Shards · You have %d" % [price(id),int(book.shards)]})
		if id in book.stock and book.shards >= price(id):
			rows.append(_button("Confirm purchase","buy:"+id))
		else:
			rows.append({"kind":"p","text":"More Dream Shards needed."})
		rows.append(_button("Back to shop","shop"))
	elif page == "wardrobe":
		rows.append({"kind":"h2","text":"Starting Pocket"})
		for id in World.START_POCKET + book.unlocks:
			var slot: int = book.pocket.find(id)
			var suffix := " · Slot %d" % (slot+1) if slot >= 0 else ""
			rows.append(_button(label(id,db)+suffix,"equip:"+id))
		rows.append(_button("Back to shop","shop"))
	elif page.begins_with("equip:"):
		var id := page.trim_prefix("equip:")
		rows.append({"kind":"h2","text":"Equip " + label(id,db)})
		for i in book.pocket.size():
			rows.append(_button("Slot %d · %s" % [i+1,label(book.pocket[i],db)],"pocket:%d" % i))
		rows.append(_button("Back to shop","shop"))
	return rows


static func _button(title: String, action: String) -> Dictionary:
	return {"kind":"button","text":title,"action":action}
