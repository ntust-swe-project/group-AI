---
feature: 019-ui-style
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["3.3", "6"]
---

# 019 — 介面風格

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

012 的介面樣式（深灰藍底板、細邊、圓角、Godot 預設字型）組員 A 覺得太素、沒個性，開始與設定面板尤其單調，和 014 的封面圖也不搭。本 feature 把同一套樣式改成**科幻控制台**風格，並換上 Noto Sans TC 字型；**版面不動**，各面板的位置、排列、文字都照舊。不用素材包（組員 A 不採用 ui-pack-space-expansion）。

另外把工具列的「取消藍圖」「取消修理」合成一個「取消」：框到什麼就取消什麼。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 全部介面（時間列、資訊面板、建造選單、工具列、除錯列，開始、設定、事件、結算面板）改用科幻控制台樣式：深海軍藍不透明底板、青色亮邊與青色重點色、切角（不是圓角）。仍是一套共用樣式，取代 012 R9 的外觀；「共用、底板不透明、疊在地圖上字仍清楚」照舊 | 組員 A 2026-12-24；012 R9 |
| R2 | 開始、設定、事件、結算面板的標題用粗體，標題下有一條青色標題線 | 組員 A 2026-12-24（開始、設定面板單調）；I2 |
| R3 | 工具列中選中的工具（含建造選單打開時的「建造」）以青色重點色填滿、深色字，一眼看出正在用哪個。開始畫面的「開始遊戲」、結算畫面的「再玩一次」也用重點色 | 組員 A 2026-12-24；I1 |
| R4 | 所有遊戲文字改用 Noto Sans TC（SIL OFL 1.1）：介面、地圖上的人名與優先度數字。字型檔放 `fonts/`，附 `fonts/OFL.txt`，來源寫在 `fonts/CREDITS.md`。取代 012 R11 的「不加字型檔」 | 組員 A 2026-12-24；Q1；I3、I4 |
| R5 | 只改樣式：面板位置、大小、排列、字級、所有文字一字不改（R7 的工具名、R9 的事件選項位置除外；標題線與新字型讓跟著內容長高的面板高出幾 px 不算）；配色檔仍是唯一取色處（012 R1） | 組員 A 2026-12-24；012 R1 |
| R6 | 新的文字色與圖示色照 012 R10 的門檻：文字 ≥ 4.5:1，圖示 ≥ 3:1，全部加進配色檔的檢查清單；面板與按鈕的邊框色是裝飾，不檢查（同 012） | 012 R10 |
| R7 | **取代 013 R1、R3 的兩個取消**：工具列變成「建造、拆除、取消、修理、優先度」。「取消」套用到框內的藍圖（全退，004 R7）與已下單的修理（全退，011 R2），其餘不動。018 的「取消修理」游標 `cursor_disabled` 不再使用（圖檔保留），「取消」用 `cross_large`，其他游標不變 | 組員 A 2026-12-24；013 R1、R3 |
| R8 | 配色由 agent 做 2–3 版截圖，組員 A 選定（Q3） | 組員 A 2026-12-24；012 R11 的做法 |
| R9 | 事件面板的選項放在面板底部：內文在上、撐滿中間的空間，選項（以及選人時的人選、預覽、返回，選完後的「繼續」）貼著面板下緣；選項之間、人選之間的垂直間距 12 px。面板大小與位置不變 | 組員 A 2026-12-24（看 T1 截圖後） |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | `UiTheme`：面板與按鈕的底色、邊色取自配色檔，切角；預設字型是 Noto Sans TC；標題樣式為粗體並有青色底線；選中（按下）的按鈕與「開始遊戲」「再玩一次」的底色是重點色。HUD 的 5 塊與開始、設定、事件、結算面板都套用它，四個面板的標題都用標題樣式 | R1–R4 | GUT |
| A2 | 地圖上的人名與優先度數字用 Noto Sans TC | R4 | GUT |
| A3 | 012 的配色測試照過：`scenes/` 除配色檔外沒有顏色字面值；每組文字色對 ≥ 4.5:1、圖示色對 ≥ 3:1，新的文字色與圖示色都在清單裡 | R5、R6 | GUT |
| A4 | 「取消」框到藍圖、已下單的修理、其他設施各一：藍圖消失、修理撤單，材料全退，其他不動；工具列正好是建造、拆除、取消、修理、優先度，沒有「取消藍圖」「取消修理」 | R7 | GUT |
| A5 | `logic/` 只有 `facility_tool.gd` 改動；其餘既有測試全過，既有測試**只有** Q2 列出的修改 | R5、R7 | GUT ＋ `git diff --stat` |
| A6 | `fonts/` 有字型檔、`OFL.txt`、`CREDITS.md`（來源網址與授權） | R4 | 檢查 |
| A8 | 事件面板：剛跳出、選人中、選完後三種狀態，最下面那個控制項都貼著面板下緣，內文在它上面；選項、人選的間距 12 px | R9 | GUT |
| A7 | 執行遊戲，截圖開始、設定、遊戲中（選一人、選一工具、打開建造選單）、事件、結算：都是科幻控制台樣式、中文是 Noto Sans TC、選中的工具看得出、字清楚、版面與 019 前的截圖相同 | R1–R5、R7 | 手動 |

