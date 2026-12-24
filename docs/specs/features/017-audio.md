---
feature: 017-audio
owner: 組員 A
status: done           # draft | approved | done
vision-refs: ["4.4"]
---

# 017 — 音樂與音效

預算 ≤ 150 行。超了就把 feature 切小。

## Spec

### 這個 feature 要解決什麼

遊戲現在沒有任何聲音。本 feature 加兩首背景音樂：平常播一般音樂，隕石落下後切到危機音樂一陣子再切回來。另外加一組音效。設定裡的音量拆成「音樂」和「音效」兩條，取代 016 的單一音量。

### 需求

| # | 需求 | 來源 |
| --- | --- | --- |
| R1 | 一般音樂 `normal.mp3` 從開始畫面就循環播放，遊戲中、結算畫面都是它 | 組員 A 2026-12-24 |
| R2 | 一波隕石落下時切到危機音樂 `danger.mp3`（循環）；最後一波落下後過 30 秒（真實時間，Q2）切回一般音樂。期間再來一波就重新計時。隕石落下前不切，不預告（SC3） | 組員 A 2026-12-24；007 R3 |
| R3 | 換曲時淡出淡入約 1 秒，不會突然斷掉 | INV（I1） |
| R4 | 音效：按鈕點擊、放下藍圖、設施蓋好、隕石撞擊、事件跳出、殖民者倒下、勝利、失敗。用 Kenney 的 CC0 音效，挑哪幾個見 Q3、`audio/CREDITS.md` | 組員 A 2026-12-24 |
| R5 | 設定面板的「音量」換成「音樂」「音效」兩條 0–100 的滑桿，各管一個音軌，預設都是 80；0 時那個音軌靜音。取代 016 R8 | 組員 A 2026-12-24 |
| R6 | 舊的設定檔只有一個 `volume` 時，兩條都用那個值 | 016 R9 |
| R7 | 每個音檔的來源和授權寫在 `audio/CREDITS.md` | VISION §10 |
| R8 | 暫停時音樂照常播；「再玩一次」從一般音樂重新開始 | INV（I2） |

### 驗收條件

| # | 驗收條件 | 對應需求 | 驗法 |
| --- | --- | --- | --- |
| A1 | 選曲邏輯：一開始是一般；一波落下後是危機；最後一波後未滿 Q2 秒仍是危機，滿了切回一般；中途再來一波重新計時；邏輯 class 不是 `Node` | R1、R2 | GUT |
| A2 | 主場景：一開始播一般音樂、循環；觸發一波隕石後切到危機音樂；兩首各在自己的 `Music` 音軌上；換曲有淡出淡入 | R1–R3、R8 | GUT |
| A3 | 每種音效在該發生的事情上播一次（R4 的八種），都在 `SFX` 音軌上；按鈕點擊涵蓋開始、結算、設定、HUD、工具列的按鈕 | R4 | GUT |
| A4 | 設定：音樂、音效兩條滑桿各自存檔並設定各自音軌的音量，0 時靜音；舊檔的 `volume` 讀成兩條的值；016 的其餘設定測試照過 | R5、R6 | GUT |
| A5 | `audio/CREDITS.md` 列出每個音檔的來源與授權 | R7 | 檢查 |
| A6 | 執行遊戲：開始畫面聽得到一般音樂；隕石落下後換成危機音樂，過一陣子換回；音效清楚、不刺耳；兩條音量滑桿都有效 | R1–R5 | 手動 |

### 不做什麼

- 依天數或結局換曲；結算畫面專屬音樂；立體聲定位
- 隕石落下前的任何聲音提示（SC3）
- 改 `project.godot`：音軌在執行時建立，不用 bus layout 檔

### 開放問題

