---
feature: 007-basic-art
owner: 組員 B
status: approved         # draft | approved | done
vision-refs: ["3.1", "3.3", "6"]
---

# 007 — 基本美術

## Spec

### 這個 feature 要解決什麼

到 006 為止畫面只有 wireframe：五種設施都是同色藍方塊，只能靠 9 px 的字分辨；殖民者是同色圓點，看不出誰在工作、睡覺或失能；需求只有數字，看不出誰快出事；時間列與資訊面板直接疊在地圖上。期中範圍刻意不做美術（`SYSTEM.md` §1），期末組內決定加入**基本美術**，風格採**扁平向量**（組員 B 2026-12-15，示意圖 A）。

玩家感受到的：不看字也認得出每種設施；一眼看出每個人在做什麼、誰的狀態危險；介面不再和地圖搶。**只改畫面，遊戲規則一條都不動。**

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 全遊戲的顏色集中在一個配色檔，每個顏色只有一種意義（例如紅色只用於危險）。畫面腳本一律從配色檔取色，不另寫顏色 | 組內 2026-12-15；I1 |
| R2 | 地圖：站外是太空背景，地板與牆有各自的質感與邊緣；格線保留但淡化（放藍圖時要對得準格子）。地圖大小與位置不變（001 A7） | 組內 2026-12-15 |
| R3 | 五種設施與食物、水兩個補給站各有一張扁平向量圖，形狀與主色都不同；圖的長寬比照 `FacilityCatalog.size_of()`。地圖上只畫圖、不寫名字；名字出現在建造選單（附圖示）與資訊面板 | 組內 2026-12-15；I2 |
| R4 | 藍圖用同一張圖畫成半透明，外加虛線框；放置預覽的綠／紅框照 004 R2 | 004 R2；I3 |
| R5 | 殖民者改為俯視人形圖（頭、身體），每人一種衣服顏色，名字照舊顯示在下方 | 組內 2026-12-15；I4 |
| R6 | 殖民者頭上依狀態顯示標記：**失能**（全身轉灰、紅色驚嘆號）＞**睡覺**（z）＞**工作中**（工具）＞其他（無標記）。各狀態的判定見 I5 | 003 R10；006 R6；I5 |
| R7 | 選取中的殖民者腳下有一圈高亮，和他的工作格標記同色 | 002 I7；I6 |
| R8 | 資訊面板的七項需求在「名稱 數字」旁加一條橫條；文字照 003 一字不改，進入警示範圍時橫條轉紅，橫條右側緊接紅色「!」（不只靠顏色）。警示範圍：生理五項與心情低於 30，壓力高於 70 | 003 R5；SC2；I7；Q1 |
| R9 | 時間列的資源加上圖示（食物、水、材料、發展水準）；時間列、資訊面板、建造選單、指派與右鍵選單、除錯列共用一套樣式（底板、圓角、字色），底板不透明，疊在地圖上時字仍清楚 | 005 R2；I8 |
| R10 | 所有文字與其底色的對比至少 4.5:1；地圖上的圖示與其底色至少 3:1 | I9 |
| R11 | 圖檔全部是本 repo 自製的 SVG，由 agent 繪製、Owner 看截圖核准；不用外部素材，不加字型檔 | 組內 2026-12-15；I10 |
| R12 | 只改 `scenes/` 與新增的圖檔、配色檔；不改 `logic/`、遊戲數值與 001–006 的行為 | `SYSTEM.md` S1 |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | `scenes/` 底下除配色檔外，沒有任何 `Color(` 或色碼字面值 | R1 | GUT |
| A2 | `FacilityCatalog` 的每一種設施與兩個補給站都對得到一張圖，載入成功，長寬比等於 `size_of()`；藍圖的透明度小於完工設施 | R3、R4 | GUT |
| A3 | 殖民者標記：失能時為失能（即使手上有工作）；在睡眠艙旁、沒在排隊時為睡覺；站在建造或生產工作的格子上、沒在排隊時為工作中；走路、閒晃、排隊、補給中都無標記 | R6 | GUT |
| A4 | 同時在場的前 6 名殖民者衣服顏色兩兩不同；同一人的顏色在遊戲中不變 | R5 | GUT |
| A5 | 需求橫條：長度與數值成正比；生理五項與心情低於 30、壓力高於 70 時為警示（橫條轉紅且旁有「!」，文字不變）；剛好 30、剛好 70 都不算警示（照 003 的 `Physiology.LOW`） | R8 | GUT |
| A6 | 配色檔裡每一組「文字色／底色」的對比 ≥ 4.5:1，每一組「圖示主色／地板色」≥ 3:1 | R10 | GUT |
| A7 | `logic/` 沒有改動；001–006 的測試全過，既有測試**只有** Q2、Q5 列出的因需求改變而修改，其餘一行不動 | R12 | GUT ＋ `git diff --stat main -- logic test` |
| A8 | 執行遊戲：五種設施與兩個補給站不看名字就分得出；建造選單每項有圖示與名字；藍圖看得出是半透明 | R2、R3、R4 | 手動 |
| A9 | 執行遊戲：讓一人蓋東西、一人去睡，再照 003 A11 持續下 4 級指派讓第三人沒空補給到失能，三種標記都看得到；點選的人腳下有高亮 | R5–R7 | 手動 |
| A10 | 執行遊戲：資訊面板的橫條與警示正確；時間列有資源圖示；面板疊在地圖上時字清楚。與 006 結束時的畫面各截一張圖存證 | R8、R9 | 手動 |