### 不做什麼

- 改版面：面板位置、大小、排列、字級、文字（R7 的工具名、R9 的事件選項位置除外）；改遊戲數值；拆除、修理、優先度工具的行為
- 素材包、圖片做的面板或按鈕（九宮格貼圖）；半透明底板；動畫、發光 shader、掃描線
- 改地圖、設施圖、殖民者、封面圖（014）的畫法與顏色；游標（018）；背景動態（020）
- 改 `project.godot`：字型由 `UiTheme` 與地圖腳本設定，不設專案預設字型

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | R4 推翻 012 R11「不加字型檔」，012 的 Owner 是組員 B，要組員 B 同意 | 組員 B（組員 A 轉達） | 已答：同意（組員 A 轉達，2026-12-24；寫進 R4） |
| Q2 | 哪些既有測試會改？AI 讀過後判定只有這些，都因 R7 而改：`test_facility_tool.gd` 的 `test_each_tool_picks_exactly_the_facilities_r3_lists`（取消多選到修理中的那座、刪 `CANCEL_REPAIR` 一行）、`test_cancel_removes_blueprints_and_refunds_them`（框改成只含藍圖）、`test_cancel_repair_calls_orders_off_and_refunds_them`（改用「取消」、框改成只含修理中的那座）、`test_only_repair_can_be_refused`（清單刪 `CANCEL_REPAIR`）；`test_tool_bar.gd` 的 `test_the_toolbar_has_the_five_tools_and_priority_three`（改四個工具）；`test_repair_panel.gd` 的 `test_cancel_repair_gives_ten_back_and_shows_broken_again`（`CANCEL_REPAIR` 改 `CANCEL`）；merge 018 後，`test_cursors.gd` 的 `test_arrows_point_with_their_tip`（清單刪 `cursor_disabled`）、`test_each_tool_shows_its_picture_and_leaving_it_the_arrow`（刪 `CANCEL_REPAIR` 一行）。另因 I1：`test_need_bars.gd` 的 `test_the_overlay_panels_use_the_ui_style` 抓面板的第一個按鈕，現在是重點色的「開始遊戲」「再玩一次」，改成抓第一個一般按鈕，斷言不改（T1 跑測試時發現） | 組員 A | 已答：核准這 9 個（組員 A 2026-12-24；第 7 個、`test_cursors.gd` 的 2 個同日補核准） |
| Q3 | 配色的實際色碼 | 組員 A | 已答：A 版「深海青」（組員 A 2026-12-24 看三版截圖後選定；R8） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 「開始遊戲」「再玩一次」這類主要按鈕也用青色重點色（實作時也用粗體，S3 後組員 A 同意保留） | INV | 納入（R3；組員 A 2026-12-24） | 開始畫面一眼看出該按哪個；但會和 R3「選中工具」用同一個顏色 |
| I2 | 標題用粗體（字型的 wght 700） | INV | 納入（R2；組員 A 2026-12-24） | 標題和內文同粗細時層次不明顯；同一個字型檔，不另加檔 |
| I3 | 地圖上的人名與優先度數字也換字型（不只介面） | INV | 納入（R4；組員 A 2026-12-24） | 同一畫面兩種字型不一致 |
| I4 | 字型整檔（約 11.9 MB）放進公開 repo，不裁切字集 | INV | 納入（R4；組員 A 2026-12-24） | OFL 允許隨遊戲散布；裁切成只含用到的字，之後新增的事件文字可能缺字 |

