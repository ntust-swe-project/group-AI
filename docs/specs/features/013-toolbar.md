---
feature: 013-toolbar
owner: 組員 A
status: approved       # draft | approved | done
vision-refs: ["3.2", "3.3"]
---

# 013 — 下方工具列與框選

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

拆除、取消藍圖、修理、改優先度目前都要先點一座設施、再按資訊面板上的鈕，一次只能處理一座（004 驗收時就記下「拆除很卡」）。本 feature 把這四類操作移到**畫面下方正中央的工具列**：選一個工具，在地圖上拖一個方框，框到的設施一次套用。版面參考殖民地模擬類型常見的「下方工具列」，不沿用任何作品的圖示、外觀或名詞（`VISION.md` §2）。

同時拿掉 002 的右鍵「指派工作」。殖民者只會自己接建造、生產、修理、補給；玩家改用優先度影響先做什麼（`VISION.md` §3.2 的間接控制）。組員 A 2026-12-24 決定，已知道這樣做之後，玩家再也不能直接下指派；SC4 的搶占由建造、生產、修理的優先度繼續承擔。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 下方正中央一條工具列：拆除、取消藍圖、修理、取消修理、優先度（旁邊有 1–5 選單，**預設 3**，Q4）。一次最多選中一個工具。再按一次同一個工具、按右鍵或 Esc 就離開。選工具時關掉建造選單、停止放置；開始放置藍圖或按「建造」時離開工具 | 組員 A 2026-12-24；Q4 |
| R2 | 選中工具時，在地圖上按住左鍵拖曳會畫出一個以格子為單位的虛線方框，放開就套用到**有任何一格在框內**的每座設施；只點一下等於框一格。套用後工具仍選中（同 004 R2 的連續放置）。工具選中時左鍵不選人也不選設施 | 組員 A 2026-12-24；I1、I2 |
| R3 | 各工具套用到哪些設施，**其餘一律不動**：**拆除**：已完工的，含故障與修理中，照 005 R8、011 R4 不退材料。**取消藍圖**：藍圖，全退。**修理**：故障、還沒下單的，每座材料 10（011 R1）。**取消修理**：已下單的，全退。**優先度 N**：藍圖改建造優先度；修理中的改修理優先度；完工、沒故障的生產設施（含暫停中）改生產優先度 | 004 R8；005 R6、R8；011 R1、R2、R4；I3 |
| R4 | 方框平常是藍色。選「修理」時，如果框內要修的總材料超過庫存，方框變紅色；這時放開，**一座都不修**、材料不動 | 組員 A 2026-12-24；Q1 |
| R5 | **取代 004 R8、011 R5 的面板按鈕**：資訊面板拿掉拆除、取消藍圖、修理、取消修理鈕和優先度選單。原本會顯示優先度的狀態（藍圖、生產中、修理中）改成一行唯讀文字「優先度 N」（Q2）。「暫停生產」留在面板 | 004 R8；011 R5；Q2 |
| R6 | **取代 002 R1、R6、R7 的右鍵選單與指派子選單**：右鍵在地圖上不再開選單，只用來離開放置或工具。刪掉右鍵選單、指派選單的場景、腳本與測試。指派的邏輯（`AssignmentBoard`、`TaskQueue`）保留，因為建造、生產、修理、補給都還在用。殖民者面板的工作清單照舊 | 組員 A 2026-12-24 |
| R7 | 「框到哪些設施、各自怎麼套用」是純邏輯，不繼承 `Node`。工具列套用 012 的 UI 樣式 | `SYSTEM.md` S1；012 R9 |
| R8 | **取代 004 R1 的位置**：「建造」併進工具列，放在最左邊。類別往上展開，設施清單在類別右邊（Q3 改答）。建造選單的分類、圖示、付不起變灰照 004、005、012 不變 | 004 R1；組員 A 2026-12-24；Q3 |
| R9 | 地圖上每張藍圖底部畫一條進度條（0% 也畫），長度是建造進度，跟著建造即時更新；完工後消失 | 004 R6；組員 A 2026-12-24；I4 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 一個框裡同時有藍圖、完工設施、故障未下單、修理中、生產中、暫停中的生產設施、睡眠艙：每個工具選中的設施正好是 R3 列的那些；方框只碰到設施的一格也算 | R2、R3 | GUT |
| A2 | 套用：拆除不退材料；取消藍圖全退；修理每座扣 10、設施變成待修；取消修理全退；優先度 N 寫到 R3 指定的那一種優先度。修理總額超過庫存時回報「不足」，套用後什麼都沒變 | R3、R4 | GUT |
| A3 | 主場景：選工具會關掉建造選單、停止放置；開始放置會離開工具；從格 a 拖到格 b 套用到框內的設施；單點套用一格；套用後工具仍選中；Esc、右鍵、再按同一工具都會離開；工具選中時左鍵不打開資訊面板；修理不足時方框是紅色 | R1、R2、R4 | GUT |
| A4 | 資訊面板沒有拆除、取消藍圖、修理、取消修理鈕和優先度選單；藍圖、生產中、修理中顯示「優先度 N」，數字跟著工具列改；「暫停生產」照常 | R5 | GUT |
| A5 | 右鍵地板不會開任何選單；場景裡沒有右鍵選單和指派選單；工具邏輯的 class 不是 `Node`；其餘 001–012 的測試全過（測已移除 UI 的測試跟著改或刪） | R6、R7 | GUT |
| A6 | 執行遊戲：蓋幾座設施，各用一次拖曳方框拆除、取消藍圖、修理、取消修理、改優先度，看結果和面板文字；材料不夠時修理方框變紅，放開沒有東西被修 | R1–R5 | 手動 |
| A7 | 「建造」是工具列的第一個按鈕；按下展開類別、選類別列出設施、選設施開始放置，004、005 的建造選單測試照過；選著工具時按「建造」會離開工具 | R1、R8 | GUT |
| A8 | 每張藍圖都有一條進度條，長度等於 `progress_of`；進度改變時地圖重畫；完工、取消後沒有進度條 | R9 | GUT；手動：看著殖民者蓋，進度條變長 |

