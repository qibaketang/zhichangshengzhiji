# 都市职场逆袭记

Godot 4.7.2 纯 GDScript 单机经营游戏，当前版本 0.14.0。用 Godot 打开 [project.godot](project.godot) 后按 F5。从负债失业开始，在晴湾市面试、打卡、领到第一份月薪，逐步还清欠款，挑战行业传奇或合伙人。操作和经济规则见 [试玩说明](docs/试玩说明.txt)。

## v0.14.0 今晚住哪儿

先从标题进入「云帆科技 / 生存试点」。[搬进日租单间](docs/neighborhood/intro.png)那天，手头有 286 元。第一晚 78 元，第二晚还有 300 元到期，工资第七晚才到账。去罗记煮几碗面换一顿员工餐，还是等到傍晚去蓝鲸调饮？第一次发薪后，可以把一晚一晚的房钱换成[七晚月租](docs/neighborhood/housing.png)，最后买下自己的公寓。

![乔一川和方角棋牌室](docs/neighborhood/host1.png)

- **给晚上留点时间。** 每小时自然走时 90 秒，24 点结束一天。云帆初期处理工单和攻坚各用两小时。按 N 看睡前账单和明早状态。去听潮公园[露宿](docs/neighborhood/camp.png)省下当晚日租，但会影响恢复，下雨更伤身体。
- **走进街坊的生活。** 五个人各有一段可以隔天继续的故事。开口前可以先看他们的喜好。试点可从背包[送礼](docs/neighborhood/gifted.png)，按 T 看[街坊手记](docs/neighborhood/neighbors.png)。公园[散步](docs/neighborhood/walk.png)时还会碰到七种小事。
- **下班后亲手做一班。** 罗记饭店同时看三口锅，蓝鲸酒吧需要[选料和控制液面](docs/neighborhood/mix.png)。按完成量和合格数拿钱，Esc 可提早结算。跑单要回站取货，每天最多三趟。两种旅程的烤串售价均为 14、15、17 元。
- **休息也有玩法。** 找乔一川玩二十一点、五子棋、[六杆清台](docs/neighborhood/pool.png)或水果老虎机。去好运彩票店找宋扬，拖动鼠标[刮开票面](docs/neighborhood/scratch.png)，也可以聊聊他正在画的[那本漫画](docs/neighborhood/comic.png)。所有玩法仅使用游戏内现金。

![罗记饭店后厨实机画面](docs/neighborhood/cook.png)

存档格式升级到版本 8。已计入本月旧约租金的存档沿用旧约到发薪夜，在途订单、在营摊位和试点班次可继续。**以下按版本记录开发过程，历史截图和旧版价格仅作对照。** 当前数值见[经济与资产设计](docs/经济与资产设计.md)，美术与生成提示词见[街区美术记录](docs/街区美术提示词.md)。

## v0.13.0 跑单、夜市与街区事件

下班后打开手机的[兼职大厅](docs/jobs/hall.png)，把往返时间、体力和手头现金一起算进去。云帆试点每天只有一份外快名额，标准旅程可以分别跑一次单、摆一次摊。

- **先看路线再取货。** 到滨海公园的[跑单站](docs/jobs/station.png)选单。按 J 查运单，按 M 找下一站。走到[收件人](docs/jobs/street.png)身边按 E，每站签收就入账。连送中途可选[加单](docs/jobs/handoff.png)，最后一站能帮忙赚小费。
- **进多少、卖多贵、什么时候收摊。** 海湾街 17 点开市，最晚 21 点开摊。[看客流和回本量](docs/jobs/plan.png)，按小时决定[售价和出餐方式](docs/jobs/round2.png)。收摊时看[盈亏和流失的顾客](docs/jobs/results.png)，下一晚再改进。按 Esc 可退回未开卖的整箱，营业后可提前收摊。
- **当天的城市消息有实际影响。** 雨天配送有补贴，夜市要少压货。按 O 看招工，到场选择[整班或短班](docs/jobs/local.png)。[偶遇](docs/jobs/event.png)会检查地点、时间和刚做的事，按 Esc 可婉拒。
- **进度兼容。** 版本 7 存档保留旧档配送剩余的约定收入。更新前尚未结束的备餐班可按原玩法收尾一次。新开的夜市使用按轮经营。

## v0.12.0 云帆试点 · 进店购物

![梧桐便利店实机画面](docs/retail/9.png)

