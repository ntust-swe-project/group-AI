---
feature: 022-debug-tools
sessions: ["fea9faf2-620d-412e-b434-3e02115ad481"]
tools: ["Claude Code 2.1.358 / Claude Opus 5.5（組員 A，主控）", "Godot 4.7.2 release 範本實測啟動參數", "general-purpose subagent：T1 審查 agent（一次，只給 feature 檔與 diff）"]
---

# 022 — agent 紀錄

預算 ≤ 80 行。不存完整對話 JSONL（`WORKFLOW.md` §8），原始紀錄留本機 `~/.claude/projects/`。

## 關鍵指示

### 2026-12-24 · S0、S1

```
釋出應該不能用除錯面板吧
--debug or -d
--debug-tools（agent 實測 -d、--debug 會被引擎吃掉後）
OK（Gate A：I1–I4 納入）
```

### 2026-12-24～25 · S2、S3

```
OK（T1 diff 核准）
ok（A3 手動驗收：release 版沒有除錯列，--debug-tools 有）
```

## 決策與拒絕

| 誰決定 | 決定或拒絕了什麼 | 理由 | 標記 |
| --- | --- | --- | --- |
| 人類 | 正式版不顯示除錯列，用隱藏的啟動參數叫出 | 發版前提出 | |
| agent 實測、人類改決定 | 不用 `-d`／`--debug`，改 `--debug-tools` | 在 release 匯出版實測，前兩個被引擎吃掉，遊戲收不到 | |
| agent 提議、人類同意 | 用 `OS.is_debug_build()` 決定預設：編輯器、GUT、debug 匯出照舊顯示（I1） | 開發與測試不受影響 | `INV` |
| agent 提議、人類同意 | 隱藏之外也把五個按鈕設成 `disabled`（I2） | 文件沒保證隱藏的 Control 不收滑鼠；`disabled` 的按鈕文件明寫按不了 | `INV` |
| agent 提議、人類同意 | 參數直接打或放在 `--` 之後都認（I3）；release 說明要寫用法（I4） | 兩種寫法使用者都可能用 | `INV` |

## API 驗證（其餘見 feature 檔）

| API | AI 給的 | 查證結果 | 處理 |
| --- | --- | --- | --- |
| `OS.get_cmdline_args()`、`OS.get_cmdline_user_args()` | 兩個都查 | release 匯出版實測：前者不含引擎參數，後者是 `--` 之後的參數；`--debug-tools` 兩種寫法都收得到 | 照用 |
| `OS.is_debug_build()` | 編輯器與 debug 範本為 true | 本機 release 匯出版為 false | 照用 |

## 審查 agent 的發現

| 呼叫點 | 發現 | 處理 |
| --- | --- | --- |
| T1（`0271873`） | 無阻擋。小建議：`_ready` 讀參數那段只有 A3 手動驗收涵蓋；測試用 `pressed.emit` 會繞過 `disabled` | 不改，A3 手動驗收已涵蓋 |

## 流程事故

| 日期 | 發生什麼 | 怎麼處理 |
| --- | --- | --- |
| 2026-12-24 | 001、007、008 加 changelog 後超出 150 行預算 1–2 行 | 已在 PR #49 註明，未刪減 |
| 2026-12-25 | 022 與 023 都在 007、008 changelog 末尾加列 | 023 合併 `main` 時兩列都保留（`2c767f4`） |
