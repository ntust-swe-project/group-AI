---
feature: 023-production-rate
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["3.3", "4.4"]
---

# 023 — 數值調整：產出、資源、防護罩、隕石、補給優先度、事件、壓力

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

材料產太慢：生產設施每 0.1 天（30 秒）的工作產 1 份，一人整天最多 10 份；第 3 天起每天 3 波隕石，全擋要 3 座防護罩共 45 材料，沒擋下的隕石還要花材料修地板和設施。本 feature 把三種生產都改成快三倍（先翻倍，再加快 1.5 倍），並把開局庫存加多，讓前幾天有餘裕蓋生產設施和第一批防護罩。之後再加：防護罩變便宜，隕石顆數改成分 6 級、前期較少；補給工作升為優先度 4，生產調成 3 的人不會再工作到餓死、渴死。只改數值，規則不變。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 三種生產設施（水耕艙、水回收機、製造站）都改成每 **1/30 天（10 秒）**的工作產 1 份，一人整天最多 30 份；取代 005 Q3 的 0.1 天。其餘生產規則（一座 1 人、進度保留、壓力停工）不變 | 組員 A 2026-12-24（已與 005 的 Owner 組員 B 協調） |
| R2 | 開局庫存改為食物 **20**、水 **20**、材料 **40**；取代 005 Q1 的 6、8、30 | 組員 A 2026-12-24（同上） |
| R3 | 防護罩成本改為 **10** 材料；取代 007 Q4 的 15（尺寸、建造時間不變） | 組員 A 2026-12-24 |
| R4 | 每波隕石顆數從第 3 天起每 5 天升一級：**1、2、4、6、8、10**（第 3–7 天 1 顆…第 28–30 天 10 顆）；取代 007 R4 的 `ceil(d / 3)`。每天 3 波、每顆傷害 2 不變 | 組員 A 2026-12-24（顆數）；每 5 天一級為 AI 提出、組員 A 核准 |
| R5 | 補給工作（吃、喝、廁所、睡）的優先度改為 **4**；取代 003 Q4 的 3。需求一低就打斷優先度 1–3 的工作（含調成 3 的生產）；只有玩家的 5 級急件排在它前面 | 組員 A 2026-12-24：生產調成 3，那個人工作到餓死 |
| R6 | 每天的隕石波數改為 **2**（一天分兩半，各一波）；取代 007 R3、Q1 的 3 | 組員 A 2026-12-25：隕石太多 |
| R7 | 每顆隕石的範圍（標記、地板破裂、碰到的設施）改為 **3×3**；取代 007 R6、021 R1 的 4×4 | 組員 A 2026-12-25（同上） |
| R8 | 每天的事件先以 **50%／50%** 決定正面（資源類）或負面，再從該類等機率挑一個；只有一類能發生時從那一類挑。取代 008 R2、009 R1 的「全部等機率」（正面約 1/3） | 組員 A 2026-12-25 |
| R9 | 閒著時 `Stress` 下降速度改為上升的 **2 倍**（半天從 100 降到 0），上升不變；取代 003 R4 的升降同速。生產者約 2/3 時間在工作（原本一半） | 組員 A 2026-12-25：殖民者常閒晃不生產 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 每份的工作時間是 10 秒；做滿 9 秒沒有產出、滿 10 秒產 1 份；三種產品各進各的庫存 | R1 | GUT `test_production.gd` |
| A2 | 新局庫存是食物 20、水 20、材料 40 | R2 | GUT `test_stockpile.gd` |
| A3 | 整套 GUT 全過；Q1–Q4 列的測試修改以外，沒有其他測試被改 | R1–R9 | GUT |
| A4 | 執行遊戲：開局資源列顯示 20／20／40；蓋一座製造站並有人做時，1x 速度下進度條約 10 秒滿一次、材料 +1；建造選單的防護罩顯示 10 | R1–R3 | 手動 |
| A5 | 防護罩成本 10；每波顆數：第 3、7 天 1，第 8、12 天 2，第 13 天 4，第 18 天 6，第 23 天 8，第 28、30 天 10 | R3、R4 | GUT `test_crisis.gd` |
| A6 | 補給優先度是 4；一座製造站調成 3、有人在做，那人口渴（低於 30）時放下生產去喝水，喝到 90 以上、沒有失能 | R5 | GUT `test_supply_priority.gd` |
| A7 | 第 3–30 天每天恰好 2 波，各在當天前半、後半；標記方塊不超過 3×3 | R6、R7 | GUT `test_crisis.gd`、`test_start_and_summary_panel.gd` |
| A8 | 6 種事件都能發生時，約一半是負面；兩種正面各約 25%、四種負面各約 12.5%；只有負面能發生時只挑負面 | R8 | GUT `test_event_director.gd` |
| A9 | 工作半天 `Stress` 從 0 升到 50；閒著四分之一天從 100 降到 50、半天降到 0 | R9 | GUT `test_psychology.gd` |

### 不做什麼

