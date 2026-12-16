extends RefCounted

const COMMON = ["实习生","初级工程师","工程师","高级工程师"]
const PATHS = {
	"expert":["技术专家","资深专家","首席架构师","行业传奇"],
	"lead":["技术主管","技术经理","技术总监","合伙人"]}
const INCREASE = [0,1350,3850,7350,12350,21350,36350,76350]
const BONUS = [120,160,210,280,370,480,650,900]
# Performance, professional experience, reputation, specialist skill level.
const DEV_GOALS = [[70,5,55,0],[110,12,60,0],[155,21,65,0],[190,30,68,1],
	[235,42,72,2],[300,55,77,3],[385,70,82,4]]
const SKILLS = ["coding","architecture","team"]
const LABELS = ["编程","架构","协作"]
const THRESHOLDS = [0,8,24,48,80,128]
const COURSES = ["结对编程","系统设计","跨组沟通"]
const JOBS = {
	"dev":["技术研发","开发功能","技术评审"],
	"design":["品牌设计","设计海报","客户提案"],
	"finance":["投资分析","整理报表","业务研判"]}
const ROLES = ["实习生", "专员", "主管", "总监", "合伙人"]
const GOALS = [[85,6,55],[165,15,60],[260,28,70],[390,45,80]]

static func role(index:int,track:String,job:String="dev") -> String:
	if job!="dev": return ROLES[index]
	if index<4: return COMMON[index]
	return PATHS[track][index-4] if PATHS.has(track) else "选择发展方向"

static func skill_level(points:int) -> int:
	var rank=0
	while rank<5 and points>=THRESHOLDS[rank+1]: rank+=1
	return rank

static func bump(index:int,job:String) -> int:
	return INCREASE[index] if job=="dev" else 600*index
