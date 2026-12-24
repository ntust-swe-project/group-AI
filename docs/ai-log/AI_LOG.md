# AI 使用紀錄 — AI-Agent 組

欄位依 `project-common/docs/AI_LOG_TEMPLATE.md`（`VISION.md` 第 11 節第 5、7 條）。流程上哪一步會產生哪種紀錄，見 `docs/WORKFLOW.md` 第 9 節。

commit 這份文件時用 scope `ai-log`。

---

## 1. 工具揭露

工具、模型或自動化設定有變動時**新增一列**，不要改舊的。

| 生效日 | 主要工具與版本 | 主要模型 | 啟用的自動化 | 其他工具 |
| --- | --- | --- | --- | --- |
| 2026-11-09 | Claude Code 2.1.319 | Claude Opus 5 | `superpowers` plugin v7.0.0（官方 plugin cache）：SessionStart hook 注入 skill 指引、本次使用其 `brainstorming` skill。未啟用自訂 hooks、未啟用 subagent 編排 | 無 |
| 2026-11-09 | Claude Code 2.1.312（Claude 桌面版 Code 分頁） | Claude Opus 5.5 | 無 hooks、無 subagent 編排。output style 設為 Learning（AI 會把部分內容留給人類親自完成，並附解說） | 無 |
| 2026-11-10 | Claude Code 2.1.322（CLI） | Claude Opus 5.5 | `superpowers` plugin v7.0.0：SessionStart hook 注入 skill 指引，本次使用其 `receiving-code-review` skill。未啟用自訂 hooks、未啟用 subagent 編排 | 無 |
| 2026-11-10 | Claude Code 2.1.322（CLI） | Claude Opus 5.5 | `superpowers` plugin v7.0.0：SessionStart hook 注入 skill 指引，本次使用其 `brainstorming` skill。**repo 內附** `Donchitos/Claude-Code-Game-Studios` v1.3.0（`abc0de7`）的 agent、skill 與路徑規則（`.claude/rules/`，碰到對應檔案自動載入）；該模板的 18 個 hooks 與狀態列**未啟用**、根目錄 `CLAUDE.md` 未搬。另附 `rockerBOO/gut-skill`（`0259877`，本組改過）。未啟用自訂 hooks、未啟用 subagent 編排；本次用過 `web-fetch` subagent 一次讀網頁 | GUT 9.7.1（Godot 單元測試，非 AI 工具） |
| 2026-11-10 | Claude Code 2.1.312（Claude 桌面版 Code 分頁） | Claude Opus 5.5 | 無 hooks、無 subagent 編排，output style 為 Learning。自 PR #10 起，repo 內附的模板 skill 在處理 `group-AI/` 底下的檔案時可被載入；本列生效時尚未使用任何一個 | 無 |
| 2026-11-10 | Claude Code 2.1.322（CLI） | Claude Opus 5.5 | 同第 4 列，另加 **subagent 編排**：審查 agent 與 S3 Verifier 改用新開的 subagent（repo 內附 Game Studios 的 `qa-tester`），只給 feature 檔與 diff，不給對話；讀網頁用 `web-fetch` subagent。另用 `superpowers` 的 `test-driven-development` skill 與本組 `/gut` skill | GUT 9.7.1 |
| 2026-11-11 | Claude Code 2.1.312（Claude 桌面版 Code 分頁） | Claude Opus 5.5 | 組員 B 環境。無 hooks。**subagent 編排**：審查 agent（每個 task 一個新的 subagent）與 S3 Verifier，只給 feature 檔與 diff，不給對話。自 feature 003 T1 起本專案停用 Learning output style，改由 agent 實作、人類審查核准。未使用模板 skill | GUT 9.7.1 |
| 2026-11-19 | Claude Code 2.1.312（Claude 桌面版 Code 分頁） | Claude Opus 5.5（主控）；subagent 用 Sonnet 5.5、Haiku 5.5、Opus 5.5 | 組員 B 環境。`superpowers` plugin **v7.0.2**（官方市集只剩此版）：SessionStart hook 注入 skill 指引，本次用 `brainstorming`、`writing-plans`、`subagent-driven-development`。**subagent 編排**：每個 task 一個 implementer subagent 與一個新的審查 subagent，S3 Verifier 一個；implementer 不 commit（`WORKFLOW.md` §3），由 Owner 核准 diff 後主控 commit。無自訂 hooks，本專案不用 Learning output style | GUT 9.7.1 |
| 2026-12-03 | Claude Code 2.1.335（CLI） | Claude Opus 5.5（主控與 subagent） | 組員 A 環境。`superpowers` plugin：SessionStart hook 注入 skill 指引。**auto mode**（權限由分類器判斷，曾擋下 AI 代簽 Gate A）。**subagent 編排**：審查 agent（每個 task、每次補審各一個）與 S3 Verifier 改用 `general-purpose` subagent，只給 feature 檔與 diff，不給對話 | GUT 9.7.1 |
| 2026-12-16 | Claude Code 2.1.347（CLI） | Claude Opus 5.5（主控與 subagent） | 組員 A 環境。**未啟用** `superpowers` plugin（第 9 列有）。**auto mode**。**subagent 編排**：審查 agent（每個 task 一個）與 S3 Verifier 用 `general-purpose` subagent，只給 feature 檔與 diff；Godot 文件查證用 `web-fetch` subagent | GUT 9.7.1 |
| 2026-12-17 | Claude Code 2.1.351（CLI） | Claude Opus 5.5（主控與 subagent） | 組員 A 環境。同第 10 列：未啟用 `superpowers`、**auto mode**；審查 agent（每個 task 一個，T3 重做後再審一次）與 S3 Verifier 用 `general-purpose` subagent，只給 feature 檔與 diff；本次未用 `web-fetch` | GUT 9.7.1 |
| 2026-12-14 | Claude Code 2.1.345–2.1.352（Claude 桌面版 Code 分頁） | Claude Opus 5.5（主控、implementer、部分審查 agent）；審查 agent 與 S3 Verifier 用 Sonnet 5.5、Opus 5.5 | 組員 B 環境。`superpowers` plugin v7.0.2：SessionStart hook 注入 skill 指引，本次用 `brainstorming`、`writing-plans`、`test-driven-development`。**auto mode**。**subagent 編排**：T1–T4 各一個 implementer；審查 agent 與 S3 Verifier 用 `general-purpose` subagent，只給 feature 檔與 diff，不給對話。無自訂 hooks；output style 設為 Learning，但本專案不採用 | GUT 9.7.1 |
| 2026-12-24 | Claude Code 2.1.353、2.1.358（CLI） | Claude Opus 5.5（主控與 subagent） | 組員 A 環境。同第 11 列：未啟用 `superpowers`、**auto mode**；審查 agent（每個 task 一個）與 S3 Verifier 用 `general-purpose` subagent，只給 feature 檔與 diff。新增：**多個 session 同時進行**（018、019、021 各用自己的 git worktree），session 之間靠 Claude Code 的跨 session 記憶交接；讀網頁用 `web-fetch` subagent（013、014 查 Godot 文件，017 查 Pixabay 授權） | GUT 9.7.1 |
| 2026-12-25 | Claude Code 2.1.355（Claude 桌面版 Code 分頁） | Claude Opus 5.6（主控與 subagent） | 組員 B 環境。`superpowers` plugin v7.0.2：SessionStart hook 注入 skill 指引，024 沒有另外叫用 skill。**auto mode**。**subagent 編排**：不派 implementer，由主控實作；審查 agent（每個 task 一個）與 S3 Verifier 用 `general-purpose` subagent，只給 feature 檔與 diff，不給對話。無自訂 hooks；output style 設為 Learning，但本專案不採用 | GUT 9.7.1 |