### 不做什麼

- 圖示按鈕與快捷鍵（工具列只用文字）；拖曳時預先標出會被套用的設施；框選殖民者
- 「暫停生產」移進工具列；一次指派給多人；任何形式的玩家直接指派
- 改 004–012 的邏輯行為（R3 只呼叫既有的 `Construction`、`Production` 方法）；改 `project.godot` 共用欄位
- 修理進度條、生產進度條（只做藍圖，R9）；進度條上的百分比文字

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 框選修理但材料不夠全修時怎麼辦？ | 組員 A | 已答：方框變紅，放開一座都不修（R4） |
| Q2 | 面板還要不要顯示優先度？ | 組員 A | 已答：唯讀文字「優先度 N」（R5） |
| Q3 | 工具列放哪？ | 組員 A | 已答：下方正中央；2026-12-24 改為「建造」也併進工具列最左邊（R8） |
| Q4 | 優先度工具預設幾級？ | 組員 A | 已答：3（R1） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 設施只要有一格在框內就算框到 | INV | 納入（R2） | 多格設施（睡眠艙 1×2）要整座框進去才算會很難點 |
| I2 | 套用後工具仍選中，右鍵或 Esc 才離開 | INV | 納入（R2） | 和 004 的放置模式一致 |
| I3 | 拆除也套用到故障和修理中的設施 | INV | 納入（R3） | 011 R4 本來就允許修理中拆除 |
| I4 | 進度條貼在藍圖底部內側、4 px 高，空的部分是深色、已完成部分用綠色 `MAP_OK`；0% 也畫，看得出是藍圖 | INV | 納入（R9） | 不擋設施圖，和 012 地圖配色一致 |

## Plan

### 方案

