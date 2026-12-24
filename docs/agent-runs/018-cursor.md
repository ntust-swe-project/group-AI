---
feature: 018-cursor
sessions: ["b40a3ce9-844f-4f3a-9c55-8242ccc60444"]
tools: ["Claude Code 2.1.353 / Claude Opus 5.5（組員 A，主控）", "Godot 4.7.2 ClassDB 實查 Input.set_custom_mouse_cursor、Control.mouse_default_cursor_shape", "general-purpose subagent：S3 Verifier（一次，乾淨 worktree，含實機視窗探測）"]
---

# 018 — agent 紀錄

預算 ≤ 80 行。不存完整對話 JSONL（`WORKFLOW.md` §8），原始紀錄留本機 `~/.claude/projects/`。

## 關鍵指示

### 2026-12-24 · S0 · 拆 feature

```
游標跟UI跟遊戲中背景一起吧 我希望背景是會動的 隕石來了外面也可以看到
（問答）游標：箭頭＋工具圖示
我去開新的 session 做其他 feature 告訴我哪個要拆出去
ok（游標留在本 session，019、020 各開一個 session）
```

### 2026-12-24 · S1、S3

```
ok 現在這樣就可以（Gate A：圖照預覽、熱點 I1、64 px I2）
ok（A5 手動驗收）
```

## 決策與拒絕

| 誰決定 | 決定或拒絕了什麼 | 理由 | 標記 |
| --- | --- | --- | --- |
| agent 提議、人類同意 | 游標、UI、背景拆成 018、019、020 三個 feature，各自驗收、各自 merge；019、020 在別的 session 用自己的 worktree | 一個來不及不會卡住另外兩個 | |
| 人類 | 箭頭＋工具圖示；圖照 agent 的預覽（拆除用十字鎬，不用炸彈） | Q1 | |
| agent 提議、人類同意 | 熱點：箭頭、手指在尖端，工具圖示在中心（I1）；一律 64 px（I2） | 工具作用在中心那一格；32 px 太小 | `INV` |
| agent | `cursor_disabled`（取消修理）本身是箭頭，熱點放尖端 | 放中心會落在禁止符號上；已在 PR #42 告知 | |
| agent | 圖放 `ui/cursors/`，不放 `art/` | 012 的 `test_art` 只准手寫 SVG | |

## API 驗證（其餘見 feature 檔）

| API | AI 給的 | 查證結果 | 處理 |
| --- | --- | --- | --- |
| `Input.set_custom_mouse_cursor(image, shape, hotspot)` | 照用 | ClassDB 有；S3 實機視窗確認 8 張圖都設得上 | 照用 |
| 同上 | 不需要清掉 | 不清的話 Input 會留著貼圖到渲染器關掉之後，退出時印出貼圖洩漏 | 主場景離開時清掉（`4f04746`） |

## agent 停下來回報的段落

| 日期 | 在哪步 | 回報了什麼 | 退回到 |
| --- | --- | --- | --- |
| 2026-12-24 | S2 前 | 主資料夾被 020 的 session 切到 `spec/020-backdrop` | 018 改在自己的 worktree 做 |

## 審查 agent 的發現

| 呼叫點 | 發現 | 處理 |
| --- | --- | --- |
| S3（`2d3076c`） | A1–A4 過；退出時多印貼圖洩漏錯誤；手動驗收要看熱點偏移約 4 px、停用的按鈕也是手指、優先度下拉選項上是「！」 | 修洩漏；其餘組員 A 手動驗收時接受 |

## 流程事故

| 日期 | 發生什麼 | 怎麼處理 |
| --- | --- | --- |
| 2026-12-24 | 組員 A 要移到新 session 時，agent 正在寫 018 的 spec，被中斷 | 分配好 feature 後重寫 |
| 2026-12-24 | agent 在記驗收結果時把 `status` 改成 `done`，那是 S5 由 Owner 改的 | 下一個 commit 改回 `approved` |
| 2026-12-24 | 019 要把兩個取消工具合成一個，018 的游標表仍分兩個 | 已記下，019 merge 時要拿掉 `CANCEL_REPAIR` 那一項 |