補充說明：

- 2026-11-10 起，`VISION.md` 第 10 節提到的 `Donchitos/Claude-Code-Game-Studios` 模板**當工具**放進 repo（PR #10）：agent 與 skill 可用，但它的 hooks 未啟用、它的工作室流程不採用。裝了什麼、哪些不要用見 `docs/TOOLS.md`。repo 內附的工具 pull 下來對兩人都生效，組員 B 開始用時也在上表加一列。
- `.claude/settings.local.json` 目前只關掉一個與本專題無關的 skill，沒有其他自動化設定。
- `WORKFLOW.md` §3 的四個 agent 職能：Analyst／Planner／Implementer 仍是同一個 session 的不同階段；**Verifier（審查 agent 與 S3）自 feature 001 起由組員 A 改為獨立 subagent**，見上表第 6 列。
- 上表各列**並存**，不是替換：第 1、3、4、6、9、10、11、13 列是組員 A 的環境，第 2、5、7、8、12、14 列是組員 B 的環境。兩人的工具版本、模型與設定不同，使用紀錄裡由誰的環境產出，看「任務」欄的說明。

---

## 2. 使用紀錄

一筆紀錄一件事。**工時含 review 與修正 AI 產出的時間**，不是只算等回應的時間。

| # | 日期 | 任務 | 問了什麼 | 結果 | 標記 | 理由 | 工時 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-09 | 流程設計 | 請 AI 讀 `project-common` 的 `VISION.md`、`COMMIT_CONVENTION.md`、`AI_LOG_TEMPLATE.md`，依作業要求提出 spec-driven workflow 的設計選項 | 部分接受 | | AI 提出的四個決策點（spec 粒度、關卡數、agent commit 權限、人數與 review 分工）連同推薦方案都只當選項看；四項全部由組內決定，其中 spec 粒度與關卡數沒有採用 AI 的推薦（AI 推薦每 feature 三件式＋3 道關卡，組內選兩層 spec＋3 道關卡） | 0.4h |
| 2 | 2026-11-09 | 流程設計 | 請 AI 依選定方案撰寫 `docs/WORKFLOW.md` 與 `docs/templates/` | 修正後接受 | | 架構與內容採用。修正：內部節次交叉引用有兩處指錯（機密資料節號 9→8）。另有數項 AI 自行判斷、經組內確認才留下的設計，逐條列在 `docs/agent-runs/000-workflow-v1/transcript.md`（plan 檔案位置、transcript 不存完整 JSONL、branch 命名、GUT＋手動驗收的分界） | 1.0h |
| 3 | 2026-11-09 | 流程設計 | 問 AI 這批變更依我們自己的 workflow 該直接 push 還是發 PR | 接受 | | AI 依 `WORKFLOW.md` §6、§12 判斷要走 PR，並主動指出兩件事：v1.0 尚未 merge 所以嚴格說還沒生效的 bootstrap 矛盾、以及 GitHub 上 `main` 其實還沒設 branch protection（規則目前靠自律）。第二點是我們沒注意到的 | 0.1h |
| 4 | 2026-11-09 | 流程補記（組員 B 環境） | 請 AI 檢查 PR #1 的審查狀態（用 `gh` 查 review 與 branch protection），並草擬 `gates.md` 的 commit sha、流程事故補記，以及 `WORKFLOW.md` v1.1 修訂列 | 接受 | | AI 列出當時未做到的部分核實，到 GitHub 確認 PR #1 沒有 approve、merge 當時還未確認 `transcript.md` C1-6 | 0.5h |
| 5 | 2026-11-09 | 流程補記（組員 B 環境） | 請 AI 檢查組員 B 寫的 Reviewer 意見（一致性、具體度），並潤飾 ② 的排版與標點 | 修正後接受 | | AI 建議 `gates.md` 看了什麼、注意到什麼第四點設定多久前處理分三個時間，修改為一個時間 | 0.5h |
| 6 | 2026-11-10 | 流程檢討（組員 A 環境） | 請 AI 量測 `docs/` 的文件量與程式碼產出，診斷「寫文件的時間遠大於 AI 工作的時間」 | 接受 | | AI 量出 25,226 字文件／0 行 GDScript／0 份 spec，指出三個成因：同一事實被記 4–6 次、固定成本與 feature 大小無關、雜務也開 run 檔。後兩項是 AI 自己的設計造成，由 AI 主動認列 | 0.1h |
| 7 | 2026-11-10 | 流程瘦身（組員 A 環境） | 請 AI 依兩道關卡重寫 `WORKFLOW.md` v1.2、把五個檔併成兩個、寫 PR 模板 | 修正後接受 | | 關卡降兩道由組內決定。AI 原提的「tasks 超過 5 個仍走 3 道」例外被組內否決，改為把 feature 切小。AI 自行刪掉 v1.1 §12 的 AI 揭露表（與本檔重複，違反 v1.2 新增的原則 6）；瘦身後 12,585 字→5,325 字，未達 AI 自訂的 4,000 字目標 | 0.3h |
| 8 | 2026-11-10 | 流程瘦身（組員 A 環境） | 組內提出「人類可不可以只看 PR 的整理」，請 AI 判斷 | 接受 | | AI 指出兩個 review 時機不能一起放寬：Gate B 從 PR 整理看起本來就對，但 S2 的逐 task diff 若只讀 agent 自己寫的摘要，等於 agent 替自己打分。提出按變更類型分級（文件看摘要、程式碼必看 hunk、刪檔必看），並建議以新 session 的 agent 當第二雙眼睛但不取代人類核准。兩項都採用 | 0.1h |
| 9 | 2026-11-10 | 流程瘦身（組員 A 環境） | 組內認為「給人類 review 前要先給 subagent review」比較妥當，請 AI 改寫 | 修正後接受 | | 組內把 AI 設計的「第二雙眼睛（可選）」改為**必要**。AI 的修正：不另立概念，而是把既有的 Verifier 職能擴到 S2，並把「必須是新 session、不讀實作時的對話」從建議升為硬規則——等於減少一個概念。AI 另主動加註審查 agent 與 Implementer 共用模型、共享盲點，因此不能取代人類核准 | 0.1h |
| 10 | 2026-11-10 | 流程瘦身（組員 A 環境） | PR #3 的 Reviewer request changes：`gates.md` 流程事故表的列號引用錯位、版本號應為 v2.0，請 AI 修正 | 修正後接受 | | 兩項都是 AI 的錯且都由人類關卡抓到。① AI 插入 `42ae719` 事故列時沒更新三處「第 N 列」引用；Reviewer 提出的修法（把該列按時間順序移到表尾）比改引用更好，三處引用同時變正確。AI 自查後發現第三處（commit 核准紀錄的「第 4 列」）Reviewer 沒點出但也是錯的，同時修掉。② AI 把結構變動（關卡 3→2、循環 7→5 步、審查 agent 改必要）標成 v1.2，違反自己在 §11 寫的「結構變動 +1.0」 | 0.2h |
| 11 | 2026-11-10 | 流程瘦身（組員 A 環境） | 組內定「應該只有 code 要過審」，請 AI 把審查 agent 的適用範圍限縮 | 接受 | | 組員 A 提出、組員 B 在 PR #3 討論後同意，把 #9 定的「一律必要」限縮為「程式碼必要」。理由兩個：① 流程文件與紀錄的 `.md` 多半是人寫的意見，不是 agent 產出；② 全部過審的 token 成本太高。同時議定 spec 另案處理 —— spec 雖然是 `.md`，但由 Analyst agent 起草，改為人類讀全文（§6 分級表加一列、Gate A 檢查表加一條）。AI 在此只負責落地，範圍由組內定 | 0.1h |
| 12 | 2026-11-10 | 流程瘦身（組員 A 環境） | PR #3 第二輪 request changes：spec 要由人審全文、#11 理由欄有三處不符實際，請 AI 修正 | 修正後接受 | | AI 在寫自己的使用紀錄時，把決定權與「克制」都歸到自己身上：① 把 #9 組內定的「一律必要」寫成 AI 自己的設計、② 編了一個「承前一筆」的因果、③ 拿 #10 當「AI 自己判斷過審不划算」的證據，而 #10 其實是 AI 寫錯 `.md`、由人抓到，方向相反。三處都由 Reviewer 指出。保留本列而不併進 #11，因為「AI 自述不可靠、要由人核對」本身就是結論。文件修正四處（§6 分級表加 spec 一列、§6 範圍句、Gate A 檢查表加一條、#11 理由欄）由 Reviewer 指定 | 0.4h |
| 13 | 2026-11-10 | PR #3 審查第一輪（組員 B 環境） | 請 AI 分析 PR #3 的 diff 找出問題，並依 Reviewer 決定的範圍（列號引用、版本號）起草 Request changes 意見 | 部分接受 | | AI 列出 5 處問題，Reviewer 自行核對後只把列號引用與版本號列為阻擋項，草稿中「修完即可 approve」等 AI 加入的判斷經 Reviewer 確認後未修改即送出 | 0.4h |
| 14 | 2026-11-10 | PR #3 審查第二輪（組員 B 環境） | 請 AI 分析 `a011990` 的範圍與 ai-log #11 理由欄的錯誤，並依組內結論（AI 審程式碼、人審 spec）起草留言 | 接受 | | AI 指出 `a011990` 超出 request changes 範圍與 #11 三處不符實際，原先「拆成另一個 PR」的建議在與組員 A 討論後改為在 PR #3 內修正，留言草稿未修改即送出 | 0.3h |
| 15 | 2026-11-10 | PR #3 複查（組員 B 環境） | 請 AI 複查兩輪修正是否到位，並起草 approve 補記 | 接受 | | AI 確認四處修正與連帶改動到位並指出 approve 意見空白，補記中「看了什麼」由 Reviewer 確認屬實後送出 | 0.2h |
| 16 | 2026-11-10 | PR #4 審查（組員 B 環境） | 請 AI 檢查 PR #4（客戶訪談紀錄 001）並起草重新 approve 的意見 | 部分接受 | | AI 指出「已同步至 project-common」不實（組員 A 另於 `887bd47` 自行修正），但起草時誤以為組員 B 是客戶、經組員 B 更正；最終意見刪去 AI 的觀察與出席欄建議，採用 AI 建議把核對範圍寫成「內容合理，未對照原始問答」 | 0.6h |
| 17 | 2026-11-10 | 系統層 spec 起草（組員 A 環境） | 請 AI 只以 `VISION.md` 與訪談 001 為輸入，起草 `SYSTEM.md` 的邊界、共用概念、系統層約束與待決項，並把組內決定落地 | 修正後接受 | | 待決項全由人決定（S2 客戶裁決，S3–S5 組內）。AI 的錯由人抓到：S5 原敘述把 Q3 已定的「不預警」誤列為待決。`SC1`–`SC9` 是 AI 從訪談推出的推論，交 Reviewer 逐條確認 | 0.4h |
| 18 | 2026-11-10 | 系統層 spec 更正（組員 A 環境） | 客戶釐清 Q5 的「兩秒」後，請 AI 更正 `SC4` | 修正後接受 | | 錯在 AI 的推論：「兩秒內看得到反應」等於給實作一筆可用掉的延遲預算。客戶（組員 A 兼任）釐清兩秒是判定卡住的上限，改為「當下就開始執行」（`b97875d`） | 0.1h |
| 19 | 2026-11-10 | PR #5 review 修正（組員 A 環境） | 請 AI 讀 Reviewer 的 request changes，依組員 A 的回應修 `SYSTEM.md`、查 `project-common` 有沒有被改過、起草本輪 ai-log | 接受 | | 三點的處理由組員 A 決定：S3 補註類型共通，但不照 Reviewer 建議寫「名稱另取」—— 壓力、體力是通用詞，只避開《缺氧》特有名詞；`SC4`、`SC7` 屬系統層必要機制而保留，S4 的回本公式移交 feature；`project-common` 未被修改。AI 查到本機 `project-common` 自 clone 後無檔案變動、與遠端一致，並指出 PR 內文「agent 改 `project-common`」一句與事實不符 | 0.3h |
| 20 | 2026-11-10 | PR #5 審查第一輪（組員 B 環境） | 請 AI 對照 `SYSTEM.md` 全文與 PR #5 內文找出問題，並依 Reviewer 的決定（S1 分離、SC9／五條不做／15 個名稱同意）起草 Request changes 意見 | 接受 | | AI 指出 S3 七條需求有六條與《缺氧》重疊、spec 開頭「不寫機制」與 SC4／SC7／S4 矛盾、agent 改 `project-common` 未記事故；「組內決定」的疑慮因組員 B 確認有參與而撤回，草稿未修改即送出 | 0.4h |
| 21 | 2026-11-10 | PR #5 複查（組員 B 環境） | 請 AI 複查組員 A 的三個新 commit，並起草 approve 意見 | 修正後接受 | | AI 指出 ai-log #19「`project-common` 未被修改」的證據時間窗口晚於事件、並承認自己第一輪建議的「名稱另取」不準確；組員 A 在群組說明 agent 曾開始修改後改寫後續段落，組員 B 再把「你」改為「組員 A」以免旁人看不懂 | 0.7h |
| 22 | 2026-11-10 | workflow v3.0（組員 A 環境） | 請 AI 依組內決定取消 Reviewer 角色，改 `WORKFLOW.md`、PR 模板、feature 範本、README 並開 PR #9 | 接受 | | 範圍由組員 A 決定（Gate A、Gate B 都由 Owner 自簽）。AI 指出 §7 的 `reviewDecision` 稽核命令在自審後一律為空，改成列出所有直接 push 的命令；修改流程本身仍要另一人 approve（§11）是 AI 提議、組員 A 同意保留 | 0.4h |
| 23 | 2026-11-10 | AI 工具導入（組員 A 環境） | 請 AI 評估並導入 Game Studios 模板、GUT 與 GUT skill，寫 `docs/TOOLS.md`（PR #10），並把 v2.0 刪掉的 GUT 規則補回 WORKFLOW（PR #11） | 接受 | | 「模板當工具、不採用其流程」與「hooks 先關」由組員 A 決定，依據是 AI 讀過 hook 腳本後的評估：它們會在每個 session 注入模板流程。AI 建議不採用組員 A 找的 game-art skill（只有美術建議、不產生素材），組員 A 同意。AI 發現 GUT skill 寫於 Godot 4.7 之前、double 回傳值已過時，對 GUT 9.7.1 原始碼核對並實測後修正；README「AI 工具三組一致」與 VISION 矛盾，組員 A 指出是 README 早於 VISION 定案 | 0.5h |
| 24 | 2026-11-10 | workflow v2.1（組員 B 環境） | 請 AI 依組內決定起草 §7 的 ai-log 例外條款、§11 修訂列與 README（PR #8） | 接受 | | AI 起草例外條款並提出「是否另設對方核對」的補償措施選項，組員 B 選擇各自核對；AI 自行修正同一段兩個「§3」指涉不同的歧義 | 0.5h |
| 25 | 2026-11-10 | PR #9 審查（組員 B 環境） | 請 AI 分析取消 Reviewer 角色的影響，並起草 approve 意見 | 部分接受 | | AI 依 PR #3–#5 的資料建議只保留 Gate A 交叉審查的折衷方案，組內因耗時（流程接近 Waterfall）未採用；approve 草稿未修改即送出 | 0.3h |
| 26 | 2026-11-10 | PR #11 審查（組員 B 環境） | 請 AI 核對補回 GUT 規則是否正確，並起草 approve 意見 | 接受 | | AI 確認 v2.0 之後的 §8 沒有 GUT 規定、原引用為空，並指出這個空引用從 PR #3 就存在，AI 自己在 PR #5 的分析中也沿用了它 | 0.2h |
| 27 | 2026-11-10 | feature 001 立項與 spec（組員 A 環境） | 請 AI 起草雛型骨架的 spec、plan、tasks，數值留給人填 | 修正後接受 | `INV` | 開放問題 Q1–Q6 由組員 A 答（一天 5 分鐘、3 人、0.5×–4× 等）；AI 提的 I1–I5（閒晃、變速、資訊面板、除錯按鈕、目錄）組員 A 全部納入。API 對本機 Godot 4.7.2 的 API dump 核對 | 0.5h |
| 28 | 2026-11-10 | GUT 靜默通過修正（組員 A 環境） | 做 T1 時 AI 發現測試檔語法錯誤 GUT 仍回 exit 0，請 AI 修（PR #13） | 修正後接受 | | AI 第一版 hook 掃整個 `test/`，審查 agent 指出會誤判 `-gselect` 篩選過的 run；改版後 9 種情況實測。審查 agent 另建議「只判斷 `null`」，AI 實測後否決（壞腳本 `load()` 不回 null）。AI 起初以「測試工具」為由沒送審，事後補跑 | 0.3h |
| 29 | 2026-11-10 | feature 001 實作 T1–T9 與 S3（組員 A 環境） | 請 AI 逐 task 以 TDD 實作，每個 task 交新 subagent 審查後再核准（PR #14） | 修正後接受 | `INV` `API` | 審查 agent 每個 task 都有發現：第 30 天長度為 0（組員 A 改 spec 為走完才結束）、名字用完的處理是 AI 自決（成為 I6）等；兩條被判誤判，記在 run 檔。`API`：AI 寫 `DayClock.new() is Node`，4.7 在 parse 時就擋下。組員 A 看截圖後改為橢圓大廳、以地板面積定大小。流程事故 6 條（含 Gate A 重簽前就改碼）記在 `docs/agent-runs/001-base-skeleton.md` | 1.6h |
| 30 | 2026-11-11 | PR #16 檢查（組員 B 環境） | 請 AI 同步 repo，檢查組員 A merge 的 PR #14–#16 是否照 WORKFLOW | 接受 | | AI 用 §7 的稽核命令確認沒有直接 push，並發現三個 PR 都沒有 §6 要求的 Gate B 留言；組員 B 選擇私下告知組員 A，不在 PR 上留言 | 0.1h |
| 31 | 2026-11-11 | feature 003 spec（組員 B 環境） | 請 AI 起草殖民者狀態的 spec：切範圍、需求、驗收、開放問題 | 修正後接受 | `INV` | 範圍（變化＋失能＋死亡）與補給方式（殖民者自己去補）由 AI 列選項、組員 B 選；開頭段由組員 B 自寫、改六輪；Q1–Q10 照 AI 建議全部採用；I1–I6 中 I4 修改後納入、I6 部分納入。AI 舉 Gate A 意見範例時把 AI 發現的矛盾寫成組員 B 發現，commit 前更正 | 0.5h |
| 32 | 2026-11-11 | feature 003 plan 與 spec 修改（組員 B 環境） | 請 AI 起草 plan、tasks，並在核准後依組員 B 的決定改 spec（Gate A 共簽 5 次，都在改碼前） | 修正後接受 | | Planner 發現 R3「走路降、閒晃升」與 001 的閒晃矛盾；組員 B 兩度改 `Stamina` 規則（後改為只有休息區能回）；休息區 60 秒不採 AI 建議的 10 秒；補給點改名 | 0.5h |
| 33 | 2026-11-11 | feature 003 實作 T1–T6 與 S3（組員 B 環境） | 請 AI 逐 task 以 TDD 實作，每個 task 交新 subagent 審查後再核准，S3 交 Verifier | 修正後接受 | `INV` | 審查 agent 每個 task 都有發現，多數接受（測試只防太慢、空過的測試、A6 只驗一種條件等），4 項否決記為已知行為；AI 每次修正後以反向驗證確認測試抓得到；組員 B 改了補給點名稱，決定佇列顯示「前往」加完整名稱（I7 修改後納入） | 3h |
| 34 | 2026-11-11 | 合併 004 與 feature 003 T7（組員 B 環境） | 請 AI 在開 PR 前檢查 `main` 的變動、解衝突並整合 004 | 部分接受 | | AI 模擬合併發現 004 已進 `main`、6 檔衝突，依 004 的約定由 003 解衝突並讓補給點不能放藍圖；`Stress` 不採 AI 建議的「玩家指派＋建造」，照組員 A 在 004 定的「任何工作都上升」；改到組員 A 的 `construction.gd` 與測試輔助函式；兩個已知問題留給 004 | 1.5h |
| 35 | 2026-11-11 | PR #18（組員 B 環境） | 請 AI 起草 PR 內文並用 `gh` 開 PR，起草 Gate B 留言方向 | 接受 | | 自審 4 條刻意不預先打勾；留言草稿由組員 B 確認實際做過的事後送出 | 0.2h |
| 36 | 2026-11-14 | 期中後分工（組員 B 環境） | 請 AI 依 repo 現況整理期中後待做清單與分工提案、改寫成群組訊息，並安裝 superpowers 與 Godot 指令 | 修正後接受 | | AI 的清單有兩處錯：「資源要等設施使用」（實際無依賴）、「003 的 `Stress` 由 B 改」（已在 `1f07d52` 完成），都由 AI 在下一輪自行更正；群組訊息應組員 B 要求改口語後送出 | 1.2h |
| 37 | 2026-11-19 | feature 005 spec（組員 B 環境） | 請 AI 用 brainstorming 一次問一題，起草資源與生產的 spec | 修正後接受 | `INV` | 資源要同時撐生存與發展由組員 B 定；發展怎麼算、材料從哪來、生產何時停，AI 各列 2–3 案並推薦，組員 B 都採推薦；Q1–Q4 數值、I1–I7 全部採用。AI 發現 `Resource` 與 Godot 內建 class 撞名、補給完成才扣會讓搶最後一份的兩人把庫存扣成負數 | 1.0h |
| 38 | 2026-11-20 | feature 005 plan 與 Gate A（組員 B 環境） | 請 AI 寫 plan、tasks，並代填 Gate A | 接受 | | plan 依 WORKFLOW 寫在 feature 檔，不照 superpowers 預設另開檔；Gate A 由 AI 機械檢查後代填，第一條「讀過全文」由組員 B 自行負責 | 0.4h |
| 39 | 2026-11-20 | feature 005 實作 T1–T4（組員 B 環境） | 請 AI 用 subagent-driven 逐 task 實作，每個 task 交新審查 subagent，Owner 核准 diff 後才 commit | 修正後接受 | | 主控每次自己重跑全套；T3 先寫程式後寫測試、漏測一個分支，送審前退回補；T4 implementer 回報全過，主控重跑抓到測試 5 次錯 4 次（點地圖選人會點到別人），退回修一輪。組員 B 手動驗收 A9、A10 | 2.5h |
| 40 | 2026-11-20 | feature 005 S3 與 T5（組員 B 環境） | 請 Opus Verifier 做整體審查與逐條驗收，再依結果改 spec、實作 T5 | 修正後接受 | `INV` | Verifier 寫模擬發現預設玩法約 1.5 天全員因壓力失能、一條斷言恆真；AI 列 A／B／C，組員 B 選 B（壓力門檻）並加「更急的可超過 70」，AI 解讀為優先度 4–5 不受限；T5 的 3 天模擬拿掉門檻會失敗 | 1.0h |
| 41 | 2026-11-20 | PR #20 與 S5（組員 B 環境） | 請 AI 開 PR、起草 Gate B 留言方向，merge 後寫 run 檔、收尾 feature 檔與本紀錄 | 接受 | | 自審 4 條不預先打勾；`35211a1`（填驗收結果）在「開 PR」指示下 commit、沒有單獨核准 diff，AI 事後告知；工時由對話時間推估、組員 B 確認 | 0.4h |
| 42 | 2026-11-20 | 005 Minor 修正（組員 B 環境） | 請 AI 修 005 審查留下的 Minor：`Stockpile` 負數防呆、補兩個測試、測試命名與情境斷言、註解排版 | 接受 | | AI 先列出要修與刻意不修的項目（`-1` 特殊值、HUD「等待庫存」等）由組員 B 同意；以反向驗證確認新測試抓得到；新 session 審查 agent Approved。非 feature 工作，不開 run 檔 | 0.3h |
| 43 | 2026-12-03 | 下一個 feature 與 working tree（組員 A 環境） | 請 AI 列出優先度高的未做 feature，並還原 working tree | 修正後接受 | | AI 發現 59 個檔的變動只有 `project.godot` 是實質修改（編輯器拿掉版本釘選與共用欄位），其餘是換行符號，經同意後還原；建議順序設施使用 → 失敗判定＋結算 → 危機。AI 原稱 006 會是第三套派工、要先還 005 技術債，寫 spec 時發現走個人佇列、不需要，自行更正 | 0.2h |
| 44 | 2026-12-03 | feature 006 spec 與 Gate A（組員 A 環境） | 請 AI 起草設施使用的 spec、plan、tasks，數值留給人填 | 修正後接受 | `INV` | Q1–Q4 由組員 A 答（拿掉休息區、沒蓋就補不了、全滿去最近那座排隊、衛生艙 5 秒）；Q5 開局材料延後到人工測試；I1–I6 全部納入。AI 照指示代簽 Gate A 時被 auto mode 分類器擋下，改由組員 A 自簽 | 0.5h |
| 45 | 2026-12-04 | feature 006 實作 T1–T2 與 S3（組員 A 環境） | 請 AI 逐 task 實作，每個 task 交新 subagent 審查後再核准，S3 交 Verifier | 修正後接受 | `INV` | 開工前 AI 發現原 T1 會讓三天模擬變紅，組員 A 選合併 T1、T2。T1 的三天模擬發現 1 座睡眠艙會有人排隊排到失能：AI 列選項，組員 A 先選「等睡眠艙不算工作」，仍有人在隊伍裡餓死，再選「排隊時先做別件事」才通過；兩次都改 spec、重簽 Gate A。審查 agent 抓到讓位會切到另一條隊伍的 bug，已修並以反向驗證確認測試抓得到；T2 審查指出排隊人數只算站在旁邊的人，組員 A 改定義。AI 一行斷言寫錯使整個測試檔未載入，由測試數下降發現。S3 477/477 跑兩次，A8、A9 由組員 A 手動驗收 | 2.0h |
| 46 | 2026-12-04 | PR #23（組員 A 環境） | 請 AI 起草 PR 內文並用 `gh` 開 PR，起草本紀錄 | 接受 | | 自審 4 條不預先打勾；工時由對話時間推估，待組員 A 確認 | 0.2h |
| 47 | 2026-12-16 | 同步 main 與 feature 007 spec、Gate A（組員 A 環境） | 請 AI 更新到最新、規劃到 MVP 的路徑，起草危機與結局的 spec，數值留給人填 | 修正後接受 | `INV` | 組員 A 選照流程、合併成一個 feature，另加「殖民者崩潰」；Q1–Q6 由組員 A 答；AI 提的單格防護罩被改成全站消耗型，開始畫面為組員 A 另加 | 0.9h |
| 48 | 2026-12-16 | feature 007 實作 T1–T4 與 S3（組員 A 環境） | 請 AI 逐 task 實作，每個 task 交新 subagent 審查後再核准，S3 交 Verifier | 修正後接受 | `INV` | 審查 agent 抓到 `wave_times()` 有副作用、跳天毀損多算一天、毀損後波次仍消耗防護罩，都在該 task 修好；T3 發現 A10 的勝利手動走不到，組員 A 選加「無敵」「材料 +100」並重簽 Gate A。S3 539/539 跑兩次，A8–A10 由組員 A 手動驗收 | 0.8h |
| 49 | 2026-12-16 | PR #25、清理遠端 branch（組員 A 環境） | 請 AI 開 PR，並刪除已合併的遠端 branch | 接受 | | 刪 15 個已合併的遠端 branch | 0.8h |
| 50 | 2026-12-16 | feature 008 spec 與 Gate A（組員 A 環境） | 請 AI 依「資源、負面、結局」三類事件給建議並起草 spec；另想加拆除設施 | 修正後接受 | `INV` | AI 回報拆除 004 已有；組員 A 加「付了代價也只是機率成功」為原則；AI 建議的補給艙、暫停、結果畫面納入；隕石維持危機、不歸事件 | 0.9h |
| 51 | 2026-12-16 | feature 008 實作 T1–T4 與 S3（組員 A 環境） | 請 AI 逐 task 實作與審查；中途加站內時鐘、補給艙改成玩家挑人並預覽狀態 | 修正後接受 | `INV` | 中途重簽 Gate A 一次（加 T3 時鐘、T4 挑人，由 S3 指出「派 X」沒寫代價引發）；審查 agent 抓到跳天測試守不住、預覽數字與失能警告不一致，都已修；S3 597/597 跑兩次，A8 由組員 A 手動驗收 | 0.8h |
| 52 | 2026-12-16 | PR #26 與 007、008 收尾（組員 A 環境） | 請 AI 開 PR，merge 後寫 run 檔、收尾兩份 feature 檔 | 接受 | | 自審 4 條不預先打勾；編輯器改寫的 `project.godot`、`main.tscn` 都還原，未進 commit | 0.8h |
| 53 | 2026-12-17 | feature 009 spec 與 Gate A（組員 A 環境） | 請 AI 起草負面類事件的 spec，數值留給人填 | 修正後接受 | `INV` | 組員 A 選四個事件、與資源類共用名額、每個都有「不處理」；Q1–Q6 照 AI 建議；I1 納入、I2 不採用、I3 改成先用顏色標記 | 0.5h |
| 54 | 2026-12-17 | feature 009 實作 T1–T4 與 S3（組員 A 環境） | 請 AI 逐 task 實作與審查；中途改設備故障的設計 | 修正後接受 | `INV` | T3 初版（事件開著時標出受影響的設施）被組員 A 退回，改成設施故障後留在地圖、花材料 10 修理，拿掉搶修，「派人修」延到 011，重簽 Gate A 一次；審查 agent 抓到約兩成機率失敗的測試、地圖實際畫的顏色沒測到等，都在該 task 修好；S3 650/650 跑兩次，A8 由組員 A 手動驗收 | 1.7h |
| 55 | 2026-12-17 | PR #28 與 009 收尾（組員 A 環境） | 請 AI 開 PR，merge 後寫 run 檔、收尾 feature 檔、起草本紀錄 | 接受 | | AI 有一個收尾 commit（`a5a4791`）在給組員 A 看 diff 前就 commit，已揭露並經事後同意；編輯器改寫的 `project.godot` 已還原，未進 commit | 0.5h |
| 56 | 2026-12-17 | feature 011 spec 與 Gate A（組員 A 環境） | 請 AI 起草派人修理的 spec：先問會決定做法的問題，數值留給人填 | 接受 | `INV` | 三個做法問題（取代立刻修、照建造派工、按了才修）與 Q1–Q5 數值都照 AI 建議；I1「取消修理」納入、I2「修理中換色」不採用 | 0.4h |
| 57 | 2026-12-17 | feature 011 實作 T1–T3 與 S3（組員 A 環境） | 請 AI 逐 task 實作，每個 task 交新 subagent 審查後再核准，S3 交 Verifier | 修正後接受 | | 重簽 Gate A 兩次：T1 審查指出修好再下單的優先度沒定義（定為回到 3）；S3 指出 009 結果文字沒提派人修，組員 A 不採 AI「維持現狀」的建議、改成「派人修理」。審查 agent 抓到派工用錯優先度測不到、一個測試沒真的重新下單，都已修。S3 682/682 跑兩次，A7 由組員 A 手動驗收，期間發現 006 選床讓三人擠同一張床、有人累死，另開 feature | 1.2h |
| 58 | 2026-12-17 | PR #30 與 011 收尾（組員 A 環境） | 請 AI 開 PR，merge 後寫 run 檔、收尾 feature 檔、起草本紀錄 | 接受 | | 自審 4 條不預先打勾；編輯器改寫的 `project.godot` 已還原，未進 commit | 0.3h |
| 59 | 2026-12-17 | 修正 006 選設施（組員 A 環境，branch `fix/006-pod-choice`） | 請 AI 查三人三床擠同一張、有人累死的原因並修正 | 修正後接受 | | AI 查出是 006 R3 只把在用的人算佔用；AI 原把它排成 feature 012，組員 A 指出修 bug 不佔編號，改走 fix branch 與 §10.1 重簽 006 Gate A。組員 A 只修這點，全滿去最近、挑定後不改照舊。審查 agent 無必修，補強兩個測試；686/686 跑兩次，A11 由組員 A 手動驗收 | 1.1h |
| 60 | 2026-12-14 | 期末進度盤點與美術方向（組員 B 環境） | 請 AI 同步 repo、列出剩餘工作，並評估 Game Studios 模板能否用來優化美術 | 修正後接受 | | AI 認為 `SYSTEM.md` 禁止美化，組員 B 指出那只限期中，改走 feature。AI 盤點時誤 clone 另外兩組的 repo（`WORKFLOW.md` §3 禁止），只看到檔名與標題，已刪除並告知，見 run 檔 | 0.2h |
| 61 | 2026-12-15 | feature 012（原編 007）spec、plan 與 Gate A（組員 B 環境） | 請 AI 用 brainstorming 起草基本美術的 spec 與 plan | 接受 | `INV` | 組員 B 選扁平向量、壓力門檻 70、測試由 agent 寫；I1–I10 全部納入；寫 plan 時 AI 發現第二處既有測試要改，加 Q5 由組員 B 核准；`SYSTEM.md` 修改經組員 A 同意 | 0.4h |
| 62 | 2026-12-15 | feature 012 實作 T1–T4（組員 B 環境） | 請 AI 逐 task 用 subagent 實作配色、地圖圖檔、殖民者、面板 | 修正後接受 | | T4 前 AI 發現「!」加進文字會弄壞既有測試，組員 B 選畫在橫條欄，重簽 Gate A。T1–T4 漏派審查 agent，2026-12-17 補審。T4 於 2026-12-16 核准 | 1.2h |
| 63 | 2026-12-17 | feature 012 手動驗收、改配色與外牆（組員 B 環境） | 請 AI 調亮畫面、生幾版色調比較、把牆改成一整圈 | 修正後接受 | | 驗收全過但組員 B 覺得偏暗：試過琥珀黃等色調後選霧藍；外牆退回磨太圓、橢圓、有外框三版。補審抓到換淺地板後臉只有 1.22:1、A6 沒列到，修正後複審 Approved | 1.6h |
| 64 | 2026-12-18 | 合併 main、改號 012、T5（組員 B 環境） | 請 AI 合併組員 A 的 007–009、011，改號並涵蓋新畫面 | 修正後接受 | `INV` | 編號與危機撞號；合併後 10 條測試失敗，其中組員 A 的 4 條要改讀新欄位，加 Q6 由組員 B 核准；I11（三個面板套樣式）納入為 T5；重簽 Gate A | 0.4h |
| 65 | 2026-12-18 | feature 012 S3 與修正（組員 B 環境） | 請新 session 的 Verifier 逐條驗收，再修它找到的問題 | 修正後接受 | | A6 不過：測試只檢查清單裡的色對，漏了人名壓在設施上等三種；另抓到 AI 回報 T5 完成、其實兩個面板沒有底板。修正後重驗 A1–A7 全過，754/754；A8–A10 由組員 B 手動驗收 | 0.8h |
| 66 | 2026-12-18 | PR #33 與 012 收尾（組員 B 環境） | 請 AI 開 PR、草擬 Gate B 留言，merge 後寫 run 檔、收尾 feature 檔、起草本紀錄 | 接受 | | 自審 4 條不預先打勾；Gate B 留言由 AI 起草、組員 B 修改後自己貼；#60–#66 的工時由對話時間推估，待組員 B 確認 | 0.3h |
| 67 | 2026-12-24 | feature 013 工具列（組員 A 環境） | 請 AI 起草並實作底部工具列（拆除、取消、修理、優先度、框選），只做最後驗收 | 修正後接受 | `INV` | 組員 A 不顧 AI 提醒拿掉右鍵指派（SC4 改由優先度承擔）；試玩後加 R8、R9 重簽 Gate A；I1–I4 納入；S3 兩次 | 1.0h |
| 68 | 2026-12-24 | feature 014 封面圖（組員 A 環境） | 請 AI 畫開始與結算畫面的 SVG 封面並調淡遮罩 | 修正後接受 | `INV` | S3 指出結算面板蓋住殖民站一角，站縮小移位；AI 多畫的月球、穿梭機組員 A 保留；驗收結果 commit 漏進 main，由收尾 PR 補 | 0.5h |
| 69 | 2026-12-24 | feature 015 縮小大廳（組員 A 環境） | 請 AI 把大廳改成 36×20 格、每格 46 px | 接受 | `INV` | 組員 A 接受地板只佔 49%（取代 001 A7 的 6 成）；I1 用 `scale` 放大、I2 已 done 的 001 只記 changelog | 0.3h |
| 70 | 2026-12-24 | feature 016 設定與退出（組員 A 環境） | 請 AI 加設定面板（解析度、全螢幕、音量、起始速度）與退出鍵 | 修正後接受 | `INV` | AI 假設作業系統會把視窗限制在螢幕內，S3 實測 Windows 不會，改成只給放得下的大小並重簽 Gate A；「切回視窗沒恢復大小」其實是平鋪視窗管理員造成 | 0.8h |
| 71 | 2026-12-24 | feature 017 音樂與音效（組員 A 環境） | 請 AI 接上組員 A 找的兩首音樂、挑 Kenney 音效、音量拆兩條 | 修正後接受 | `INV` | 組員 A 試聽後換掉 AI 挑的勝利、失敗、事件音效；S3 兩次抓到音樂從頭播、結算播危機音樂、「再玩一次」報錯，都已修；PR #38 只帶進 spec 就 merge，程式另開 #40 | 0.8h |
| 72 | 2026-12-24 | feature 018 游標（組員 A 環境） | 請 AI 用 Kenney 游標包替換一般、按鈕與各工具的游標，並把剩下的 UI 工作拆成 018–020 | 修正後接受 | `INV` | 熱點位置 I1、64 px I2 納入；S3 抓到退出時貼圖洩漏，已修；AI 記驗收時自行把 status 改成 done，下一個 commit 改回 | 0.4h |
| 73 | 2026-12-24 | feature 019 介面風格（組員 A 環境，worktree `group-AI-019`） | 請 AI 把暗色主題重做成科幻控制台風格、加 Noto Sans TC，並把兩個取消合成一個 | 修正後接受 | `INV` | 組員 B 同意推翻 012 R11（組員 A 轉達）；三版配色選 A；事件選項靠下、間距 12 px，兩次重簽；9 個既有測試事先核准才改；S3 量到的面板高度、粗體、邊框色由組員 A 決定 | 0.7h |
| 74 | 2026-12-24 | feature 020 會動的太空背景（組員 A 環境） | 請 AI 讓星空飄移閃爍、加行星星雲、接駁船與小隕石，波次落下時大隕石衝向每個落點 | 修正後接受 | `INV` `API` | `API`：AI 把邏輯類別取名 `Sky`，4.7 內建同名類別，parse 時就擋下，改名 `SpaceSky`；審查 agent 抓到約 6% 小隕石在畫面中間消失，已修；I3「關閉背景動畫」不採用 | 1.0h |
| 75 | 2026-12-24 | 013–020 收尾（組員 A 環境） | 請 AI 把 019 之後的 main 併進 020、寫 019 與 020 的 run 檔、把 002、004、013–020 標成 done、起草本紀錄 #67–#75 | 接受 | | 019 的 run 檔由 020 的 session 依 feature 檔與 019 session 的本機紀錄整理 | 0.4h |
| 76 | 2026-12-25 | CI 與三平台匯出（組員 A 環境，worktree `group-AI-ci`，repo 雜務） | 請 AI 加 GitHub Actions：PR 與 `main` 跑 GUT，推 `v*` tag 時匯出 Windows／Linux／macOS 並建 release | 接受 | | 本機試匯出才發現 macOS universal 要開 ETC2/ASTC，已加；AI 中途用 `git checkout` 誤還原自己加的那行，自行補回並告知；PR #48 首跑 961/961 | 0.6h |
| 77 | 2026-12-25 | feature 022 除錯工具開關（組員 A 環境，worktree `group-AI-022`） | 請 AI 讓正式版不顯示除錯列，用隱藏的啟動參數叫出 | 接受 | `INV` | 組員 A 原想用 `-d`／`--debug`，AI 在 release 匯出版實測會被引擎吃掉，改 `--debug-tools`；I1–I4 全部納入，審查 agent 無阻擋 | 0.5h |
| 78 | 2026-12-25 | feature 023 數值調整（組員 A 環境，worktree `group-AI-023`） | 請 AI 依試玩回饋調產出、開局資源、防護罩、隕石顆數／波數／範圍、補給優先度、事件正負比例與壓力回復 | 接受 | `INV` | 試玩發現生產調成 3 會工作到餓死（同級補給打不斷），補給改 4 並補回歸測試；寫死舊值的測試修改都在 Q1–Q4 事先核准；組員 A 要求數值調整走簡化流程，R6–R9 未另審 | 1.5h |
| 79 | 2026-12-25 | feature 024 新開始畫面與各結局圖（組員 B 環境） | 請 AI 先做報告用的封面圖，再把新封面與三種結局的圖改進遊戲 | 修正後接受 | `INV` | I1–I4 全部納入；組員 B 要求移開切過副標的設定面板，重簽 Gate A；審查 agent 兩次指出測試漏洞、S3 抓到標題偏右 14 px，都已修；工時由對話時間推估，含收尾 | 1.0h |
| 80 | 2026-12-25 | release v1.0.1 與期末報告第 3 節（組員 B 環境） | 請 AI 起草 release 說明、下載 release 檢查、起草報告並更新數字與截圖、把對話紀錄去個資 | 修正後接受 | | 封面圖改過三輪（中文標題、按鍵、各結局圖）；Windows 與 Linux 版沒有實際開過，報告照實寫；工時與 #81 合計 3h，由組員 B 估計，兩筆各半 | 1.5h |
| 81 | 2026-12-25 | 人寫測試與重構（組員 B 環境，PR #54–#56） | 請 AI 依 mutation 結果指出沒測到的地方並講解寫法、執行 `_steps()` 的 Move Method、講解手動重構 | 修正後接受 | | 3 個測試與 `_release_work()` 由組員 B 手寫，AI 沒有代寫；手動重構第一版漏了呼叫，8 個測試失敗後補上；AI 建議縮成一行，未採用；量測腳本把 1 個變異誤記為抓到，重跑後更正 | 1.5h |