- 从家门口向右走，到梧桐便利店。上班时也能去[云帆科技旁的便利店](docs/retail/10_street.png)。[海湾超市](docs/retail/11.png)比便利店多十种商品，有单独的[生鲜区](docs/retail/fruit.png)。
- 用 WASD 移动，靠近[货架](docs/retail/shelf.png)按 **E** 选购，或者直接点击货架。进店按 **B** 查看购物篮，找[店员](docs/retail/till.png)确认付款，拿到[小票](docs/retail/receipt.png)。按 **I** 从[背包](docs/retail/bag.png)取用已付费的商品。
- 购物篮与背包分别限 12 件。未结账离店会确认是否放回商品。旧试点存档会自动补上空背包。

## v0.11.0 街区出行与生活服务

- **出行**　按 **M** 打开[地图](docs/streets/transit.png)，步行去目的地或本街公交站。到[站牌](docs/streets/station.png)选下车站，每跨一站 2 元、6 分钟。下车停在目标街区的站牌旁。
- **云帆试点**　到[便利店](docs/yunfan/store.png)购物。现金不足 8 元且背包里没有能充饥的食品时，每天可在收银台领一次[街坊爱心餐](docs/yunfan/aid.png)。在公司茶水间休息，到滨海公园[社区门诊](docs/yunfan/clinic.png)看诊。
- **任务和人物**　左上角同一张卡显示体力、心情、饱腹和健康。[今日任务](docs/yunfan/agenda.png)只保留当前建议，关掉就能自由行动。[周末现金告急时](docs/yunfan/lowgoal.png)可先查看周转方案，选好再确认。

## v0.10.0 云帆科技 · 今日任务与快速工单

打开[今日任务](docs/yunfan/agenda.png)或按 **J**，查看打卡、底薪、达标奖励和下一次晋升的进度。金色按钮可以导航到公司、走到工位或查看当前最紧迫的事。开工前可预览体力、饱腹和工单数量。

[发布台](docs/yunfan/desk.png)每单都按上方数字顺序操作，点错只重试当前一步。完成 2 单可按 **Enter** [收工结算](docs/yunfan/pay.png)，计整班游戏时间。完成所有订单立刻结算。按 **Esc** 可[暂停、放弃本班或保存离开](docs/yunfan/exit.png)。

## v0.9.5 办公室同事自由走动

[办公室同事](docs/office/department.png)会自己选目的地，走一段、停一会儿，遇到玩家或其他同事会停让或换方向。玩家可以从同事身前绕过。鼠标移到同事或姓名上时，对方会短暂停步，方便点击对话。

## v0.9.3 云帆科技 · 功能开发

![云帆科技工位](docs/fishing/office.png)

打卡后选择第一项「功能开发」，查看[工作说明](docs/fishing/brief.png)。按需求编写代码，进度满 100 后自动提交，计入[今日交付](docs/fishing/after_work.png)。每次占用 2 个游戏小时，每天一次。第二项「处理工单」按顺序连接模块。

从标题点 **功能开发** 或传入 `-- --fish` 可自由试玩，不写存档。按住鼠标左键或空格[推进任务](docs/fishing/play.png)，松开切回[工作界面](docs/fishing/work.png)。连续按住 2、4、6、8 秒逐档提速，连击最高 3 倍。回头率 40% 时，每秒得分额外增加 40%。[回头率满格](docs/fishing/max_risk.png)时，每秒得分翻倍，下一次判定必定回头。累计 100 点即[完成交付](docs/fishing/win.png)，一局约 1 分钟，无倒计时和超时惩罚。

领导背对时，[竖柱](docs/fishing/red.png)显示下一秒的回头概率。[侧身](docs/fishing/glance.png)后，他可能[抬眼看别处](docs/fishing/feint.png)，也可能[向电脑探身](docs/fishing/turn.png)。赌中假回头可以[保住连击](docs/fishing/kept.png)，但回头率也会保留。少数时候他会[直接探身](docs/fishing/snap.png)，只留 0.16～0.22 秒。柱子变红前松手更稳。他看清屏幕时仍未松手，或检查中点一下，都会[导致检查失败](docs/fishing/caught.png)。

提前切回工作会触发[得意表情](docs/fishing/cover.png)和[偷笑](docs/fishing/proud.png)。领导真正看向屏幕时竖柱才清零，累计得分保留。等检查结束再按，有两秒安全期。Esc 或切出窗口暂停。

## v0.7.0 云帆科技生存试点

![研发班次](docs/yunfan/desk.png)

在标题页点 **云帆科技 / 生存试点** 或传入 `-- --yunfan`。选[普通难度](docs/yunfan/menu.png)立即入职，也可自建角色。按 **M** 去公司，11 点前打卡。按 **F** 看急单，去便利店[选餐](docs/yunfan/food.png)，按 **B** 查账。按 **1～5** 或点击卡片连接模块。空格暂停或继续。街区时间可选 1、2、4 倍。

