# 都市职场逆袭记

Godot 4.7.2 纯 GDScript 单机经营游戏，当前版本 0.1.0。用 Godot 打开 [project.godot](project.godot) 后按 F5。游戏从街区直接开始，操作和经济规则见 [试玩说明](docs/试玩说明.txt)。

## 设计与研发

首版设计与当前可玩的 v0.1.0 原型分开记录。文档中的目标功能仍在规划中。

- [游戏设计文档 GDD v1.1](docs/游戏设计文档.md) 整理从负债失业到单项逆袭或全面成功的玩法，涵盖六职业与五种独立结局。
- [首版设计问答记录](docs/设计问答记录.md) 按题号保留 49 项决定和第 50 题的暂缓状态。
- [开发路线图](docs/开发路线图.md) 对照原型列出缺口及「晴湾第一个月」的开发顺序与验收方式。
- [经济与资产设计](docs/经济与资产设计.md) 说明月度工资、债务危机和财务自由的设计口径及待测算例。
- [历史首周体验与验收](docs/首周体验与验收.md) 保留 v0.1.0 日薪制的回归案例。

![晴湾市街区](docs/town.png)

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
| scripts/career.gd | 行动与结算、晋升、项目、失败与胜利条件 |
| scripts/content.gd | 三份工作、21 道业务题、10 组事件、职级数据 |
| scripts/world.gd | 街区、办公室和公寓的通行范围、交互点、角色动画及昼夜 |
| scripts/ui.gd、panels.gd | 即时绘制的 HUD、弹窗与按钮 |
| scripts/pixels.gd | 逐像素绘制角色及图标，按职级改变服装 |
| assets | 游戏实际使用的三张场景图、字体、音乐与音效 |
| docs | 实机截图、[美术提示词与署名](docs/资源记录.md)、许可文件 |
| tools/music.py | 用 Python 标准库从项目根目录合成游戏音频 |

## 测试与打包

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --script res://tests/check.gd
& $godot --headless --path . --script res://tests/gdd_examples.gd
python tests/gdd_tables.py
& $godot --path . --script res://tests/input.gd
& $godot --path . --resolution 1536x864 --script res://tests/screens.gd
& $godot --headless --path . --export-release 'Windows Desktop'
```

规则测试每条职业路线跑 21 个随机种子，覆盖通关、两种失败、周末、跨周项目、重复发薪、存档回读及备份恢复。输入测试在引擎视口派发鼠标和键盘事件。截图测试向 dev 目录写入各界面 PNG。测试使用独立临时存档或禁用存档，不接触玩家存档。

仅最后一步导出需要 Windows 模板。将 Godot 4.7.2 官方模板包中的 `windows_release_x86_64.exe` 放入 `dev/`，或安装对应版本的标准导出模板后清空预设里的自定义模板路径。导出后可运行 `release/都市职场逆袭记.exe`。打包时将 `docs/` 下的试玩说明及许可文本一同复制到发布目录。仓库不包含导出模板、可执行程序或压缩包。

## 当前边界

本版可从首次入职玩到合伙人。签约后本局不可跳槽，入职三家公司使用同一套办公室背景。项目共有 12 个题材，按标准及重点两种规则结算。游戏只有一个本地进度，尚未对接 Steam 服务，没有进行商店提交。测试覆盖本机 Windows 环境和固定测试策略，仍需通过玩家试玩评估长期难度和题目重复率。
