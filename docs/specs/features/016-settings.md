---
feature: 016-settings
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["4.4"]
---

# 016 — 設定與退出

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

開始畫面只有「開始遊戲」，玩家沒辦法調整視窗或音量，也只能用視窗的叉叉關掉遊戲。本 feature 在開始畫面加「設定」和「退出」，結算畫面加「退出」。設定存在玩家自己的資料夾，下次開遊戲還在。音量先做好，組員 A 之後會加音樂。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 開始畫面的面板由上到下是「開始遊戲」「設定」「退出」三個鈕 | 組員 A 2026-12-24 |
| R2 | 結算畫面「再玩一次」底下加「退出」 | 組員 A 2026-12-24 |
| R3 | 「退出」關掉遊戲 | 組員 A 2026-12-24 |
| R4 | 「設定」在開始畫面上打開一個置中的設定面板，有四項，改了立刻生效；「返回」關掉面板回到開始畫面 | 組員 A 2026-12-24 |
| R5 | **顯示模式**：視窗／全螢幕。預設視窗 | 組員 A 2026-12-24 |
| R6 | **解析度**：1280×720、1600×900、1920×1080，改的是視窗大小，改完視窗置中；視窗放不進目前螢幕的解析度不能選，存的放不下時用放得下的最大那個（I2）；全螢幕時這項不能選。遊戲畫面照舊等比縮放（`project.godot` 不變）。預設 1920×1080 | 組員 A 2026-12-24 |
| R7 | **開局速度**：0.5×–4×，每 0.5 一格（和時間列一樣），一開局的倍速；遊戲中仍可用時間列調，不寫回設定。預設 1× | 組員 A 2026-12-24；001 R2 |
| R8 | **音量**：0–100，調整主音軌的音量，0 時靜音。預設 80（Q1） | 組員 A 2026-12-24 |
| R9 | 設定一改就存到 `user://settings.cfg`；開遊戲時讀回來並套用。檔案不存在、壞掉或值超出範圍時，用預設值或最接近的合法值 | 組員 A 2026-12-24 |
| R10 | 設定面板開著時，點不到底下的開始畫面按鈕 | 007 R1 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 設定的邏輯：預設值照 R5–R8；給定螢幕可用範圍和邊框大小，算出放得下的解析度，存的放不下時用放得下的最大那個、都放不下時用最小的；存檔再讀回值不變；檔案不存在或內容壞掉時是預設值；超出範圍的值被拉回範圍內（速度對齊 0.5 格）；邏輯 class 不是 `Node` | R5–R9 | GUT |
| A2 | 開始畫面依序有「開始遊戲」「設定」「退出」；按「設定」打開設定面板，四項顯示目前的值；全螢幕時解析度不能選；放不下的解析度不能選；改任一項會存檔；「返回」關掉面板；面板擋住滑鼠 | R1、R4–R6、R9、R10 | GUT |
| A3 | 開局速度設 2× 後按「開始遊戲」，時鐘是 2×；音量設 0 時主音軌靜音，設 50 時主音軌音量是 0.5；結算畫面有「退出」；兩個「退出」都接到關掉遊戲；整套 GUT 全過 | R2、R3、R7、R8 | GUT |
| A4 | 執行遊戲：切全螢幕再切回視窗、換三種解析度，畫面等比縮放、沒有變形，視窗整個在螢幕內、標題列按得到；關掉再開，設定還在；按兩個「退出」遊戲都會關 | R3、R5、R6、R9 | 手動 |

### 不做什麼

- 遊戲中打開設定（暫停選單）；按鍵設定；語言；畫質
- 音樂、音效本身（組員 A 之後加）；分開的音樂／音效音軌
- 改 `project.godot` 共用欄位；改視窗以外的縮放方式

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 預設音量多少？（AI 建議 80，第一次開遊戲不會太大聲） | 組員 A | 已答：80（R8） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 全螢幕用無邊框全螢幕（`WINDOW_MODE_FULLSCREEN`），不用獨占全螢幕 | INV | 納入（R5） | 切換快、切到別的視窗不會黑屏 |
| I2 | 解析度選單照當下螢幕決定：視窗連標題列和邊框放不進螢幕可用範圍的解析度變灰、不能選；存的解析度放不下時改用放得下的最大那個（存檔不改）；三個都放不下時用最小的 | INV | 納入（R6） | 組員 A 2026-12-24 提議。原本「交給作業系統限制」不成立：S3 實測 1920×1080 的視窗連邊框是 1936×1119，在 1080p 螢幕上標題列跑到螢幕外 |

## Plan

### 方案

