---
feature: 022-debug-tools
owner: 組員 A
status: done           # draft | approved | done
vision-refs: []
---

# 022 — 正式版隱藏除錯列

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

除錯列（下一天、加殖民者、無敵、材料 +100、觸發事件；001 R10、007 R14、008 R9）一直顯示，匯出給玩家的正式版也看得到，按「無敵」或「材料 +100」就繞過了危機。本 feature 讓正式版預設看不到除錯列；展示或驗收時需要，用啟動參數 `--debug-tools` 叫出來。在編輯器裡執行、跑 GUT 時照舊顯示，既有的手動驗收不受影響。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 用 release 範本匯出的遊戲，預設看不到除錯列，五個按鈕都按不到 | 組員 A 2026-12-24 |
| R2 | 啟動參數有 `--debug-tools` 時，正式版也顯示除錯列，按鈕照 001 R10、007 R14、008 R9 作用 | 組員 A 2026-12-24 |
| R3 | 在編輯器裡執行、跑 GUT、用 debug 範本匯出時，除錯列照舊顯示，不用加參數 | 001 R10（驗收靠它）；I2 |
| R4 | `-d`、`--debug` 不叫出除錯列（引擎自己會吃掉這兩個參數，遊戲收不到） | Q1 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 判斷函式：debug 版本 → 開；release 且無參數 → 關；release 且 `--debug-tools` 在一般參數或 `--` 之後的參數 → 開；release 且只有 `-d`、`--debug`、`--debug-tool` → 關 | R1–R4 | GUT `test_debug_switch.gd` |
| A2 | 主場景的 HUD 設為關時，除錯列和五個按鈕都不在畫面上（`is_visible_in_tree()` 為假），五個按鈕都是停用；設為開時都在、都可按；GUT 裡開啟主場景預設是開；整套 GUT 全過 | R1–R3 | GUT `test_debug_switch.gd` |
| A3 | 用 release 範本匯出 Windows 版：直接開，沒有除錯列；用 `group-AI.exe --debug-tools` 開，除錯列出現，按「下一天」天數 +1。macOS 版用 `open group-AI.app --args --debug-tools` 同樣驗一次 | R1、R2 | 手動 |

### 不做什麼

- 改五個按鈕的作用、加除錯快捷鍵、加設定選項來開關除錯列
- 在 `main` 或邏輯層擋除錯動作（看不到就按不到，訊號接線不動）
- 結算畫面標註「用過除錯」
- 改 CI、匯出設定或 `project.godot`（另由 `ci/release` 的 repo 雜務處理）

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 參數名稱：組員 A 先提 `--debug` 或 `-d`。實測（4.7.2 release 範本匯出的測試專案）這兩個被引擎吃掉，遊戲收不到；`-- --debug` 收得到但要多打 `--`；引擎不認得的名稱直接打就收得到 | 組員 A | 已答：用 `--debug-tools`（2026-12-24） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | `--debug-tools` 放在 `--` 之後也算（`group-AI.exe -- --debug-tools`） | INV | 納入（R2） | 4.7 文件說直接傳自訂參數「不建議，引擎可能丟掉或改掉」，建議放在 `--` 之後；兩種都收，哪天直接打失效時還有另一種寫法 |
| I2 | 用 `OS.is_debug_build()` 分正式版：編輯器與 debug 範本為真、release 範本為假 | INV | 納入（R3） | 不用另加匯出設定或 feature tag；GUT 用編輯器執行檔跑，既有測試不用改 |
| I3 | release 說明寫上 `--debug-tools` 的用法（Windows 與 macOS 各一行） | INV | 納入（發 release 時） | 助教或展示的人不知道有這個參數；說明在發 release 時寫，不在本 feature 的檔案裡 |
| I4 | 001、007、008 已 done：各在 changelog 加一列指向本 feature，不回 draft、原文不改 | INV | 納入 | 同 015 I2、016 R8 的做法 |

## Plan

### 方案

- `scenes/hud.gd` 加 `const DEBUG_SWITCH := "--debug-tools"` 與純函式 `static func debug_tools_on(debug_build: bool, args: PackedStringArray, user_args: PackedStringArray) -> bool`：`debug_build` 為真就開，否則看 `args` 或 `user_args` 有沒有 `DEBUG_SWITCH`（完全相同才算）。
- `hud.gd` 加 `func set_debug_tools(on: bool)`：設 `%DebugBarPanel.visible = on`，五個按鈕 `disabled = not on`。`_ready()` 最後呼叫 `set_debug_tools(debug_tools_on(OS.is_debug_build(), OS.get_cmdline_args(), OS.get_cmdline_user_args()))`。
- 4.7 文件沒寫明隱藏的 Control 收不收滑鼠，所以按鈕另外設停用（文件寫明停用的按鈕不能按），R1 的「按不到」不靠隱藏；`main` 的訊號處理不動。除錯列在左下角獨立錨定，隱藏後其他介面位置不變。
- 測試直接呼叫 `debug_tools_on` 與 `set_debug_tools`，不用匯出。正式版的實際行為由 A3 在 S3 手動驗（本機匯出 release 版給組員 A），不另開 task。
- 考慮過但沒採用：匯出設定加自訂 feature tag 再用 `OS.has_feature` 判斷（多一個要同步的設定，debug 匯出也要另外處理）；把除錯列從場景移掉、用程式產生（改動大，012/019 的樣式測試要跟著改）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `scenes/hud.gd` | 修改 | R1–R4 |
| `test/test_debug_switch.gd` | 新增 | A1、A2 |
| `docs/specs/features/001-base-skeleton.md`、`007-crisis-ending.md`、`008-events.md` | 修改 | changelog 各一列（I4） |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `OS.is_debug_build()`：編輯器與 debug 範本回真，release 範本回假 | 已驗證；另在 release 匯出實測為假 | `docs.godotengine.org/en/4.7/classes/class_os.html` |
| `OS.get_cmdline_args()`：不含引擎處理過的參數；`OS.get_cmdline_user_args()`：`--` 之後的參數；兩者回 `PackedStringArray` | 已驗證；release 匯出實測 `--debug-tools` 在前者、`-- --debug-tools` 在後者 | `class_os.html` |
| `-d`／`--debug` 是引擎參數（本機 stdout 除錯器），release 範本也認得 | 已驗證；release 匯出實測兩個陣列都收不到 | `docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html` |
| `CanvasItem.visible`（隱藏時子節點一起隱藏）、`is_visible_in_tree()`（看祖先） | 已驗證 | `class_canvasitem.html` |
| `BaseButton.disabled`：為真時不能按也不能切換 | 已驗證 | `class_basebutton.html` |

### Tasks

- [x] **T1** — `debug_tools_on`、`set_debug_tools`、`_ready` 接上；`test_debug_switch.gd`；001、007、008 changelog ／ 驗收：A1、A2

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文。正式版預設隱藏除錯列並停用按鈕，用 `--debug-tools`（直接打或放在 `--` 之後）叫出；`-d`、`--debug` 被引擎吃掉所以不用；I1–I4 照建議納入。（組員 A 口頭核准，agent 代填）

## Gate B — merge 前

PR：#49　Owner 自審日期：2026-12-25　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1、A2 | ✅ | GUT `test_debug_switch.gd` 7/7，全套 968/968；T1 審查 agent 逐條對過 |
| A3 | ✅ | 組員 A 用本機匯出的 release 版手動驗收（2026-12-25）：直接開沒有除錯列，`--debug-tools` 開有、「下一天」可用 |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A：釋出版不該能用除錯面板 |