**結果**：`接受` ／ `修正後接受` ／ `部分接受` ／ `拒絕`

**標記**：`API`（AI 產出過時或不存在的引擎 API）／ `INV`（AI-invented requirement）／ `DUP`（只是在重現參考遊戲的設計）。#1–#26 都在流程文件階段，還沒碰到引擎 API 與遊戲需求，三個標記都空白；從 #27（feature 001）開始才有。

---

## 3. 統計

每個里程碑或每週更新一次。

| 項目 | 數 |
| --- | --- |
| 紀錄筆數 | 81 |
| 接受 ／ 修正後接受 ／ 部分接受 ／ 拒絕 | 31 ／ 45 ／ 5 ／ 0 |
| `API` 筆數 | 2（#29、#74） |
| `INV` 筆數（含 `DUP`） | 28（#27、#29、#31、#33、#37、#40、#44、#45、#47、#48、#50、#51、#53、#54、#56、#61、#64、#67–#74、#77–#79；共 86 項：feature 001 的 I1–I6 全部納入；feature 003 的 I1–I7 中 I4、I7 修改後納入、I6 部分納入；feature 005 的 I1–I8 全部納入；feature 006 的 I1–I6 全部納入；feature 007 的 I1–I4 中 I1 修改後納入、其餘納入；feature 008 的 I1–I8 中 I4、I7 經組員 A 擴大後納入、其餘納入；feature 009 的 I1–I3 中 I1 納入、I2 不採用、I3 修改後納入；feature 011 的 I1–I2 中 I1 納入、I2 不採用；feature 012 的 I1–I11 全部納入；feature 013 的 I1–I4、014 的 I1、015 的 I1–I2、016 的 I1–I2、017 的 I1–I3、018 的 I1–I2、019 的 I1–I4 全部納入；feature 020 的 I1–I3 中 I1、I2 納入、I3 不採用；feature 022 的 I1–I4、023 的 I1–I2、024 的 I1–I4 全部納入） |
| 累計工時 | 55.1h（組員 B 26.1h、組員 A 29.0h） |