| # | 問題 | 誰能答 | 狀態 |
| --- | --- | --- | --- |
| Q1 | `danger.mp3`、`normal.mp3` 的來源網址或作者、授權名稱（寫進 CREDITS） | 組員 A | 已答：Pixabay Content License。`normal.mp3` = 〈Centering - Heavy Ambiance〉Tim_Kulig_Free_Music（pixabay.com/music/ambient-centering-heavy-ambiance-635227）；`danger.mp3` = 〈Countdown Trailer (60sec)〉AudioDollar（pixabay.com/music/action-countdown-trailer-60sec-651143）。不需標示作者；禁止「原樣單獨散布」，repo 是公開的，原檔放進 repo 是否算單獨散布見 I3 |
| Q2 | 最後一波隕石後，危機音樂播多久才切回？（AI 建議 30 秒真實時間；一天 300 秒，一天 3 波） | 組員 A | 已答：30 秒（R2） |
| Q3 | 用 Kenney 哪幾包？（AI 建議 Interface Sounds、Impact Sounds、Sci-fi Sounds，都是 CC0。請下載 zip 放到一個新的空資料夾，告訴我路徑；我挑好八個再給你聽） | 組員 A | 已答：Interface Sounds、Sci-fi Sounds，另加 Music Jingles（事件 STEEL12、失敗 NES13）；組員 A 試聽選定，清單見 `audio/CREDITS.md`。勝利用 Pixabay 的 brass fanfare（u_ss015dykrt，Pixabay Content License，同 Q1、I3） |

### AI 提出、待人類決定

| # | AI 提出什麼 | 標記 | 決定 | 理由 |
| --- | --- | --- | --- | --- |
| I1 | 換曲時淡出淡入 1 秒 | INV | 納入（R3） | 直接切很突兀 |
| I2 | 暫停時音樂照播；「再玩一次」重載場景時音樂從頭開始 | INV | 納入（R8） | 不做 autoload，不動 `project.godot` |
| I3 | 音樂原檔照樣 commit 進公開 repo，CREDITS 寫明來源與授權、註明只供本遊戲使用 | INV | 納入（R7） | Pixabay 授權允許用在作品裡，但禁止原樣單獨散布；遊戲要能從 repo 直接跑起來就得附音檔。另一個做法是只在 release 的匯出檔裡附音檔，repo 不放 |

## Plan

### 方案

- **檔案**：音檔放 `audio/music/`、`audio/sfx/`（`art/` 只放 SVG，012 的測試會擋）；`audio/CREDITS.md`。循環在程式裡設 `AudioStreamMP3.loop`，不改匯入設定。
- **邏輯** `logic/music_director.gd`（`MusicDirector`，`RefCounted`）：`on_wave()`、`advance(real_seconds)`、`track()` → `NORMAL`／`DANGER`。
- **場景** `scenes/music_player.gd`：兩個 `AudioStreamPlayer` 互相淡入淡出（`Tween`），放在 main 底下；main 在 `_mark_waves` 有波次時呼叫 `on_wave()`。
- **音效** `scenes/sfx.gd`：一個節點、每種音效一個 `AudioStreamPlayer`，`play(name)`；main 接上各事件。按鈕點擊用一個共用函式掛到所有 `BaseButton.pressed`。
- **音軌**：`SettingsApply` 確保 `Music`、`SFX` 兩個音軌存在（`AudioServer.add_bus`、`set_bus_name`、`set_bus_send` 到 Master），音量各自套。`GameSettings` 的 `volume` 換成 `music_volume`、`sfx_volume`。
- 016 的 changelog 加一列，指向本 feature 取代 R8。
- 考慮過但沒採用：autoload 讓音樂跨「再玩一次」不中斷（要改 `project.godot`）；Python 合成音效（組員 A 選 Kenney）。

### 要動的檔案