## Plan

### 方案

- **字型**：`fonts/NotoSansTC-wght.ttf`（Google Fonts 的可變字重版，`github.com/google/fonts` 的 `ofl/notosanstc/`）。`UiTheme` 用 `Theme.default_font` 設成它；標題用 `FontVariation`（`base_font` 同一檔、`variation_opentype` 設 `wght` 700）。地圖的優先度數字從 `ThemeDB.fallback_font` 改成同一字型；人名的 `Label`（`colonist_view.tscn`）套 `UiTheme`。
- **切角**：`StyleBoxFlat.corner_detail = 1`，圓角就畫成斜切角，不用貼圖。
- **標題**：`Theme.set_type_variation("TitleLabel", "Label")`，標題樣式是只有底邊的 `StyleBoxFlat`（青色）＋粗體字；四個面板的 `Title`（結算是 `Headline`）設 `theme_type_variation`。
- **選中的工具**：`Button` 的 `pressed`、`hover_pressed` 樣式用重點色填滿，字色用深色；`ButtonGroup` 本來就讓選中的工具保持按下。「建造」鈕現在不是切換鈕，`build_menu.gd` 讓它在選單打開時保持按下（`set_pressed_no_signal`），按法不變。
- **主要按鈕**：`Theme.set_type_variation("AccentButton", "Button")`，重點色底；`StartButton`、`PlayAgainButton` 設 `theme_type_variation`（I1）。
- **配色**：`Palette` 改現有常數的值（`PANEL`、`PANEL_EDGE`、`BUTTON*`、`TEXT*`），新增 `ACCENT`、`ACCENT_TEXT` 等，加進 `TEXT_PAIRS`、`ICON_PAIRS`。T1 先在 scratchpad 截 2–3 版給組員 A 選。
- **取消**：`FacilityTool.Tool` 刪 `CANCEL_REPAIR`；`CANCEL` 對藍圖呼叫 `Construction.cancel()`、對已下單的修理呼叫 `Production.cancel_repair()`。`ToolBar.LABELS` 改成四個工具。
- **事件選項靠下**：`event_panel.tscn` 的 `Text` 設 `size_flags_vertical` 為撐滿（EXPAND_FILL），其下的控制項就被推到面板底部（三種狀態下 `Text` 都看得到）；不改面板大小與腳本（R9）。
- 012、013 的 changelog 各加一列，指向本 feature 取代的需求（同 017 對 016 R8 的做法）。
- 考慮過但沒採用：素材包（組員 A 不採用）；專案預設字型（要改 `project.godot`）；裁切字集（I4）；用 `StyleBoxTexture` 畫切角（要加圖檔，`art/` 只放 SVG）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `fonts/NotoSansTC-wght.ttf`（＋`.import`）、`fonts/OFL.txt`、`fonts/CREDITS.md` | 新增 | R4 |
| `scenes/palette.gd`、`scenes/ui_theme.gd` | 修改 | R1–R3、R6 |
| `scenes/start_panel.tscn`、`settings_panel.tscn`、`event_panel.tscn`、`summary_panel.tscn` | 修改 | 標題、主要按鈕設 `theme_type_variation`（R2、R3）；事件的內文往下撐滿、選項間距 12 px（R9） |
| `scenes/station_map.gd`、`scenes/colonist_view.gd` 或 `.tscn` | 修改 | 地圖文字的字型（R4） |
| `logic/facility_tool.gd`、`scenes/tool_bar.gd`、`scenes/cursors.gd`、`ui/CREDITS.md` | 修改 | R7 |
| `scenes/build_menu.gd`、`scenes/need_bars.gd` | 修改 | 選單打開時「建造」鈕保持按下（R3）；需求條底軌改用 `BAR_TRACK`（R6） |
| `test/test_ui_style.gd` | 新增 | A1、A2、A8 |
| Q2 列的三個測試檔；`test/test_facility_tool.gd` 加一條 A4 | 修改 | A4 |
| `docs/specs/features/012-basic-art.md`、`013-toolbar.md`、`018-cursor.md` | 修改 | changelog 各一列 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `StyleBoxFlat.corner_detail`／`border_width_*`／`set_corner_radius_all` | 已驗證 | `class_styleboxflat.html` |
| `Theme.default_font`／`set_type_variation`／`set_font`／`set_stylebox`；`Control.theme_type_variation` | 已驗證 | `class_theme.html`、`class_control.html` |
| `FontVariation.base_font`／`variation_opentype`；`FontFile`（`load()` 讀 `.ttf`） | 已驗證 | `class_fontvariation.html`、`class_fontfile.html`；以上全部在本機 4.7.2 以 `ClassDB.class_has_method` 確認存在 |

