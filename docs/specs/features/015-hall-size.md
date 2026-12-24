---
feature: 015-hall-size
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["4.1"]
---

# 015 — 縮小大廳、放大地圖

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

大廳是 001 定的 56×31 格、每格 32 px。以現在的遊戲內容（6 種設施、3 個殖民者），大部分地板一直空著，殖民者和設施在 1080p 畫面上又很小，看不清楚。本 feature 把大廳縮成 36×20 格，並把整張地圖（地板、設施、殖民者、標記）一起放大到每格約 46 px，讓畫面上的東西變大、站看起來比較滿。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 大廳改為 36×20 格的橢圓，仍是一個房間、牆緊貼地板外圍（001 R3） | 組員 A 2026-12-24 |
| R2 | 整張地圖等比放大，每格在畫面上約 46 px；地板、牆、設施圖、補給點、殖民者、進度條、標記和框選框都跟著放大，格線仍是 1 px（001 A7） | 組員 A 2026-12-24 |
| R3 | 地圖仍置中在視窗；橢圓地板不被頂部時間列和底部工具列蓋住 | 組員 A 2026-12-24 |
| R4 | 食物、水兩個補給點移到新大廳裡等比例的位置：食 (9, 10)、水 (18, 10)，仍在同一列、不能被蓋 | 003、006 R12 |
| R5 | 點擊、放置、框選、殖民者資訊照舊對準滑鼠底下的格子 | 001、013 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 主場景的大廳是 36×20 格，大廳中心是地板、四角是太空；補給點在 (9, 10)、(18, 10) | R1、R4 | GUT |
| A2 | 地圖的放大倍率讓一格在畫面上 46 px；地圖置中；最上和最下一列地板的畫面位置不在時間列和工具列的範圍內 | R2、R3 | GUT |
| A3 | 點一格放藍圖、用工具框選、點殖民者看資訊，都落在滑鼠底下那一格／那個人；整套 GUT 全過 | R5 | GUT |
| A4 | 執行遊戲：大廳比原本小、東西比原本大，殖民者、設施、進度條和數字都清楚；字不糊；放滿 6 種設施後還有空地可以走 | R1–R3 | 手動 |

### 不做什麼

- 鏡頭縮放、拖曳地圖；多房間
- 改設施大小、殖民者數量、隕石數量或任何平衡數字
- 改 `project.godot` 共用欄位

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 001 A7 寫「地板約佔畫面 6 成」。36×20 格、每格 46 px 時地板約佔 **49%**（原本約 61%）。要接受 49%，還是放大到每格 51 px 回到約 6 成？（51 px 時地圖高 1020 px，上下各剩 30 px，地板仍不會被時間列和工具列蓋住，但很貼近） | 組員 A | 已答：接受 46 px、約 49%，001 A7 的 6 成由本 feature 取代 |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 用放大地圖節點（`scale`）而不是改 `CELL_SIZE`：格子邏輯和所有以格為單位的常數不動，殖民者、標記等子節點自動一起變大 | INV | 納入（R2） | 改 `CELL_SIZE` 的話殖民者頭、圈、徽章、字型等十幾個像素常數都要另外放大 |
| I2 | 001 已是 done：只在它的 changelog 加一列指向本 feature，不回 draft、不改 A7 本文 | INV | 納入 | 組員 A 2026-12-24 同意；S3 審查指出 WORKFLOW §10.1 未寫明 done 的 feature 檔怎麼改 |

## Plan

### 方案

- `StationGrid.DEFAULT_HALL_SIZE` 改為 `Vector2i(36, 20)`；`SupplyPoints.HALL_CELLS` 改為 (9, 10)、(18, 10)。
- `station_map.gd` 加 `const MAP_SCALE := 46.0 / CELL_SIZE`；`main.gd` 在 `_ready` 設 `station_map.scale = Vector2.ONE * MAP_SCALE`，置中改用 `pixel_size() * MAP_SCALE`。滑鼠換算都已用 `to_local`，不用改。
- 格線用 `draw_line(..., -1.0)`，在任何縮放下都是 1 px（001 T9），不變。地圖上的字（優先度數字、標記、殖民者名字）放大後在 1920×1080 離屏截圖裡清楚不糊（Godot 會照縮放重新點陣化字型），不用另外處理；手動 A4 再看一次。
- 寫死舊大廳座標的測試（`test_production_simulation.gd` 的 `LIVING`、`test_facility_use.gd` 的兩格、`test_main_scene.gd` 的 (28, 15)）改到新大廳中的空地。試跑過：只改尺寸時 771 個測試有 3 個失敗，都是這種座標。
- 001 的 changelog 加一列，指向本 feature。
- 考慮過但沒採用：改 `CELL_SIZE`（見 I1）；加鏡頭縮放（不在範圍）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `logic/station_grid.gd`、`logic/supply_points.gd` | 修改 | R1、R4 |
| `scenes/station_map.gd`、`scenes/main.gd` | 修改 | R2、R3 |
| `test/test_hall_size.gd` | 新增 | A1–A3 |
| `test/test_production_simulation.gd`、`test_facility_use.gd`、`test_main_scene.gd` | 修改 | 新大廳的座標 |
| `docs/specs/features/001-base-skeleton.md` | 修改 | changelog 一列 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `Node2D.scale`、`CanvasItem.to_local`／`to_global`、`get_local_mouse_position()`（含縮放） | 已驗證 | `docs.godotengine.org/en/4.7/classes/class_node2d.html`、`class_canvasitem.html` |
| `draw_line` 的 `width` 為負時畫 1 px 細線、不隨縮放變粗 | 已驗證（001 T9 已用） | `class_canvasitem.html` |

### Tasks

- [x] **T1** — 大廳 36×20、補給點、舊座標測試；`test_hall_size.gd` 的 A1 ／ 驗收：A1
- [x] **T2** — 地圖放大與置中；`test_hall_size.gd` 的 A2、A3 ／ 驗收：A2、A3

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文。大廳 36×20、每格 46 px，地板約 49%，接受低於 001 A7 的 6 成；用放大地圖節點的做法（I1）。

## Gate B — merge 前

PR：#36　Owner 自審日期：2026-12-24　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A3 | ✅ | GUT 777/777（`test_hall_size.gd` 6 個新測試）；S3 Verifier 在乾淨 worktree（`8144c44`）跑兩次全過，逐項核對 |
| A4 | ✅ | 組員 A 於 Godot 手動驗收（2026-12-24），與 013 一起驗；另有 1920×1080 離屏截圖確認字不糊 |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A：以目前的遊戲內容，基地太大 |