- 改防護罩以外的設施成本、建造時間、維修與修補地板的花費、每顆傷害、各事件內的數值、生理需求消耗速度、生產的壓力門檻 70／40
- 三種產品分開設定速度（這次一起翻倍）
- 改生產規則（一座幾人、優先度、壓力 70／40）
- 改 `project.godot`、CI 或匯出設定

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 改數值會讓 76 個寫死舊數值的測試失敗（試跑過）。建議的修法：(a) `test_production.gd` 3 個：「30 秒產 1 份」改名並改成新的每份秒數（R1 改 10 秒後為 `test_ten_seconds_of_work_make_one_unit`）；「各進各的庫存」跑的時間從「1 份 + 20 秒」改成「1 份 + 10 秒」（2 份要 2 份的時間加上走路，結果仍剛好 1 份）；「離開再回來進度保留」的容差從固定 0.02 份改成 `0.6 / UNIT`（仍是約 0.5 秒的工作量，不放寬）。(b) 把 005 開局量當起點的 9 個測試檔（`test_negative_events`、`test_supply_stock`、`test_event`、`test_build_cost`、`test_stockpile`、`test_repair`、`test_production_panel`、`test_event_panel`、`test_floor_damage`）在 `before_each` 用新的輔助檔 `test/stock_005.gd` 把庫存固定回 6、8、30，測試本身的數字不動；`test_supply_stock` 一行比對改成比對固定值。(c) `test_stockpile.gd` 驗開局量的那個測試改成 20、20、40（即 A2）。改後 961/961 | 組員 A | 已答：核准 (a)–(c)（組員 A 2026-12-24） |
| Q2 | R3、R4 讓 9 個寫死舊值的測試失敗。修法：`test_crisis.gd` 的顆數測試改成 A5 的新表；三個用「第 7 天每波 3 顆」算傷害的測試改用第 13 天（每波 4 顆），算式照比例改；防護罩成本、發展水準的 15 改 10（`test_crisis.gd` 3 處、`test_build_menu.gd`「防護罩（10）」、`test_failure_condition.gd` 1 處），「costs_fifteen」改名「costs_ten」。改後 961/961 | 組員 A | 已答：核准（2026-12-25） |
| Q3 | R5 讓 10 個測試失敗。修法：6 個用「優先度 4 的命令打斷補給」的測試改用 5（`test_colonist_care` 1、`test_facility_use` 1、`test_sleep` 2、`test_supply_stock` 3，其中 `..._by_a_4` 改名 `..._by_a_5`）；`test_colonist_care` 驗補給優先度的 3 改 4；`test_facility_use_panel`、`test_info_panel` 顯示的「優先度 3」改 4（共 3 處）。另新增 `test_supply_priority.gd`（A6；改回 3 時會失敗）。改後 963/963 | 組員 A | 已答：核准（2026-12-25） |
| Q4 | R6–R9 讓 15 個測試失敗或要改。修法：R6、R7 的 14 個（`test_crisis` 8、`test_debug_tools` 2、`test_meteor_strikes` 1、`test_start_and_summary_panel` 3）把寫死的 3 波改讀 `Crisis.WAVES_PER_DAY`、標記上限 4 改 3；`test_crisis` 的防護罩測試第二座擋下後改看第 14 天全中；兩個測試名稱的「three／all_three」改成不含數字。R8：`test_event_director` 的機率測試改驗 50／50，並新增「只有一類」測試。R9：`test_psychology` 新增 2 個（改回舊速度會失敗）。改後 966/966 | 組員 A | 已答：核准（2026-12-25） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 005 已 done：只在它的 changelog 加一列指向本 feature，不回 draft、原文不改 | INV | 納入 | 同 015 I2、016 R8、022 I4 的做法 |
| I2 | Q1 (b) 的固定起點做法：之後再調開局量，這些測試不用再改 | INV | 納入（Q1 (b)） | 這 9 個檔驗的是扣款、退款、付不起等規則，不是開局量本身；直接改數字的話 70 多個斷言要逐一重算，下次調整又要重來 |

## Plan

### 方案

