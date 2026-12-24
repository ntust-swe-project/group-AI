---
feature: 023-production-rate
owner: 組員 A
status: approved       # draft | approved | done
vision-refs: ["3.3", "4.4"]
---

# 023 — 產出翻倍、開局資源加多

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

材料產太慢：生產設施每 0.1 天（30 秒）的工作產 1 份，一人整天最多 10 份；第 3 天起每天 3 波隕石，全擋要 3 座防護罩共 45 材料，沒擋下的隕石還要花材料修地板和設施。本 feature 把三種生產都改成快一倍，並把開局庫存加多，讓前幾天有餘裕蓋生產設施和第一批防護罩。只改數值，規則不變。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 三種生產設施（水耕艙、水回收機、製造站）都改成每 **0.05 天（15 秒）**的工作產 1 份，一人整天最多 20 份；取代 005 Q3 的 0.1 天。其餘生產規則（一座 1 人、進度保留、壓力停工）不變 | 組員 A 2026-12-24（已與 005 的 Owner 組員 B 協調） |
| R2 | 開局庫存改為食物 **20**、水 **20**、材料 **40**；取代 005 Q1 的 6、8、30 | 組員 A 2026-12-24（同上） |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 每份的工作時間是 15 秒；做滿 14 秒沒有產出、滿 15 秒產 1 份；三種產品各進各的庫存 | R1 | GUT `test_production.gd` |
| A2 | 新局庫存是食物 20、水 20、材料 40 | R2 | GUT `test_stockpile.gd` |
| A3 | 整套 GUT 全過；Q1 列的測試修改以外，沒有其他測試被改 | R1、R2 | GUT |
| A4 | 執行遊戲：開局資源列顯示 20／20／40；蓋一座製造站並有人做時，1x 速度下進度條約 15 秒滿一次、材料 +1 | R1、R2 | 手動 |

### 不做什麼

- 改設施成本、建造時間、維修與修補地板的花費、隕石數量與傷害、事件數值、需求消耗速度
- 三種產品分開設定速度（這次一起翻倍）
- 改生產規則（一座幾人、優先度、壓力 70／40）
- 改 `project.godot`、CI 或匯出設定

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 改數值會讓 76 個寫死舊數值的測試失敗（試跑過）。建議的修法：(a) `test_production.gd` 3 個：「30 秒產 1 份」改名並改成 15 秒；「各進各的庫存」跑的時間從「1 份 + 20 秒」改成「1 份 + 10 秒」（2 份至少要 30 秒，結果仍剛好 1 份）；「離開再回來進度保留」的容差從固定 0.02 份改成 `0.6 / UNIT`（仍是約 0.5 秒的工作量，不放寬）。(b) 把 005 開局量當起點的 9 個測試檔（`test_negative_events`、`test_supply_stock`、`test_event`、`test_build_cost`、`test_stockpile`、`test_repair`、`test_production_panel`、`test_event_panel`、`test_floor_damage`）在 `before_each` 用新的輔助檔 `test/stock_005.gd` 把庫存固定回 6、8、30，測試本身的數字不動；`test_supply_stock` 一行比對改成比對固定值。(c) `test_stockpile.gd` 驗開局量的那個測試改成 20、20、40（即 A2）。改後 961/961 | 組員 A | 已答：核准 (a)–(c)（組員 A 2026-12-24） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 005 已 done：只在它的 changelog 加一列指向本 feature，不回 draft、原文不改 | INV | 納入 | 同 015 I2、016 R8、022 I4 的做法 |
| I2 | Q1 (b) 的固定起點做法：之後再調開局量，這些測試不用再改 | INV | 納入（Q1 (b)） | 這 9 個檔驗的是扣款、退款、付不起等規則，不是開局量本身；直接改數字的話 70 多個斷言要逐一重算，下次調整又要重來 |

## Plan

### 方案

- `logic/production.gd`：`SECONDS_PER_UNIT` 改為 `0.05 * DayClock.SECONDS_PER_DAY`（15 秒）。三種設施本來就共用這個常數，一處改完。生產進度條讀 `progress_of()`，自動跟著變快。
- `logic/stockpile.gd`：`START` 改為 `{FOOD: 20, WATER: 20, MATERIALS: 40}`。
- 測試照 Q1 修改；新增 `test/stock_005.gd`（不是 `test_` 開頭，GUT 不把它當測試檔）：`AMOUNTS` 與 `static func pin(stock) -> Stockpile`，用既有的 `take`／`add` 把庫存設成 6、8、30。
- 005 的 changelog 加一列（I1）。
- 考慮過但沒採用：每種產品各自一個速度常數（R1 一起翻倍，不需要）；`Stockpile._init` 加參數讓測試傳入起點（為了測試改邏輯層的建構方式，且主場景建的庫存仍要另外處理）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `logic/production.gd`、`logic/stockpile.gd` | 修改 | R1、R2 |
| `test/stock_005.gd` | 新增 | Q1 (b) 的固定起點 |
| `test/test_production.gd`、`test_stockpile.gd` | 修改 | A1、A2；Q1 (a)、(c) |
| `test/test_negative_events.gd`、`test_supply_stock.gd`、`test_event.gd`、`test_build_cost.gd`、`test_repair.gd`、`test_production_panel.gd`、`test_event_panel.gd`、`test_floor_damage.gd` | 修改 | Q1 (b) |
| `docs/specs/features/005-resources.md` | 修改 | changelog 一列（I1） |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

不用新的引擎 API：只改兩個常數，測試輔助檔只用專案自己的 `Stockpile.take`／`add` 與 GDScript 的 `preload`、`static func`（001 起已在用）。

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| （無新 API） | — | — |

### Tasks

- [ ] **T1** — 兩個常數；Q1 的測試修改與 `test/stock_005.gd`；005 changelog ／ 驗收：A1、A2、A3

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文。三種生產一起翻倍成 15 秒一份，開局 20／20／40，其他數值不動；76 個測試照 Q1 修，9 個檔固定回 005 的起點。（組員 A 口頭核准，agent 代填）

## Gate B — merge 前

PR：#__　Owner 自審日期：____　退回次數：__

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1 | | |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A：材料產太慢，產出先翻倍；開局資源加多 |