- **邏輯** `logic/game_settings.gd`（`GameSettings`，`RefCounted`）：`fullscreen: bool`、`resolution: int`（`RESOLUTIONS` 的索引）、`start_speed: float`、`volume: int`，setter 負責拉回範圍；`load_from(path)`、`save_to(path)` 用 `ConfigFile`，`DEFAULT_PATH := "user://settings.cfg"`。
- **套用** `scenes/settings_apply.gd`（場景層、不掛節點的 static 函式）：`DisplayServer.window_set_mode`、`window_set_size` 後置中；`AudioServer.set_bus_volume_linear(0, v / 100)`，0 時 `set_bus_mute`。headless 測試裡視窗呼叫不生效，只驗音量和設定值；視窗手動驗（A4）。
- **面板** `scenes/settings_panel.tscn`：全螢幕 Control 擋滑鼠、半透明遮罩、置中 PanelContainer、`UiTheme`；顯示模式和解析度用 `OptionButton`，速度用 `OptionButton`（0.5×–4×），音量用 `HSlider` 加數字。放在 `main.tscn` 的 Overlay、開始畫面之後。
- **main**：`_ready` 讀設定並套用（視窗只在開遊戲時套一次，「再玩一次」不再移動視窗；音量每次都套）；`start_game` 設 `clock.speed = settings.start_speed`；接兩個畫面的 `quit_requested` 到 `get_tree().quit()`。「再玩一次」重載場景時照樣讀設定。
- 考慮過但沒採用：存進 `project.godot` 的 override（共用欄位）；設定做成 autoload（目前只有 main 用）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `logic/game_settings.gd` | 新增 | R5–R9 |
| `scenes/settings_apply.gd`、`scenes/settings_panel.gd`、`.tscn` | 新增 | R4–R8、R10 |
| `scenes/start_panel.gd`、`.tscn`、`scenes/summary_panel.gd`、`.tscn` | 修改 | R1–R3 |
| `scenes/main.gd`、`main.tscn` | 修改 | 讀設定、開局速度、退出 |
| `test/test_game_settings.gd`、`test/test_settings_panel.gd`、`test_logic_is_pure.gd` | 新增／修改 | A1–A3 |
| `test/hooks/pre_run.gd`、`.gutconfig.json` | 新增／修改 | 測試改讀自己的設定檔（`GameSettings.file_path`），玩家的設定不影響測試 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

本機 4.7.2 以 `ClassDB.class_has_method` 確認存在，並對照文件。

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `DisplayServer.window_set_mode`／`window_get_mode`（`WINDOW_MODE_WINDOWED` = 0、`WINDOW_MODE_FULLSCREEN` = 3）、`window_set_size`、`window_set_position`、`screen_get_usable_rect` | 已驗證 | `docs.godotengine.org/en/4.7/classes/class_displayserver.html` |
| `AudioServer.set_bus_volume_linear`、`set_bus_mute` | 已驗證 | `class_audioserver.html` |
| `ConfigFile.load`／`save`／`get_value`／`set_value` | 已驗證 | `class_configfile.html` |
| `SceneTree.quit`、`OptionButton.select`、`Range.set_value_no_signal` | 已驗證 | `class_scenetree.html`、`class_optionbutton.html`、`class_range.html` |

### Tasks

- [x] **T1** — `GameSettings` 與存讀檔；純度測試 ／ 驗收：A1
- [x] **T2** — 設定面板、套用；開始畫面三個鈕 ／ 驗收：A2
- [x] **T3** — main 讀設定、開局速度、音量、兩個「退出」 ／ 驗收：A3

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准（重簽；前次：組員 A 2026-12-24 核准）

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：重簽。I2 改成依當下螢幕限制解析度選項（組員 A 提議），放不下的變灰、存的放不下時用最大的；也確認了 Gate A 後補的 pre-run hook 與「視窗只套一次」。

## Gate B — merge 前

PR：#38、#39　Owner 自審日期：2026-12-24　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A3 | ✅ | GUT 811/811（`13f153e`）；S3 Verifier 兩輪：第一輪（`76dc447`）找出視窗跑出螢幕等問題，修正並重簽 Gate A 後，第二輪在乾淨 worktree 跑兩次全過 |
| A4 | ✅ | 組員 A 於 Godot 手動驗收（2026-12-24），與 017 一起在 `spec/017-audio` 上驗；另在 1440×2560、2560×1440 兩個螢幕上以實機視窗確認視窗整個在螢幕內 |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A 要求開始畫面加設定與退出 |
| 2026-12-24 | Plan 補上 GUT 的 pre-run hook 與 `.gutconfig.json`；視窗設定只在開遊戲時套一次 | 實作時發現主場景會讀 `user://settings.cfg`，玩家改過設定後測試會跟著變；「再玩一次」重載場景時不該把玩家移過的視窗移回中間 |
| 2026-12-24 | I2 改為依當下螢幕限制解析度選項；R6、A1、A2、A4 跟著改；status 回 draft，重簽 Gate A（也涵蓋前面在 Gate A 後補的 Plan） | S3 審查實測：預設 1920×1080 在 1080p 螢幕上視窗跑出螢幕；做法由組員 A 提議。S3 的另一項（全螢幕切回視窗大小不對）在組員 A 關掉平鋪後重測正常，是平鋪造成；切回後等 3 格畫面的修正保留，無副作用 |
| 2026-12-24 | R8 的單一音量由 017 R5 取代：拆成「音樂」「音效」兩條，舊檔的 `volume` 讀成兩條的值（017 R6） | 組員 A 加音樂與音效時要求分開調（`017-audio.md`）；組員 A 2026-12-24 同意只記這一列、R8 和 A3 原文不改、不回 draft（同 001 被 015 取代時的做法） |
| 2026-12-25 | R1 的直排由 024 R2 取代：「設定」「開始遊戲」「退出」橫排在畫面下方；三個鈕的作用不變。R4 面板「置中」的上下位置由 024 R7 取代：移到副標與按鈕列之間 | 組員 B 的 024 換新開始畫面並為每種結局配圖，組員 A 同意（組員 B 轉達）；只記這一列，原文不改、不回 `draft` |