- `logic/production.gd`：`SECONDS_PER_UNIT` 改為 `DayClock.SECONDS_PER_DAY / 30.0`（10 秒）。三種設施本來就共用這個常數，一處改完。生產進度條讀 `progress_of()`，自動跟著變快。
- `logic/stockpile.gd`：`START` 改為 `{FOOD: 20, WATER: 20, MATERIALS: 40}`。
- 測試照 Q1 修改；新增 `test/stock_005.gd`（不是 `test_` 開頭，GUT 不把它當測試檔）：`AMOUNTS` 與 `static func pin(stock) -> Stockpile`，用既有的 `take`／`add` 把庫存設成 6、8、30。
- 005 的 changelog 加一列（I1）。
- 考慮過但沒採用：每種產品各自一個速度常數（R1 一起翻倍，不需要）；`Stockpile._init` 加參數讓測試傳入起點（為了測試改邏輯層的建構方式，且主場景建的庫存仍要另外處理）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `logic/production.gd`、`logic/stockpile.gd` | 修改 | R1、R2 |
| `logic/facility_catalog.gd`、`logic/crisis.gd` | 修改 | R3、R4（`METEOR_STEPS`、`DAYS_PER_STEP`） |
| `logic/colonist_care.gd` | 修改 | R5 |
| `logic/crisis.gd`（`WAVES_PER_DAY`）、`scenes/station_map.gd`（`IMPACT_CELLS`）、`logic/floor_damage.gd`（註解） | 修改 | R6、R7 |
| `logic/event_director.gd`（`POSITIVE_CHANCE`、`pick()`）、`logic/psychology.gd`（`STRESS_RELIEF_DAYS`） | 修改 | R8、R9 |
| `test/test_debug_tools.gd`、`test_meteor_strikes.gd`、`test_start_and_summary_panel.gd`、`test_event_director.gd`、`test_psychology.gd` | 修改 | A7–A9；Q4 |
| `test/test_supply_priority.gd` | 新增 | A6 |
| `test/test_colonist_care.gd`、`test_facility_use.gd`、`test_sleep.gd`、`test_supply_stock.gd`、`test_facility_use_panel.gd`、`test_info_panel.gd` | 修改 | Q3 |
| `test/stock_005.gd`（含 Godot 產生的 `.uid`） | 新增 | Q1 (b) 的固定起點 |
| `test/test_production.gd`、`test_stockpile.gd` | 修改 | A1、A2；Q1 (a)、(c) |
| `test/test_negative_events.gd`、`test_supply_stock.gd`、`test_event.gd`、`test_build_cost.gd`、`test_repair.gd`、`test_production_panel.gd`、`test_event_panel.gd`、`test_floor_damage.gd`、`test_stockpile.gd` | 修改 | Q1 (b) |
| `test/test_crisis.gd`、`test_build_menu.gd`、`test_failure_condition.gd` | 修改 | A5；Q2 |
| `docs/specs/features/003-colonist-needs.md`、`005-resources.md`、`007-crisis-ending.md`、`008-events.md`、`009-negative-events.md`、`021-floor-cracks.md` | 修改 | changelog（I1） |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

不用新的引擎 API：只改兩個常數，測試輔助檔只用專案自己的 `Stockpile.take`／`add` 與 GDScript 的 `preload`、`static func`（001 起已在用）。

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| （無新 API） | — | — |

### Tasks

- [x] **T1** — 兩個常數；Q1 的測試修改與 `test/stock_005.gd`；005 changelog ／ 驗收：A1、A2、A3
- [x] **T2** — R1 改 10 秒、R3–R9；Q2–Q4 的測試修改與新測試；003、007、008、009、021 changelog ／ 驗收：A1、A3、A5–A9

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文。試玩後一路調整：產出 10 秒一份、開局 20／20／40、防護罩 10、隕石每天 2 波、3×3、顆數 1–10 每 5 天一級、補給優先度 4、事件正負各半、閒著壓力降 2 倍；Q1–Q4 的測試修改核准。（組員 A 2026-12-25 重簽，agent 代填）

## Gate B — merge 前

PR：#50　Owner 自審日期：2026-12-25　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A3、A5–A9 | ✅ | GUT 全套 966/966（`test_production`、`test_stockpile`、`test_crisis`、`test_supply_priority`、`test_event_director`、`test_psychology` 等）；T1、T2（R1–R5）審查 agent 審過，R6–R9 照簡化流程未另審 |
| A4 | ✅ | 組員 A 用本機匯出的 release 版試玩（2026-12-25） |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A：材料產太慢，產出先翻倍；開局資源加多 |
| 2026-12-24 | 加 R3（防護罩 10）、R4（隕石顆數 1、2、4、6、8、10，每 5 天一級）、A5、Q2、T2；A3、A4 與檔案表跟著改，檔案表補上 T1 漏列的 `test_stockpile.gd` 與 `.uid`；重簽 Gate A | 組員 A 2026-12-24 要求；檔案表漏列為 T1 審查指出 |
| 2026-12-24 | R1 改為每 10 秒（1/30 天）一份、一人整天 30 份（原本 15 秒、20 份）；A1、A4、Q1 (a)、T2 跟著改；重簽 Gate A | 組員 A：資源還是很缺，生產再加快 1.5 倍 |
| 2026-12-24 | 加 R5（補給優先度 4）、A6、Q3；A3、檔案表、T2 跟著改；重簽 Gate A | 組員 A：生產調成 3，那個人工作到餓死 |
| 2026-12-25 | 加 R6（每天 2 波）、R7（3×3）、R8（事件 50/50）、R9（閒著壓力降 2 倍）、A7–A9、Q4；Q2、Q3 核准；T2 打勾；重簽 Gate A | 組員 A 試玩後要求：隕石太多、事件正負各半、殖民者常閒晃 |
