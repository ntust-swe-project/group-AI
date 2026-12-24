---
feature: 018-cursor
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["4.4"]
---

# 018 — 游標

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

現在用的是系統預設的白色箭頭。選了工具列的工具之後游標也不會變，玩家要看工具列才知道自己在哪個模式。本 feature 換成 Kenney 的 CC0 游標：平常是科幻風箭頭，指到按鈕是手指，選了工具或在放置設施時換成那個工具的圖示。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 平常的游標是 `pointer_scifi_a` | 組員 A 2026-12-24 |
| R2 | 滑鼠停在任何按鈕（含工具列、建造選單、設定面板、選單鈕）上時是 `hand_point` | 組員 A 2026-12-24 |
| R3 | 放置設施時是 `tool_hammer`；選了工具時：拆除 `tool_pickaxe`、取消藍圖 `cross_large`、修理 `tool_wrench`、取消修理 `cursor_disabled`、優先度 `mark_exclamation`。離開工具或停止放置就回到 R1 | 組員 A 2026-12-24；013 R1 |
| R4 | 游標的熱點對準滑鼠實際點的位置：箭頭和手指在尖端，工具圖示在圖的中心 | INV（I1） |
| R5 | 用 Kenney 的 64 px 版（`PNG/Outline/Double`） | INV（I2） |
| R6 | 圖檔與授權寫進 `ui/CREDITS.md` | 017 R7 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 開遊戲後箭頭游標是 `pointer_scifi_a`、手指是 `hand_point`；主場景裡每個按鈕（含之後才加進來的）的游標形狀都是手指 | R1、R2 | GUT |
| A2 | 開始放置、選每一種工具時，箭頭換成 R3 的圖；離開工具、停止放置、右鍵、Esc、開事件面板、遊戲結束後換回 R1 | R3 | GUT |
| A3 | 每張圖的熱點照 R4，大小是 64×64 | R4、R5 | GUT |
| A4 | `ui/CREDITS.md` 列出每張圖的原檔名與授權 | R6 | 檢查 |
| A5 | 執行遊戲：游標清楚，點得準（按鈕邊緣、地圖格子），換工具時游標跟著換 | R1–R5 | 手動 |

### 不做什麼

- 動畫游標；拖曳框選時另一種游標；在設定裡調游標大小
- 改 UI 外觀（019）、背景（020）

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 圖照上面那幾張可以嗎？預覽在 `C:\Users\ader\AppData\Local\Temp\claude\s\737222200569\scratchpad\cursor_sheet.png`；拆除另可選 `tool_bomb`（炸彈） | 組員 A | 已答：照上面的圖，拆除用十字鎬 |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 熱點：箭頭、手指在尖端；工具圖示在中心 | INV | 納入（R4） | 工具是「作用在這一格」，對準中心才點得準 |
| I2 | 只用 64 px 版，不依視窗大小切換 | INV | 納入（R5） | 32 px 版在 1080p 以上太小；系統游標本身就不隨遊戲畫面縮放 |

## Plan

### 方案

- 圖放 `ui/cursors/*.png`（`art/` 只放手寫 SVG，012 的 `test_art` 會擋）；授權寫 `ui/CREDITS.md`。
- `scenes/cursors.gd`（`Cursors`，只有 static 函式）：
  - `ARROW`、`HAND`、`TOOLS`（工具 → 圖）、`PLACING` 用 preload；`HOTSPOTS` 記熱點。
  - `use(image)` 呼叫 `Input.set_custom_mouse_cursor(image, CURSOR_ARROW, 熱點)`，並記住目前用的圖，`current()` 回報給測試。
  - `apply_default()` 設好箭頭與手指（`CURSOR_POINTING_HAND`）。
- 按鈕：017 的 `Sfx` 已經會掛上每個 `BaseButton`（含之後加進來的），在同一處設 `mouse_default_cursor_shape = CURSOR_POINTING_HAND`。
- main：`_ready` 呼叫 `Cursors.apply_default()`；`_on_tool_changed`、`_leave_tool`、`_start_placing`、`_stop_placing` 呼叫 `Cursors.use(...)`。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `ui/cursors/*.png`、`.import`、`ui/CREDITS.md` | 新增 | R1–R3、R5、R6 |
| `scenes/cursors.gd` | 新增 | R1–R4 |
| `scenes/main.gd`、`scenes/sfx.gd` | 修改 | 接上工具、放置與按鈕 |
| `test/test_cursors.gd` | 新增 | A1–A3 |

動到 `project.godot` 共用欄位嗎：否（不用 `display/mouse_cursor/custom_image`，在程式裡設）

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `Input.set_custom_mouse_cursor(image, shape = 0, hotspot = Vector2(0, 0))`、`Input.CURSOR_ARROW`（0）、`CURSOR_POINTING_HAND`（2） | verified（4.7.2 ClassDB 實查） | `class_input.html` |
| `Control.mouse_default_cursor_shape` | verified（4.7.2 實查） | `class_control.html` |

### Tasks

- [x] **T1** — 游標圖、`Cursors`、平常與按鈕的游標 ／ 驗收：A1、A3、A4
- [x] **T2** — 放置與工具的游標 ／ 驗收：A2

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文與預覽圖。圖照 R1–R3，拆除用十字鎬；熱點照 I1，大小一律 64 px（I2）。

## Gate B — merge 前

PR：#42　Owner 自審日期：2026-12-24　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A3 | ✅ | GUT 853/853；S3 Verifier 在乾淨 worktree 跑兩次全過，並以實機視窗確認游標設定沒有錯誤、熱點像素落在白色尖端；其指出退出時游標貼圖沒釋放而印出錯誤，已修正 |
| A4 | ✅ | S3 Verifier 逐位元組比對 8 張圖與 Kenney 原檔 |
| A5 | ✅ | 組員 A 手動驗收（2026-12-24） |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A 要求換游標，選了工具時換成工具圖示 |
| 2026-12-24 | R3 的「取消藍圖」`cross_large` 改為 019 R7 的「取消」用；「取消修理」工具已不存在，`cursor_disabled` 不再使用（圖檔保留） | 019 把兩個取消合一；照 017 對 016 R8 的做法只記這一列，原文不改、不回 draft |