---

## 4. 流程成本觀察

本組方法論的第一個可量化結果，記在這裡是因為過了這個階段就量不回來。

**2026-11-10，workflow v2.0 瘦身前**（repo 開張第 4 天）：

| 項目 | 量 |
| --- | --- |
| `docs/` 總量 | 25,226 字 / 973 行 |
| GDScript | 0 個檔案 |
| scene | 0 個檔案 |
| feature spec ／ plan | 0 ／ 0 份 |

成本分布：`WORKFLOW.md` 50%、記錄「怎麼寫那份流程」的 run 檔 21%、還沒人用過的範本 19%、課程真正要求的 ai-log 10%。

**觀察**：agent 驅動的 spec-driven 把成本從寫程式移到寫規格與留證據。三個成因裡只有第一個是方法論本身的性質（規格要先寫清楚），另兩個是流程設計失誤（同一事實記 4–6 次、雜務也套完整流程）。v2.0 砍掉後兩者，作業要求的四項紀錄一條沒少。

**待觀察**：v2.0 之後跑 feature 001 到 003，比較「文件字數／程式碼行數」的比值會不會收斂。

---

## 填寫原則（摘自範本）

1. **「拒絕」和「修正」的理由最有價值**，報告主要靠這些。接受的可以寫簡略一點。
2. **`API` 和 `INV` 一定要分開**。前者是 Godot 4.7 晚於模型知識截止造成的雜訊，後者才是三組要比較的現象。
3. 工時算實際花在這件事上的時間，**包含 review AI 產出與修正的時間**。
4. 當天沒用 AI 不用補紀錄；但完全沒有紀錄的一段時間，報告裡要能解釋。
5. 客戶訪談的問答紀錄不寫在這裡，依 `VISION.md` 第 9 節第 4 點另存於 `docs/meeting/`。

---