- **邏輯**：新增 `FacilityTool`（`RefCounted`）。`enum Tool { DEMOLISH, CANCEL, REPAIR, CANCEL_REPAIR, PRIORITY }`。`targets(tool, construction, rect: Rect2i) -> Array[Facility]` 照 R3 篩選，用 `cells_for()` 判斷有沒有一格在 `rect` 裡。`repair_cost(...)`、`can_apply(...)` 處理 R4。`apply(tool, rect, priority)` 呼叫既有的 `cancel`、`Production.demolish`、`repair`、`cancel_repair`，以及 `Construction.set_priority`、`Production.set_priority`、`set_repair_priority`。優先度的分流照搬 `main._on_facility_priority_requested`，搬進來之後那支函式刪掉。
- **工具列**：新場景 `tool_bar.tscn`，是一個 `PanelContainer`，裡面是 `HBoxContainer`，放 5 個 `toggle_mode` 按鈕加一個 `OptionButton`。按鈕共用一個 `ButtonGroup(allow_unpress = true)`。發出 `tool_changed(tool)` 訊號，沒選中時是 -1。
- **地圖**：`station_map` 加 `set_tool_box(rect, warning)` 和 `clear_tool_box()`，畫法同 ghost 的虛線框，藍色 `MARK`、紅色 `MAP_WARNING`。
- **main**：`_tool` 和拖曳起點。左鍵按下記起點，移動時更新方框和顏色，放開時套用。右鍵和 Esc 離開。工具和放置模式互斥。刪掉右鍵選單和指派相關的函式。
- **建造併入（R8）**：`build_menu.tscn` 根節點改成按鈕大小，類別與設施清單錨在它上方往上長；`hud` 在 `_ready` 把 `%BuildMenu` 移進工具列那一排的第一格，owner 仍是 `Hud`，所以 `%BuildMenu` 照用。`build_menu.opened` 時 main 離開工具。
- **進度條（R9）**：`station_map._draw_facilities()` 在藍圖底部畫兩個矩形；`_process` 比對各藍圖進度，有變就重畫；`progress_bars()` 給測試讀。
- 考慮過但沒採用：每級優先度各做一個按鈕（5 個鈕太佔位置）；修理不足時修到材料用完為止（Q1 選了整批不修）；工具列另做一個「建造」鈕去開舊選單（兩個入口）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `logic/facility_tool.gd`、`test/test_facility_tool.gd` | 新增 | R3、R4 |
| `scenes/tool_bar.gd`、`.tscn`、`test/test_tool_bar.gd` | 新增 | R1、R8 |
| `scenes/build_menu.gd`、`.tscn`、`test/test_build_menu.gd` | 修改 | R8 |
| `scenes/main.gd`、`scenes/station_map.gd`、`scenes/hud.gd`、`scenes/hud.tscn` | 修改 | R1、R2、R4–R6、R8、R9 |
| `test/test_blueprint_progress.gd` | 新增 | R9 |
| `scenes/context_menu.*`、`scenes/assign_menu.*`、`test/test_context_menu.gd`、`test/test_assign_menu.gd` | 刪除 | R6 |
| `test/test_main_scene.gd`、`test_facility_panel.gd`、`test_production_panel.gd`、`test_repair_panel.gd`、`test_facility_use_panel.gd`、`test_build_menu.gd`、`test_need_bars.gd` | 修改 | 跟著 R5、R6 |
| `docs/specs/SYSTEM.md` | 修改 | changelog：玩家指派入口移除，SC4 由工作優先度承擔 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `ButtonGroup.allow_unpress`、`get_pressed_button()`；`BaseButton.toggle_mode`、`button_pressed`、`button_group`、`toggled`、`set_pressed_no_signal()` | 已驗證 | `docs.godotengine.org/en/4.7/classes/class_buttongroup.html`、`.../class_basebutton.html` |
| `Rect2i.intersects()`、`expand()`、`abs()`、`has_point()` | 已驗證 | `.../class_rect2i.html` |
| `OptionButton`、`InputEventMouseMotion`、`draw_dashed_line()`、`draw_rect()` | 已驗證（002、004、012 已用） | — |
| `Node.reparent()`（新位置仍在 owner 之下時保留 owner）、`Node.owner`、`Node.move_child()` | 已驗證 | `.../class_node.html` |

### Tasks

- [x] **T1** — `FacilityTool`：targets、repair_cost／can_apply、apply；純度測試 ／ 驗收：A1、A2
- [x] **T2** — 工具列場景、地圖方框、main 的工具模式與拖曳 ／ 驗收：A3
- [x] **T3** — 資訊面板拿掉四種鈕和優先度選單，改成「優先度 N」文字；更新面板測試 ／ 驗收：A4
- [x] **T4** — 拿掉右鍵選單和指派選單，連同場景、腳本、測試；`SYSTEM.md` changelog ／ 驗收：A5
- [x] **T5** — 「建造」併進工具列最左邊，按「建造」離開工具；更新建造選單測試 ／ 驗收：A7
- [x] **T6** — 藍圖進度條 ／ 驗收：A8

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准（第 2 次）

第 1 次：組員 A 2026-12-24 核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

第 1 次的意見：讀過全文。右鍵指派整個拿掉、玩家改靠優先度間接控制；拆除、取消藍圖、修理、取消修理、優先度移到下方工具列並可框選，修理材料不足時方框變紅、整批不修。I1–I3 全部納入。

第 2 次看了什麼、注意到什麼：讀過全文。「建造」併進工具列最左邊、按建造會離開工具；藍圖底部加進度條，修理與生產不加。I4 納入。

## Gate B — merge 前

PR：#__　Owner 自審日期：____　退回次數：__

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A5、A7 | ✅ | GUT 771/771；S3 Verifier 在乾淨 worktree 跑兩次全過（`20a3994` 驗 A1–A5，`959e9a7` 驗 A1–A5、A7、A8），1920×1080 版面無重疊 |
| A6 | ✅ | 組員 A 於 Godot 手動驗收（2026-12-24） |
| A8 | ✅ | GUT（`test_blueprint_progress.gd`）；手動：組員 A 看殖民者蓋藍圖時進度條變長（2026-12-24） |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A 期末交付前要求：拿掉右鍵指派，拆除等操作移到下方工具列並可框選 |
| 2026-12-24 | 加 R8（建造併入工具列，Q3 改答）、R9（藍圖進度條）、I4、A7、A8、T5、T6；R1 加「按建造時離開工具」；status 回 draft，重跑 Gate A | T1–T4 完成後組員 A 要求；按建造不離開工具是 S3 Verifier 指出的 |
| 2026-12-24 | R1、R3 的「取消藍圖」「取消修理」由 019 R7 取代：合成一個「取消」，框到藍圖全退、框到已下單的修理全退 | 組員 A 要求兩個取消合一（`019-ui-style.md`）；照 017 對 016 R8 的做法只記這一列，原文不改、不回 draft |
