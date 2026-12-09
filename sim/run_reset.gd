class_name RunReset
extends RefCounted

## Per-run statics a new game or a loaded game must not inherit from the run before it, in the same app session.
## Called by the station on New game and Continue, and by Bot.play, so a run's outcome and saved state depend
## only on its seed, its choices and its own save. Cross-run records stay by design: lore marks (Lore), achievements
## (Achievements), the best score (records.cfg, read by Game.best_score), settings, the radio rotation, and data
## caches loaded once from res:// (NightRuns, MarksKit, PlatformFaces, StationDays offsets, Copy, Voice).
## sim/check_run_order.gd holds every seed's outcome and state hash across run orders and processes.


static func new_game() -> void:
	RivalDesk.pending_id = 0
	CarriedWord._pending = {}
	LineEcho.held_float = ""
	StationDays.held_float = ""
	TermsRemembered._warned = {}
	BetweenShifts._warned = {}
	VoiceoverManager.reset_session()
