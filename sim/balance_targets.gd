class_name BalanceTargets
extends RefCounted

## Shared campaign acceptance targets (docs/fun_upgrade_spec.md section 8).
## Separates legacy disabled-run state equivalence from standard fun-enabled campaign targets.

const LEGACY_P87_SEEDS := 60
## 18 on this repo since it arrived in 05f828b; the 20 was the other folder's count (re-pinned 2026-12-06).
## 19 since 2026-12-08: the neighbor station events (data/events_neighbors.json) show in fun-off runs too.
const LEGACY_P87_CAREFUL_LOSSES := 19

const STANDARD_COHORT_SIZE := 60
const STANDARD_CAREFUL_LOSS_MIN := 9
const STANDARD_CAREFUL_LOSS_MAX := 21
const STANDARD_FIRST_TERMINAL_LOSS_MIN_WEEK := 15
const BOOTSTRAP_SAFE_MAX_WEEK := 3
const BOOTSTRAP_SEED_COUNT := 300

const CAREFUL_MAX_SHORTAGE_WEEKS := 2
const CAREFUL_SURVIVOR_POP_MIN := 45
const CAREFUL_SURVIVOR_POP_MAX := 70
const CAREFUL_FOOD_BUFFER_MIN := 2.0
const CAREFUL_FOOD_BUFFER_MAX := 5.0
const CAREFUL_RESOURCE_PASS_MIN_30 := 28

const PRESSURE_SECOND_WIND_PCT := 10.0
const PRESSURE_BREAKDOWN_PCT := 30.0
const PRESSURE_HOLDS_PCT := 60.0
const PRESSURE_EMPIRICAL_TOLERANCE_PTS := 2.0


static func careful_loss_band_ok(losses: int, total_runs: int = STANDARD_COHORT_SIZE) -> bool:
	if total_runs == STANDARD_COHORT_SIZE:
		return losses >= STANDARD_CAREFUL_LOSS_MIN and losses <= STANDARD_CAREFUL_LOSS_MAX
	var ratio := float(losses) / float(maxi(1, total_runs))
	return ratio >= 0.15 and ratio <= 0.35


static func survivor_envelope_ok(pop: int, median_food_buffer: float, shortage_weeks: int) -> bool:
	if shortage_weeks > CAREFUL_MAX_SHORTAGE_WEEKS:
		return false
	if pop < CAREFUL_SURVIVOR_POP_MIN or pop > CAREFUL_SURVIVOR_POP_MAX:
		return false
	return median_food_buffer >= CAREFUL_FOOD_BUFFER_MIN and median_food_buffer <= CAREFUL_FOOD_BUFFER_MAX