| 檔案 | 新增／修改 | 做什麼 |
| --- | --- | --- |
| `audio/music/*.mp3`、`audio/sfx/*`、各自的 `.import`、`audio/CREDITS.md` | 新增 | R1、R2、R4、R7 |
| `logic/music_director.gd`、`scenes/music_player.gd`、`scenes/sfx.gd` | 新增 | R1–R4、R8 |
| `logic/game_settings.gd`、`scenes/settings_apply.gd`、`scenes/settings_panel.*` | 修改 | R5、R6 |
| `scenes/main.gd`、`main.tscn` | 修改 | 接音樂、音效 |
| `test/test_music_director.gd`、`test_audio.gd`；`test_game_settings.gd`、`test_settings_panel.gd`、`test_logic_is_pure.gd` | 新增／修改 | A1–A4 |
| `docs/specs/features/016-settings.md` | 修改 | changelog 一列 |

動到 `project.godot` 共用欄位嗎：否

### 引擎 API 驗證

| API | 狀態 | 文件連結 |
| --- | --- | --- |
| `AudioStreamPlayer.stream`／`play`／`bus`／`volume_linear`、`AudioStreamMP3.loop`、`AudioStreamOggVorbis.loop` | 已驗證 | `class_audiostreamplayer.html`、`class_audiostreammp3.html` |
| `AudioServer.add_bus`／`set_bus_name`／`set_bus_send`／`get_bus_index` | 已驗證 | `class_audioserver.html` |
| `Tween.tween_property` | 已驗證 | `class_tween.html` |

本機 4.7.2 以 `ClassDB.class_has_method` 確認存在，並對照文件。

### Tasks

- [x] **T1** — 音樂檔、`MusicDirector`、音樂播放與淡入淡出、CREDITS ／ 驗收：A1、A2、A5
- [x] **T2** — 音樂、音效兩條音量 ／ 驗收：A4
- [x] **T3** — 音效（等 Q3 的檔案） ／ 驗收：A3

## Gate A — 實作前核准

Owner：組員 A　日期：2026-12-24　結果：核准

- [x] Owner 讀過 feature 檔全文（不是摘要）
- [x] 每條需求追得到來源；追不到的已標 `INV` 並決定去留
- [x] 驗收條件照著操作就能判斷過或不過
- [x] 「不做什麼」有寫
- [x] 每個 task 對到一條驗收條件，沒有孤兒，且一輪做得完
- [x] Godot API 全部對 4.7 文件驗過，無 `unverified`
- [x] 開放問題清零，或標「延後到 NNN」

看了什麼、注意到什麼（一到三句，不要只打勾）：讀過全文。兩首 Pixabay 音樂照樣放進公開 repo（I3），危機音樂在隕石落下後播 30 秒；音量拆成音樂、音效兩條，取代 016 R8。音效包 Q3 延到 T3 前。

## Gate B — merge 前

PR：#38、#40　Owner 自審日期：2026-12-24　退回次數：0

## 驗收結果

| 驗收條件 | 過 | 怎麼驗的 |
| --- | --- | --- |
| A1、A2、A4 | ✅ | GUT 839/839；S3 Verifier 兩輪（`1dcd534`、`bc9b60c`）各跑兩次全過；其指出一般音樂回來時從頭播、結算畫面可能播危機音樂，已於 `26f9016` 修正 |
| A3 | ✅ | GUT（`test_sfx.gd`）；S3 Verifier 實際載入 main 確認 30 個按鈕都有點擊聲；其指出「再玩一次」的點擊聲報錯，已修正 |
| A5 | ✅ | S3 Verifier 對過 `audio/` 下 10 個音檔與 `audio/CREDITS.md` |
| A6 | ✅ | 組員 A 於 Godot 手動驗收（2026-12-24） |

## Changelog

| 日期 | 改了什麼 | 為什麼 |
| --- | --- | --- |
| 2026-12-24 | 初版 | 組員 A 要求加音樂與音效，音量分成兩條 |
| 2026-12-24 | Q3 已答；多用一包 Kenney Music Jingles（事件、失敗） | 組員 A 試聽後覺得勝利、失敗的介面音太短 |
