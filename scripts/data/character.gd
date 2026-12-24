extends RefCounted

static func fresh(seed_value:int) -> Dictionary:
	var state={"version":8, "day":1, "hour":8, "money":850, "energy":100, "mood":85, "firm":-1,
		"level":0, "xp":0, "skill":0, "rep":60, "done":0, "paid":false, "team":false,
		"studied":false, "nap":false, "side":false, "pending":-1, "event_today":false, "event_no":0,
		"quiz":0, "challenge":false, "result":"", "seed":seed_value if seed_value else randi_range(1,99999),
		"zone":"lane", "income":0, "expense":0, "wages":0, "journal":[], "reviewed":false,
		"pos":preload("res://scripts/data/city.gd").position(0), "upgrades":[], "won":false,
		"project_no":0, "deadline":0, "project_goal":0, "bonus":0, "penalty":0,
		"progress":0,"support":false,"completed":0,"cooldown":0,
		"player":"林小满","gender":0,"mode":0,"abilities":[0,0,0,0,0],"points":5,
		"growth":0,"rank":1,"badges":[],"company":"","job":"","clocked":false,"trial":false,
		"attended":false,"minute":0.0,"speed":1,"closed":0,"unread":false,"last":{},
		"base_pay":0,"perf_pay":0,"opening":850,"debt":5000,"prepaid":0,"arrears":0,
		"unpaid_interest":0,"late_principal":0,"deadline_cash":0,"deposit":0,"deposit_floor":0,
		"teamwork":0,"dismissed":0,"attempts":0,"challenge_score":0,"sprint":false}
	state.merge(extra())
	state.merge(life())
	state.merge(office())
	state.merge(street_jobs())
	state.merge(neighborhood())
	return state

static func extra() -> Dictionary:
	return {"track":"","skills":{"coding":0,"architecture":0,"team":0},"handover":false,
		"trained":false,"team_help":false,"last_switch":0,"headhunt":{},"headhunted":[],
		"premium":0,"last_ending":"","resume_level":0,"resume_track":"","resume_xp":0,
		"rival_day":0,"rival_win":false,"spotlight":0,"shifted":false,"patch":false}


static func period() -> Dictionary:
	return {"rent":0,"living":0,"principal":0,"paid":0,"late":0,"advance":0,"bridge":0,
		"start_due":0,"chargebacks":0,"early":0,"opening_assets":0,"fund_delta":0}

static func life() -> Dictionary:
	return {"period":period(),"legacy_cycle":false,"billed_day":0,"rent_since":0,"misc_due":0,
		"fund":0,"cost_basis":0,"fund_change":0,"contacts":[0,0,0],"activities":[],
		"contract":{},"day_log":"","surplus_streak":0,"fund_floor":0,"sales":0,"delivery_count":0,
		"history":[],"fast_day":false}

static func office() -> Dictionary:
	return {"office":{"bonds":[[1,1,1],[1,1,1],[1,1,1]],"chat":0,"desk":0,
		"headline":0,"overtime":0,"skip":0,"period":0,"kind":"","name":"","bond":0,
		"referral":false,"follow":"","tomorrow":0,"assistant":false,"recent":""}}

static func street_jobs() -> Dictionary:
	return {"courier":{},"stall":{},"event_history":{}}

static func neighborhood() -> Dictionary:
	return {"lease_end":0,"owner":false,"old_rent_end":0,"outside":false,
		"friends":[0,0,0,0,0],"talked":[0,0,0,0,0],"gifted":[0,0,0,0,0],
		"memories":[0,0,0,0,0],"chapters":[0,0,0,0,0],"met":[],
		"inner":[],"park_count":0,"games_played":0,"venue_game":{}}
