class_name Account extends RefCounted

signal name_changed(new_name: String)
signal clan_changed(new_name: String)
signal icon_changed(new_icon: Player.Icon)
signal fleet_changed(new_fleet: Fleet)
signal color_changed(new_color: Color)
signal updated

static var me := Account.new():
	set(__): push_error("(Account) Account.me is immutable!")

var name := "":
	set = set_name
var clan := "":
	set = set_clan
var icon := Player.Icon.NONE:
	set = set_icon
var color := Color.WHITE:
	set = set_color
var fleet: Fleet:
	set = set_fleet

func set_name(new_name: String) -> void:
	if new_name == name:
		return
	name = new_name
	name_changed.emit(new_name)
	updated.emit()

func set_clan(new_clan: String) -> void:
	if new_clan == clan:
		return
	clan = new_clan
	clan_changed.emit(new_clan)
	updated.emit()

func set_icon(new_icon: Player.Icon) -> void:
	if new_icon == icon:
		return
	icon = new_icon
	icon_changed.emit(new_icon)
	updated.emit()

func set_color(new_color: Color) -> void:
	if new_color == color:
		return
	color = new_color
	color_changed.emit(new_color)
	updated.emit()

func set_fleet(new_fleet: Fleet) -> void:
	if new_fleet == fleet:
		return
	fleet = new_fleet
	fleet_changed.emit(new_fleet)
	updated.emit()
