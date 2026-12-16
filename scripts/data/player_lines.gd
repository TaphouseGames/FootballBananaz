class_name PlayerLines
extends RefCounted
## What each player says and which taunts are theirs: resources/player_lines.json,
## read once. The recordings are found by AudioDirector from their file names;
## this is for the rest: a player's taunts, and the words of a line for whoever
## wants to show them. See docs/player_lines.md.

const PATH: String = "res://resources/player_lines.json"

static var _players: Dictionary = {}
static var _loaded: bool = false


## Every player in the table, by id.
static func players() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary and (parsed as Dictionary).get("players") is Dictionary:
			_players = parsed["players"]
		else:
			push_warning("PlayerLines: %s could not be read" % PATH)
	return _players


## The id `player` has in the table: the character he or she is, "" for
## somebody made in the team editor.
static func id_of(player: Player) -> String:
	return player.ratings.look_or_default().character() if player != null and player.ratings != null else ""


## The names of the taunts (PlayerAnimator.TAUNTS) that are `player`'s; empty
## for a player who is not in the table.
static func taunts_of(player: Player) -> Array:
	var entry: Dictionary = players().get(id_of(player), {})
	return entry.get("taunts", [])


## How often `player` says something about a fart of their own (0 never, 1
## always): by character, and somebody made in the team editor as often as not.
static func fart_says(player: Player) -> float:
	var entry: Dictionary = players().get(id_of(player), {})
	return float(entry.get("fart_says", 0.6))


## The words of line `line` (`tackle_1`) of player `id` in `language`, in
## English where it has not been translated, "" if there is no such line.
static func text(id: String, line: String, language: String = "en") -> String:
	var entry: Dictionary = players().get(id, {})
	var words: Dictionary = (entry.get("lines", {}) as Dictionary).get(line, {})
	return words.get(language, words.get("en", ""))