普通难度开局 720 元，创业债务 22,000 元。第 2 天付 600 元本金，第 4 天交租 1,250 元，工资第 7 天才到账。用加班、[配送](docs/jobs/street.png)、咖啡店顶班和[夜市](docs/jobs/round2.png)补缺口。攒够 1,680 元可买[电动车](docs/yunfan/ride.png)。

试点仅开放云帆科技，存档为 `yunfan_pilot.save`，保留一份备份。标准旅程和原有四个体验入口沿用原规则。试点从角色创建或普通开局开始，已有旅程不会自动转入。详细规则见[游戏设计文档](docs/游戏设计文档.md)。

## v0.6.0 职场风云

![办公室里的三位同事](docs/office/department.png)

点标题页的 **职场风云** 直接参加[第 3 天早上九点的晨会](docs/office/brief.png)。手头 420 元，明晚交租，两晚生活费合计 100 元，缺口 680 元。选择独揽 2,000 元急单、和林朵平分奖金，或婉拒后自己找赚钱的机会。第 5 天早上可以[看结果](docs/office/rent_paid.png)、重试或继续经营。体验不写入存档。

正式旅程里到公司打卡，按 **F** 打开[部门动态](docs/office/staff.png)。点同事交流，12 点后处理[午间消息](docs/office/news.png)，17 点决定是否加班。每家公司的信任分别保留。升职可解锁独立工位、专家评审或[调度下属](docs/office/delegate.png)。第 3 级起可自愿押半个月工资挑战升级版急单。按 **P** 看项目，**B** 核对付款期限。

## v0.5.0 沿街漫步

![晴湾市街区地图](docs/streets/transit.png)

标题选 **街区漫游** 直接散步，不写入正式进度。按住 A、D 或左右键，Shift 跑步，镜头跟随角色。走到街头进入相邻街区。点建筑自动走到门前，站在门前按 E 互动。按 M 查看所有地点和预计到达时间。

| 从西往东 | 地点 |
| --- | --- |
| [梧桐里](docs/streets/lane.png) | 我的公寓、海风咖啡馆 |
| [商务街](docs/streets/dusk1.png) | 云帆科技、星火创意、远湾资本 |
| [滨海公园](docs/streets/heading_east.png) | 海边球场、跑单站 |
| [海湾街](docs/streets/dusk3.png) | 夜市摊位、潮汐书屋 |

在[沿街车站](docs/streets/station.png)搭乘[晴湾公交](docs/streets/bus.png)，下车后自行前往目的地。步行免费，消耗的游戏时间取决于路程。自动步行可用方向键接管或按 Esc 停止。手机签约后选择通勤方式，到办公室才能打卡和使用熟练交付。

## v0.4.0 逆袭人生

![海湾街实机画面](docs/life/harbor.png)

在[标题页](docs/life/title.png)选 **房租挑战**，试着在交租前补上 630 元。按 O 看[今日机会](docs/life/rent.png)，B 看[现金流](docs/life/bank.png)。可以预支工资、接跨日委托、去滨海公园跑单，或在[夜市](docs/life/market.png)自己进货定价。睡醒后可[再试另一种办法](docs/life/rent_result.png)。体验模式不写入存档。

达标 3 天或升至第 3 级后可以直接完成日常交付。升到第 3 级，还能在普通委托和[垫资大单](docs/life/tender.png)之间选择。技术线加薪幅度随职位提高。用工资和经营收入积累资金，可在同一局继续达成[财务自由](docs/life/challenge_freedom.png)。

## 设计与研发

![职场逆袭 · 技术研发篇](docs/tech/title.png)

v0.3.0 开放研发职业线。点击标题页的 **晋升体验** 可以直接试选技术专家或技术主管，随时从设置重试，不占用正式存档。按 R 预览八级晋升路径，按 K 研修技能。按 T 用手机求职和接单，B 查账，G 查看目标。

![海景研发中心](docs/tech/preview.png)

[晋升路线](docs/tech/roadmap.png) · [分支选择](docs/tech/branch.png) · [链路联调](docs/tech/circuit.png) · [技能研修](docs/tech/skills.png) · [猎头邀请](docs/tech/jobs.png)

- [游戏设计文档 GDD v1.18](docs/游戏设计文档.md) 整理从负债失业到单项逆袭或全面成功的玩法，涵盖六职业与五种独立结局。
- [首版设计问答记录](docs/设计问答记录.md) 按题号保留 49 项决定和第 50 题的暂缓状态。
- [开发路线图](docs/开发路线图.md) 对照原型列出缺口及「晴湾第一个月」的开发顺序与验收方式。
- [经济与资产设计](docs/经济与资产设计.md) 说明月度工资、债务危机和财务自由的设计口径及待测算例。
- [历史首周体验与验收](docs/首周体验与验收.md) 保留 v0.1.0 日薪制的回归案例。

