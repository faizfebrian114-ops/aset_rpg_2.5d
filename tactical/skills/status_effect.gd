class_name TacticalStatus
extends RefCounted

enum Kind { GUARDED, TAUNTED, WAR_CRY, MARKED, FROZEN, BLINDED, AMBUSH }

const LABELS: Array[String] = ["Guarded", "Taunted", "War Cry", "Marked", "Frozen", "Blinded", "Ambush"]

var kind: Kind
var source: Node
# Zero means this effect is consumed by a turn, attack or position change.
var expires_round: int


func _init(effect: Kind, caster: Node, expiry: int = 0) -> void:
	kind = effect
	source = caster
	expires_round = expiry


func label(round_id: int) -> String:
	var suffix: String = " %d" % (expires_round - round_id) if expires_round > 0 else ""
	return LABELS[kind] + suffix
