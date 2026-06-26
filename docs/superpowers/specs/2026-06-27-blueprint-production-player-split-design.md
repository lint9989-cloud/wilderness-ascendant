# 蓝图建造、炼丹锻造生产与玩家脚本拆分设计

日期：2026-06-27

## 目标

这一阶段把上一版“建筑目录已经存在，但建造仍偏调试快捷键”的状态，推进到正式可玩的营地建造流程。玩家不再通过 `1-7` 数字键直接建造，而是在建筑 UI 中选择建筑，进入蓝图模式，再在地图上确认摆放。第一版暂不实现旋转，所有建筑使用目录中的默认占地。

同时补上炼丹炉和锻造台的实际生产逻辑。第一版生产不做复杂队列、失败率、火候、品质和倒计时，先实现“在对应建筑附近或通过对应生产界面选择配方，立即消耗材料并产出物品”的可测试闭环。

本阶段还要拆分 `GamePlayer.gd` 中已经膨胀的输入、采集和建造交互，让玩家脚本重新回到“玩家状态与对外接口”的核心职责。

## 已确认的交互决策

- 建造采用建筑 UI 选择，不再使用 `6`、`7` 等数字键建造。
- 点击建筑 UI 中的建筑项后进入蓝图模式。
- 蓝图跟随鼠标所在逻辑格，或在没有鼠标坐标的测试环境中使用明确传入的格子。
- 左键确认建造。
- 右键或 `Esc` 取消蓝图。
- 本阶段不考虑旋转，也不预留玩家操作旋转键。
- 建筑仍使用 `BuildingCatalog` 中的默认 `footprint`。
- 炼丹/锻造生产逻辑采用本设计中的第一版即时生产方案。
- `assets/guge` 是测试素材，可以从项目中删除。

## 建造系统设计

### 运行流程

玩家打开建筑 UI 后，建筑菜单显示可建造项目、解锁状态、材料需求和当前材料数量。点击一个可用建筑项时，`BuildingConstructionController` 进入蓝图模式，记录当前选中的 `building_id`。

蓝图模式下，系统每帧根据鼠标位置换算逻辑格，并调用 `BuildingPlacementValidator` 判断该格是否合法。合法时蓝图显示绿色半透明占位，不合法时显示红色半透明占位，并在 UI 中显示失败原因，例如材料不足、未解锁、地形不可放置、占地被占用。

左键确认时，建造控制器调用现有的材料消耗和放置逻辑。成功后创建建筑实例、标记逻辑占地、退出蓝图模式。失败时保留蓝图模式，玩家可以换位置继续放。

右键或 `Esc` 取消时，清空当前蓝图并隐藏预览，不消耗任何材料。

### 组件边界

- `BuildingMenuHud` 负责显示建筑列表、材料状态、选择建筑，不直接放置建筑。
- `BuildingConstructionController` 负责蓝图状态、确认/取消、材料消耗、调用放置层。
- `BuildingPlacementValidator` 继续只做地图合法性判断，不读取 UI，也不实例化节点。
- `WorldBuildingLayer` 继续只负责根据建筑 id 实例化建筑场景。
- 新增 `BuildingBlueprintPreview` 或等价脚本，专门绘制蓝图半透明占位。

### 错误处理

建筑 id 不存在、境界未解锁、地图缺失、材料不足、占地不可用都会返回明确错误字符串。UI 只读取这些错误并转为提示，不在 UI 中重复判断核心规则。

第一版蓝图确认失败不会退出蓝图模式，避免玩家每次选错格子都要重新打开 UI。

## 炼丹与锻造生产设计

### 第一版生产原则

炼丹/锻造先采用即时生产，目标是让建筑有实际用途，而不是先做复杂小游戏。生产配方与普通制作配方分离，避免 `PlayerCraftingSystem` 继续膨胀。

新增生产目录：

- `ProductionRecipeDefinition`：生产配方数据，包含 id、显示名、所属建筑、分类、输入材料、输出物品、输出数量、解锁境界。
- `ProductionCatalog`：返回全部生产配方，并按建筑 id 查询可用配方。
- `ProductionController`：读取玩家背包和建筑可用性，执行生产。

### 第一批配方

炼丹炉配方：

- `minor_healing_pill`：草药 2、灵露 1 -> 小还丹 1，用于恢复生命。
- `dao_heart_pill`：灵草 2、鬼火草 1、灵石碎片 1 -> 定心丹 1，用于恢复道心。
- `bigu_pill`：灵草 2、灵露 2、浆果 2 -> 辟谷丹 1，先作为物品产出；真正的金丹辟谷规则后续接入。

锻造台配方：

- `iron_axe`：铁矿 3、木材 2、草绳 1 -> 铁斧 1。
- `iron_pickaxe`：铁矿 4、木材 2、草绳 1 -> 铁镐 1。
- `sword_blank`：铁矿 6、残剑碎片 1、灵石碎片 1 -> 剑坯 1。

加工材料可以继续由普通制作或简易工坊后续承担；本阶段只保证炼丹炉和锻造台的第一批核心产出跑通。

### 生产界面

第一版可以复用建筑 UI 右侧或新增轻量生产 HUD。为了控制范围，优先新增独立 `ProductionMenuHud`：