### 不做什麼

- 逐格動畫、走路動作、轉向；shader、粒子、光影；音效與音樂；字型檔
- 危機、結算畫面的美術 —— 那兩個 feature 自己做，沿用本 feature 的配色檔與樣式
- 改地圖大小、格子大小、佈局；鏡頭縮放與移動；設施運作中的變化（例如水耕艙作物長大）、設施損壞的樣子
- 改 `logic/`、遊戲數值、`project.godot` 共用欄位；把 `hud.gd` 拆小（期末重構另開，不和美術混在同一個 PR）

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | 壓力的警示門檻要多少？（生理與心情照 003 用「低於 30」；壓力是越高越糟，到 100 失能） | 組員 B | 已答：70，剛好 70 不算（組員 B 2026-12-15；寫進 R8、A5） |
| Q2 | 哪些既有測試會因需求改變而改？期末規定 agent 不得為了讓測試過而改測試，所以要**事先列出**並由 Owner 核准 | 組員 B | 已答：只改這一條（組員 B 2026-12-15 核准）。AI 讀過全部畫面測試後判定：`test_main_scene.gd` 的 `test_an_incapacitated_colonist_is_drawn_grey` 斷言殖民者都是同一色，R5 改為每人一色後要改。面板文字（R8 保留格式）、補給站標記、建造選單文字的測試都不受影響 |
| Q3 | 007 的驗收測試由誰寫？期末要比較人寫與 agent 寫的測試（分開檔案） | 組員 B | 已答：agent 寫，照 001–006 的做法，算 agent 寫的測試（組員 B 2026-12-15） |
| Q4 | `SYSTEM.md` §1 的修改（「視覺只到 wireframe」限期中）需要組員 A 同意 | 組員 A | 已答：同意（組員 B 轉達，2026-12-15） |
| Q5 | 寫 Plan 時發現第二處：`test_production_panel.gd` 的 `_label()` 逐字讀資源列 `ResourceLabel`。R9 要在每個數字旁加圖示，得把它拆成四組，`_label()` 要改成把四段文字接起來；四條斷言本身一字不改 | 組員 B | 已答：核准（組員 B 2026-12-15） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 顏色集中在一個配色檔，一色一義 | INV | 納入（R1） | 目前顏色寫死在 3 個檔案（`station_map.gd`、`colonist_view.gd`、`hud.tscn`），黃色同時代表殖民者與工作標記 |
| I2 | 地圖上只畫圖、不寫設施名；名字移到選單與面板 | INV | 納入（R3） | 1×1 的衛生艙只有 32 px，放不下 12 px 以上的字 |
| I3 | 藍圖用同一張圖半透明 | INV | 納入（R4） | 不用多畫五張圖，也一眼看得出蓋好後的樣子 |
| I4 | 每人一種衣服顏色 | INV | 納入（R5） | 目前三人完全同色，只能靠名字分 |
| I5 | 四種狀態與優先順序；判定沿用 `Wanderer.is_at_task()`、`Assignment.is_sleep()`、`on_hold`、`Colonist.incapacitated` | INV | 納入（R6） | 都是邏輯層已有的查詢，不必改 `logic/`；排隊與補給不另標，避免頭上標記太多 |
| I6 | 選取高亮 | INV | 納入（R7） | 現在點了人，地圖上看不出點的是誰 |
| I7 | 需求改橫條，警示加「!」 | INV | 納入（R8） | 七個數字要逐一讀；紅綠色弱的人只靠顏色會看錯 |
| I8 | 介面共用一套樣式 | INV | 納入（R9） | 現在是 Godot 預設灰，與地圖風格不搭 |
| I9 | 對比門檻 4.5:1 與 3:1（WCAG 2.2 AA） | INV | 納入（R10） | 目前設施字對比約 2.8:1；用公認標準才寫得成自動測試 |
| I10 | 自製 SVG，不用外部素材 | INV | 納入（R11） | 不用查授權；SVG 是文字，PR 看得到改了什麼，也記得下 agent 畫了什麼、被退回什麼 |

