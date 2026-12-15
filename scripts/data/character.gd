extends RefCounted

static func fresh(seed_value:int) -> Dictionary:
	var state={"version":3, "day":1, "hour":8, "money":850, "energy":100, "mood":85, "firm":-1,
		"level":0, "xp":0, "skill":0, "rep":60, "done":0, "paid":false, "team":false,
		"studied":false, "nap":false, "side":false, "pending":-1, "event_today":false, "event_no":0,
		"quiz":0, "challenge":false, "result":"", "seed":seed_value if seed_value else randi_range(1,99999),
		"zone":"town", "income":0, "expense":0, "wages":0, "journal":[], "reviewed":false,
		"pos":Vector2(768,631), "upgrades":[], "won":false,
		"project_no":0, "deadline":0, "project_goal":0, "bonus":0, "penalty":0,
		"progress":0,"support":false,"completed":0,"cooldown":0,
		"player":"林小满","gender":0,"mode":0,"abilities":[0,0,0,0,0],"points":5,
		"growth":0,"rank":1,"badges":[],"company":"","job":"","clocked":false,"trial":false,
		"attended":false,"minute":0.0,"speed":1,"closed":0,"unread":false,"last":{},
		"base_pay":0,"perf_pay":0,"opening":850,"debt":5000,"prepaid":0,"arrears":0,
		"unpaid_interest":0,"late_principal":0,"deadline_cash":0,"deposit":0,"deposit_floor":0,
		"teamwork":0,"dismissed":0,"attempts":0,"challenge_score":0,"sprint":false}
	state.merge(extra())
	return state

static func extra() -> Dictionary:
	return {"track":"","skills":{"coding":0,"architecture":0,"team":0},"handover":false,
		"trained":false,"team_help":false,"last_switch":0,"headhunt":{},"headhunted":[],
		"premium":0,"last_ending":"","resume_level":0,"resume_track":"","resume_xp":0,
		"rival_day":0,"rival_win":false,"spotlight":0,"shifted":false,"patch":false}