### Tasks

- [x] **T1** — 字型檔與授權；配色 2–3 版截圖給組員 A 選；`Palette`、`UiTheme`（切角、字型、標題、選中工具）；四個面板的標題；地圖文字字型；事件選項靠下 ／ 驗收：A1、A2、A3、A6、A8
- [x] **T2** — 「取消」合併 ／ 驗收：A4、A5

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准；加 R9 後同日重簽核准；R9 加間距、R6 改字、R7 加游標、改回保留圖檔、S3 後 R5 改字後再次重簽核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：科幻控制台風格、只改樣式不動版面；換 Noto Sans TC（整檔進 repo，組員 B 同意推翻 012 R11）；「取消藍圖」「取消修理」合成「取消」，因此改 Q2 列的 6 個測試。配色 Q3 延到 T1 看截圖選。

## Gate B — merge 前

PR：#44　Owner 自審日期：2026-12-24　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1–A6、A8 | ✅ | GUT 870/870，S3 Verifier 跑兩次全過；並逐條對照程式碼（`logic/` 只改 `facility_tool.gd`、既有測試只改 Q2 的 9 個、`fonts/` 三個檔）。T1、T2 各有一次 S2 審查 |
| A7 | ✅ | 組員 A 於 Godot 手動驗收（2026-12-24）；S3 Verifier 截圖佐證。其指出的面板變高、主要按鈕粗體、邊框偏暗，組員 A 決定 R5 改字、粗體保留、邊框不改 |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A 對現有介面不滿意，選科幻控制台風格、加 Noto Sans TC，並要求兩個取消合一 |
| 2026-12-24 | Q3 已答（A 版）；加 R9（事件選項靠下）、A8，R5 與「不做什麼」加上例外；Q2 加第 7 個測試；需求條底軌另用一色（配色檔 `BAR_TRACK`）；status 回 draft，組員 A 同日重簽 | 組員 A 看 T1 的三版截圖後選 A，並要求事件的選項靠下放；新的面板邊色當底軌時綠、紅條對比不到 3:1；重點色按鈕讓 012 一個測試抓錯按鈕 |
| 2026-12-24 | R9、A8 加上選項與人選的垂直間距 12 px（原本 4 px）；組員 A 同日重簽 | 組員 A 看 T1 截圖後覺得按鈕太擠，核准 12 px |
| 2026-12-24 | R6、A3 改為只檢查新的文字色與圖示色，邊框色不檢查；plan 的檔案表補 `need_bars.gd`；組員 A 同日重簽 | T1 審查 agent 指出 `BUTTON_EDGE` 不在檢查清單；邊框是裝飾，012 也沒檢查過 |
| 2026-12-24 | merge main（含 018）；R7 加上拿掉 018 的「取消修理」游標並刪圖檔；Q2 加 `test_cursors.gd` 的 2 個測試（共 9 個）；檔案表跟著改；組員 A 同日重簽 | 018 已 merge，仍對照 `CANCEL_REPAIR`；組員 A 選刪掉不再使用的圖檔 |
| 2026-12-24 | R7 改為保留 `cursor_disabled.png`（不刪），`ui/CREDITS.md` 標未使用 | 刪檔會讓 `test_cursors.gd` 第三個測試（8 張 PNG）失敗；組員 A 選用原本的檔案 |
| 2026-12-24 | R5 加上「標題線與字型讓面板高出幾 px 不算」；I1 記下主要按鈕也是粗體；填驗收結果；組員 A 同日重簽 | S3 Verifier 量到開始等面板高了約 8 px、主要按鈕用了粗體；組員 A 接受兩者，邊框顏色不改 |
| 2026-12-25 | R1 的面板底板、R2 的標題線，在開始畫面的部分由 024 R2 取代：沒有中央面板，改用 900 字重的大標題、沒有標題線；設定、事件、結算面板不變 | 組員 B 的 024 換新開始畫面並為每種結局配圖，組員 A 同意（組員 B 轉達）；只記這一列，原文不改、不回 `draft` |