## Plan

### 方案

- **配色**：`scenes/palette.gd`（`class_name Palette extends RefCounted`，只有 `const` 與 static func）：各用途的顏色、`SHIRTS`（6 色）、`static func shirt_for(colonist_id: int) -> Color`（`SHIRTS[(colonist_id - 1) % 6]`，id 由 1 起）、`static func contrast(a: Color, b: Color) -> float`（WCAG 相對亮度，用 `Color.srgb_to_linear()`）、`TEXT_PAIRS`、`ICON_PAIRS`（A6 要檢查的色對）。
- **圖**：`art/facilities/{hygiene_stall,sleep_pod,hydroponics_bay,water_recycler,fabricator}.svg`（1 格 = 64 px，畫布 = `size_of()` × 64）、`art/supply/{food,water}.svg`，`.import` 一起 commit。狀態標記與資源圖示用程式畫（`colonist_view`、`scenes/resource_icon.gd`），不加 SVG；建造選單用 `Art.facility()`。`scenes/art.gd`（`class_name Art`）：`facility(kind: FacilityCatalog.Kind) -> Texture2D`、`supply(need: StringName) -> Texture2D`，皆為 static、用 `preload` 對照表。
- **地圖**：`station_map` 用 `draw_texture_rect()` 畫設施與補給站；藍圖 `modulate.a = Palette.BLUEPRINT_ALPHA` 再加虛線框；站外鋪太空底色與固定亂數種子的星點。`supply_labels()` 保留（測試在用），地圖不再畫字。
- **殖民者**：`colonist_view` 改畫頭與身體；`body_color()` 回 `Palette.shirt_for(id)`，失能回 `Palette.DOWN`。新增 `var walker: Wanderer`、`var selected := false`、`enum Mark { NONE, WORKING, SLEEPING, DOWN }`、`static func mark_for(colonist: Colonist, walker: Wanderer) -> Mark`：失能 → `DOWN`；`is_at_task()` 且未 `on_hold` 時，`is_sleep()` → `SLEEPING`，`facility_id != NO_FACILITY`（建造與生產）→ `WORKING`；其餘 `NONE`。`main` 在 `_show_colonist` 設 `walker`，點選時設 `selected`。
- **面板**：`scenes/need_bars.gd`（`class_name NeedBars extends Control`）：`const STRESS_WARN := 70.0`、`static func is_warning(need: StringName, value: float) -> bool`、`set_rows(rows: Array)`（每列 `{value, warning}`）。`hud.tscn` 把 `InfoBody`、`InfoMind` 各放進 HBox，右邊接 `NeedBars`；警示列由 `NeedBars` 畫紅色橫條與「!」，`_needs_text` 不變；`_shown_value` 對壓力比照 `LOW` 的規則（70.4 顯示 71，不顯示 70）。
- **樣式**：`scenes/ui_theme.gd`（`static func build() -> Theme`：`StyleBoxFlat` 不透明底板、圓角 8、字色取自 `Palette`），`hud._ready()` 設給時間列、資訊面板、除錯列與三個選單；不設 `project.godot` 的全域 theme。資源列拆成四組「圖示＋Label」（Q5）；建造選單按鈕加 `icon`，文字不變。
- 沒採用：殖民者用 SVG 再 `modulate` 換色（頭和身體會一起被染色）。實作時注意：失能優先於睡覺；id 死後不回收，第 7 人與第 1 人同色是預期；拆除、取消藍圖後地圖要重畫（沿用 `_drawn`）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `scenes/palette.gd`、`art.gd`、`need_bars.gd`、`ui_theme.gd`、`resource_icon.gd`；`art/**/*.svg` | 新增 | 配色、圖、橫條、樣式 |
| `scenes/station_map.gd`、`colonist_view.gd`、`main.gd`、`hud.gd`、`hud.tscn`、`build_menu.gd` | 修改 | 改畫圖、取色、狀態、面板 |
| `test/test_palette.gd`、`test_art.gd`、`test_colonist_marks.gd`、`test_need_bars.gd` | 新增 | A1–A6（agent 寫，Q3） |
| `test/test_main_scene.gd`（Q2）、`test_production_panel.gd` 的 `_label()`（Q5） | 修改 | 只改這兩處 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| SVG 匯入為 `CompressedTexture2D`、`CanvasItem.draw_texture_rect()`／`draw_colored_polygon()`／`draw_arc()`、`Theme.set_stylebox()`／`set_color()`／`set_font_size()`、`Control.theme`、`StyleBoxFlat`、`Button.icon`、`TextureRect`、`Color.srgb_to_linear()`、`DirAccess.get_files_at()` | 已驗證（2026-12-15 本機 4.7.2 實測） | `docs.godotengine.org/en/4.7/classes/` 各類別頁 |