- 靠近或选中生产建筑后显示可用配方。
- 显示配方输入材料、当前拥有数量和输出。
- 点击“生产”后调用 `ProductionController.produce_recipe(recipe_id)`。
- 材料不足、建筑不存在、境界不足时按钮禁用或给出提示。

如果当前还没有“选中建筑”的交互，第一版允许生产 HUD 直接读取玩家附近一定范围内是否存在对应建筑。这样不会阻塞生产系统落地。

## `GamePlayer.gd` 拆分设计

`GamePlayer.gd` 当前包含移动输入、调试输入、吃食物、采集、制作、营火放置、建筑快捷键、地图限制和绘制，已经超过项目规则建议的 400 行。拆分只针对本阶段会碰到的职责，不做无关重构。

### 保留在 `GamePlayer.gd`

- 玩家基础状态：生存数值、背包、制作系统、魔念状态。
- 对外 API：`get_inventory()`、`get_survival_stats()`、`get_demon_state()`、`record_human_refinement()` 等。
- 世界生成后的出生点定位。
- 玩家绘制 `_draw()`。
- 输入锁接口。

### 新增/拆出脚本

- `PlayerInputController`：处理移动方向、吃食物、交互键、UI 锁状态下的输入抑制。
- `PlayerGatheringInteractor`：查找最近可采集资源并执行采集。
- `PlayerBuildingInteractor`：处理建造控制器调用、旧营火物品兼容、建造结果消息。

拆分后 `GamePlayer.gd` 通过组合对象或子节点调用这些交互器。交互器不直接持有地图生成逻辑，除非它只读取玩家已经暴露的接口或场景路径。

### 兼容策略

现有测试和 HUD 已经依赖 `GamePlayer` 的一些公开方法，本阶段保留这些方法签名。内部实现可以转发给新交互器，例如：

- `gather_nearest_resource()` 转发给 `PlayerGatheringInteractor`。
- `build_catalog_building()` 转发给 `PlayerBuildingInteractor`。
- `place_campfire()` 保留兼容，但不再作为主要建造入口。

这样能减少一次性破坏 UI、教程和测试的风险。

## 场景树变化

预计在 `scenes/map/game_map.tscn` 中新增或调整：

- `BuildingBlueprintPreview`：`Node2D`，显示当前蓝图占位。
- `ProductionController`：`Node`，执行炼丹/锻造生产。
- `ProductionMenuHud`：`CanvasLayer`，显示生产配方。
- `GamePlayer` 下新增 3 个玩家交互子节点，用于承载拆分后的输入、采集和建造交互：
  - `PlayerInputController`
  - `PlayerGatheringInteractor`
  - `PlayerBuildingInteractor`

## 导出变量变化

预计新增导出变量：

- `BuildingConstructionController.blueprint_preview_path`
  - 在编辑器中指向 `../BuildingBlueprintPreview`。
- `BuildingMenuHud.player_path`
  - 在编辑器中指向 `../GamePlayer`，用于读取背包材料状态和输入锁。
- `BuildingMenuHud.blueprint_preview_path` 或通过控制器间接读取，不重复持有地图逻辑。
- `ProductionController.player_path`
  - 指向 `../GamePlayer`。
- `ProductionController.building_layer_path`
  - 指向 `../BuildingLayer`。
- `ProductionController.cultivation_controller_path`
  - 指向 `../CultivationController`。
- `ProductionMenuHud.production_controller_path`
  - 指向 `../ProductionController`。
- `ProductionMenuHud.player_path`
  - 指向 `../GamePlayer`。

所有导出变量都只用于节点引用，不承担游戏规则数据。

## 测试标准

新增或扩展 Godot 无头测试：

- 蓝图建造测试：
  - 从建筑 UI 或控制器选择建筑后进入蓝图模式。
  - 左键确认等价调用能成功建造。
  - 右键或 `Esc` 取消不消耗材料。
  - 不合法格子确认失败且不消耗材料。
  - 成功后逻辑占地被标记。

- 建筑 UI 测试：
  - 不再显示 `6/7` 数字键建造提示。
  - 建筑按钮能选择目标建筑。
  - 材料不足或境界不足时显示不可用。

- 生产测试：
  - 炼丹炉配方只能由炼丹炉生产。
  - 锻造台配方只能由锻造台生产。
  - 成功生产消耗材料并添加产物。
  - 材料不足、建筑缺失、境界不足时不会消耗材料。

- 玩家拆分回归测试：
  - 采集、吃食物、制作、旧营火兼容、建造公开方法仍可调用。
  - `GamePlayer.gd` 行数降到 400 行以内。
  - 新增脚本保持单一职责，单个脚本尽量不超过 400 行。

## 暂不实现

- 建筑旋转。
- 生产倒计时。
- 炼丹火候小游戏。
- 锻造品质和随机词条。
- 自动生产队列。
- 队友生产岗位。
- 建筑升级。
- 辟谷丹的完整金丹境长期饥饿规则。

## 验收结论

本阶段完成后，玩家应能通过正式 UI 选择建筑并用蓝图确认建造；炼丹炉和锻造台不再只是目录里的建筑，而能生产第一批丹药和锻造品；`GamePlayer.gd` 不再承载全部交互细节，为后续蓝图、生产、队友岗位和更多角色路线留出空间。
