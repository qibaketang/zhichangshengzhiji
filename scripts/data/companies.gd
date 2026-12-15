extends RefCounted

const IDS = ["yunfan","xinghuo","yuanwan"]
const NATIVE = ["dev","design","finance"]
const OPENINGS = [["dev"],["dev","design"],["dev","finance"]]
const PROFILES = [
	["成长型","620 人","工作额外获得 1 点专业"],
	["精品型","180 人","工作少耗 4 体力，达标恢复 10 心情"],
	["大型","2600 人","高薪高指标，攻坚绩效额外 +5"]]

const FIRMS = [
	["云帆科技", "软件研发", 3650, 2, "参与产品迭代，每次专注开发多得 1 点专业。", "解决工单", "专注开发", "技术"],
	["星火创意", "品牌设计", 3300, 2, "重视灵感，工作更轻松，交付后心情 +10。", "客户提案", "设计海报", "创意"],
	["远湾资本", "投资分析", 4800, 3, "高薪高压，交付标准更高，每次攻坚多得 5 绩效。", "业务研判", "整理报表", "投资"]
]

static func available(index:int,job:String) -> bool:
	return index in range(IDS.size()) and job in OPENINGS[index]