### Tasks
每個 task 結束都跑 001–007 全部 GUT，並查 A7。T1–T3 已完成（`60707d6`、`a81f3a8`、`57ac430`）。

- [x] **T1** — `Palette`；`station_map`、`colonist_view`、`hud.tscn` 改從配色檔取色（換成 A 版配色，形狀不變） ／ 驗收：A1、A6
- [x] **T2** — 七張 SVG 與 `Art`；地圖背景、地板、牆，設施與補給站改畫圖，藍圖半透明 ／ 驗收：A2、A8
- [x] **T3** — 殖民者人形、衣服顏色、狀態標記、選取高亮；改 Q2 那條測試 ／ 驗收：A3、A4、A9
- [ ] **T4** — 需求橫條與警示、介面樣式、資源列與建造選單圖示；改 Q5 的 `_label()` ／ 驗收：A5、A10

## Gate A — 實作前核准

Owner：組員 B　日期：2026-12-15　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：
讀了 007-basic-art.md 全文和 SYSTEM.md 修改的部分。既有測試只改兩處：Q2 的殖民者顏色和 Q5 的資源列讀法。兩處都是需求改了才改，斷言的值不變；logic/ 不動，由 A7 用 git diff 檢查。壓力門檻定 70，Plan 讓 70.4 顯示成 71，避免畫面寫「70」卻亮警示。2026-12-15 重簽：R8、A5 改為警示畫在橫條欄（文字不動），既有測試仍只改 Q2、Q5 兩處。

## Gate B — merge 前

PR：#__　Owner 自審日期：____　退回次數：__

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-15 | 初版（Spec） | 期末加入基本美術；組員 B 選定扁平向量 |
| 2026-12-15 | Q1、Q3 已答：壓力警示門檻 70；驗收測試由 agent 寫 | 組員 B 決定 |
| 2026-12-15 | Q2 已答；I1–I10 全部納入；補上 Plan；新增 Q5 並已答；Q4 已答 | 組員 B 核准；Q5 是寫 Plan 時才發現的第二處測試修改；組員 A 同意 `SYSTEM.md` 修改 |
| 2026-12-15 | R8、A5 改為警示只畫在橫條欄（紅色橫條＋「!」），文字不變；Plan 改為狀態標記與資源圖示用程式畫、T1 換配色 | T4 前發現 `test_info_panel.gd` 有 3 條逐行比對「喝 29」等文字的斷言，「!」加進文字就會失敗，且 `Label` 不能單行變紅；組員 B 選 A，不改任何測試。T2 的測試限定 `art/` 剛好 7 張圖，所以圖示改用程式畫 |