### v0.2.0 街区与首月体验回顾

![晴湾市街区](docs/month/town.png)

[创建角色](docs/month/creator.png) · [手机](docs/month/phone.png) · [工位](docs/month/work.png) · [查账](docs/month/bank.png) · [晋升](docs/month/promoted.png) · [月报](docs/month/month.png)

## 本机运行

首次获取源码时，在 PowerShell 中执行以下命令。已有工作副本可直接进入项目根目录。将 `$godot` 设为本机 Godot 4.7.2 控制台程序的路径。

```powershell
git clone https://github.com/qibaketang/zhichangshengzhiji.git
Set-Location zhichangshengzhiji
$godot = 'D:\software\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --editor
```

默认分支为 `main`。可用 `git clone --branch v0.1.0 https://github.com/qibaketang/zhichangshengzhiji.git` 单独检出基线。提交时保留 Godot 的 `.uid`、`.import` 和 `.gdignore` 文件。构建产物、编辑器缓存和玩家存档留在本地。

## 代码与资源

| 位置 | 用途 |
| --- | --- |
| main.tscn | 主场景，使用 1536 × 864 等比适配 |
| scripts/game.gd | 输入、场景切换、弹窗流程、存读档、音频 |
| scripts/economy.gd | 时钟、分日账单、预支与短借、储蓄与基金、月结及财务自由 |
| scripts/life.gd、life_ui.gd | 每日邀约、交情、委托及财务界面 |
| scripts/neighborhood.gd、neighborhood_ui.gd、activities_ui.gd | 街坊对话、住房、心声和场地交互 |
| scripts/data/neighbors.gd、venue.gd、table_play.gd、venue_save.gd | 人物与故事、活动和结算、桌游规则与存档校验 |
| scripts/side_jobs.gd、side_ui.gd | 配送、经营、偶遇筛选及兼职大厅 |
| scripts/data/courier.gd、night_market.gd | 派单估时、报价、客流、补货与订单存档校验 |
| scripts/fishing.gd、fishing_ui.gd | 功能开发的计时、概率、判定、角色和动态屏幕 |
| scripts/yunfan.gd、shift_ui.gd | 云帆试点的生存经济、班次、配送、饮食及操作界面 |
| scripts/career.gd | 行动与结算、存档迁移、失败与胜利条件 |
| scripts/office.gd、office_ui.gd、data/team.gd | 公司团队、信任、跨日事件、普通项目及晨会急单 |
| scripts/advancement.gd | 技能、晋升、转线、猎头、跳槽和团队协助 |
| scripts/data/ | 角色初值、岗位、公司和任务配置 |
| scripts/content.gd | 配置引用、星期与 15 组生活和工作事件 |
| scripts/link_board.gd | 联调关卡生成、线路判定与修复 |
| scripts/actor_space.gd、world.gd | 角色站位与通行边界、室内移动、街景渲染与角色动画 |
| scripts/ui.gd、panels.gd、services.gd、front.gd、tech_ui.gd | 即时绘制的 HUD、弹窗与按钮 |
| scripts/data/city.gd、scripts/street.gd | 地点顺序、街口衔接、跟随镜头、路线与交通计费、昼夜切换 |
| scripts/pixels.gd | 逐像素绘制角色及图标，按职级改变服装 |
| assets | 游戏实际使用的标题画、四条街道的昼夜全景和室内背景、字体、音乐与音效 |
| docs | 实机截图、[美术提示词与署名](docs/资源记录.md)、许可文件 |
| tools/music.py、tools/fish_audio.py | 用 Python 标准库从项目根目录合成游戏音频 |

## 测试与打包

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --script res://tests/check.gd
& $godot --headless --path . --script res://tests/gdd_examples.gd
& $godot --headless --path . --script res://tests/routes.gd
& $godot --headless --path . --script res://tests/life.gd
& $godot --headless --path . --script res://tests/streets.gd
& $godot --headless --path . --script res://tests/actor_space.gd
& $godot --headless --path . --script res://tests/office.gd
& $godot --headless --path . --script res://tests/yunfan.gd
& $godot --headless --path . --script res://tests/retail.gd
& $godot --headless --path . --script res://tests/jobs.gd
& $godot --headless --path . --script res://tests/street_week.gd
& $godot --headless --path . --script res://tests/neighborhood.gd
& $godot --headless --path . --script res://tests/venue_week.gd
& $godot --headless --path . --script res://tests/fishing.gd
python tests/gdd_tables.py
& $godot --path . --script res://tests/input.gd
& $godot --path . --script res://tests/neighborhood_input.gd
& $godot --path . --resolution 1280x720 --script res://tests/neighborhood_screens.gd
& $godot --path . --resolution 1536x864 --script res://tests/screens.gd
& $godot --path . --resolution 1280x720 --script res://tests/yunfan_screens.gd
& $godot --path . --resolution 1280x720 --script res://tests/jobs_screens.gd
& $godot --path . --resolution 1280x720 --script res://tests/store_screens.gd
& $godot --path . --resolution 1280x720 --script res://tests/fishing_screens.gd
& $godot --path . --max-fps 60 --script res://tests/fishing_play.gd
& .\tools\build_windows.ps1 -Godot $godot
```

[街坊专项](tests/neighborhood.gd)覆盖两种存档、日租包月、露宿、送礼、隔天回访、桌游、兼职、活动中途读档与只结算一次。[餐饮首周](tests/venue_week.gd)分别以饭店和酒吧为主要外快，每个种子每天故意失手一份。[窗口输入](tests/neighborhood_input.gd)用键鼠事件验证地图、人物、刮票、物理运动和睡前确认。

[街区专项](tests/jobs.gd)检查派单截止、半途取消、签收、额外绕路、库存、经营预测、营业中读档和事件触发。[云帆首周实走](tests/street_week.gd)用两条路线各跑 24 个开局，计入街上移动、便利店购物、工位交付和夜间账单。

规则测试覆盖三家公司的研发双线及原有设计和金融岗位，每条路线跑 21 个种子，共 168 局。[生活与现金流测试](tests/life.gd) 使用四种策略各跑 24 个开局，另测夜市价格范围、逾期、大单违约、旧档过渡、六个月收支及合伙人后继续经营。另验算 768 个联调棋盘，覆盖通关、辞退与再就业、首次逾期到破产、救急还款、周末、跨周项目、重复发薪、存档回读及备份恢复。[街道测试](tests/streets.gd) 遍历标准旅程九个地点和四个公交站间的路线，检查转场、车费、时钟、暂停、读档及试点商店和门诊的位置限制。[角色移动测试](tests/actor_space.gd)覆盖自主走动、迎面停让、持续接触、斜向绕行、点击目标、不同帧率下的移动、上下班和旧档恢复。[职场测试](tests/office.gd)覆盖九名同事、分支后果、保证金、项目互斥及四条交租路线。[试点测试](tests/yunfan.gd)单独检查 72 个首周开局、班次恢复及两套存档隔离。[商店测试](tests/retail.gd)覆盖三家店的货架寻路、商品使用、付款、容量、未付款离店和存档恢复。[功能开发规则测试](tests/fishing.gd)检查四种操作策略各 1,000 局的通关率与时长、10,000 次回头分布、判定边界、离焦暂停和工资结算。[实时测试](tests/fishing_play.gd)需要桌面图形和音频输出，自动交替按鼠标和空格跑一局，检查不同状态的音效、动态伴奏及 Godot 总线峰值。输入测试在引擎视口派发鼠标和键盘事件。截图测试向 dev 目录写入各界面 PNG。测试使用独立临时存档或禁用存档，不接触玩家存档。

仅最后一步导出需要 Windows 模板。将 Godot 4.7.2 官方模板包中的 `windows_release_x86_64.exe` 放入 `dev/`，或安装对应版本的标准导出模板后清空预设里的自定义模板路径。构建脚本导入资源、运行规则测试并生成 `release/v0.14.0/都市职场逆袭记.exe` 和含许可文本与说明的 Windows 压缩包。仓库不包含导出模板、可执行程序或压缩包。

## 当前边界

技术研发已开放八级双线和转线，现有合伙人、行业传奇、财务自由三个结局。设计与金融沿用原版五职级及限时核对。其他职业、完整城市经济、跨公司社交网、后续结局和 Steam 服务尚未开放。

标准旅程进度写入 `office_days.save`，无本版进度时可选择继承 v0.5.0 的 `streetlife.save` 或 v0.4.0、v0.3.0、v0.2.0 或 v0.1.0 旧档，不改原文件。旧研发主管、总监、合伙人分别映射到管理线 5、7、8 级。已有工资和未决事件保留。v0.3.0 及更早版本的旧档月中过渡到 7 日再结算，之后采用分日账单。标准旅程与云帆试点各有一个存档位。测试覆盖本机 Windows 环境和自动策略，仍需玩家体验反馈。
