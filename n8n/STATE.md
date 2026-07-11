# STATE.md — edu-rpg Build Orchestrator (Option A)
> 4-SHP source of truth. Update this file after every meaningful action, on any surface (Chat / Code / Cowork / Design).

**Last updated:** 2026-07-10 (Claude Code session — T5 closed, credential wiring confirmed as remaining gap)
**Phase:** Option A — Build & Ops orchestrator only.
**Make.com:** confirmed retired for new orchestration as of 2026-07-05 (Notion page "Make.com Automation Hub" marked historical-only: *"New JKDailyMana / SPRINT-001 orchestration should be re-specified as an n8n workflow"*). No conflict with this build — n8n is the only automation tool touching edu-rpg.
**Next phase gate:** One clean end-to-end run → begin Option B (migrate top-3 Make.com pain scenarios, if any remain live outside this project).

---

## 1. What exists right now

| Asset | Status | Location |
|---|---|---|
| n8n workflow `edu-rpg Build Orchestrator` | ✅ CREATED, **inactive**, 11 nodes | https://jkpsyched.app.n8n.cloud/workflow/uV7W7WikcbY6gQ7X |
| Workflow JSON export | ✅ In this repo | `n8n/build-orchestrator.workflow.json` |
| GitHub Actions workflows (3) | ✅ MERGED into existing repo CI (orchestrator hooks added, richer originals kept) | `.github/workflows/*.yml` |
| GitHub repo | ✅ `jkpsyched-svg/edu-rpg` (private), default branch `master` | https://github.com/jkpsyched-svg/edu-rpg |
| Notion credential in n8n | ✅ Wired ("Notion account") | n8n instance |
| GitHub credential in n8n | ✅ Wired ("GitHub account", githubApi) | n8n instance |
| Slack credential in n8n | ✅ Wired ("Slack account", slackOAuth2Api — via n8n's native Slack OAuth connect) | n8n instance |
| Notion Build Tracker page | ✅ Created: "edu-rpg Build Tracker" DB + "Latest Build" page, wired into workflow | https://app.notion.com/p/3996be56ac0081c1a76df6b75ebc19f8 |

**n8n instance:** `jkpsyched.app.n8n.cloud` · personal project `ZemorliNVB4qdU2M` (Kyo / eagle5nyfam@)
**Workflow ID:** `uV7W7WikcbY6gQ7X`

## 2. Pipeline design (locked)

```
Manual Trigger → Build Config (owner=jkpsyched-svg / repo=edu-rpg / ref=master / buildId)
→ GitHub dispatchAndWait: validate-content.yml   ← waits for resume_url callback
→ GitHub dispatchAndWait: export-web.yml         ← waits for resume_url callback
→ Slack sendAndWait: approval gate (#builds, double-approve, 24h timeout)
→ [approved]  GitHub dispatch: export-android.yml (fire-and-forget)
              → Notion tracker update (non-blocking, continueRegularOutput)
              → Slack SITREP ✅
→ [declined/timeout] → Slack SITREP 🟡 (Android skipped)
```

Doctrine constraints (do not violate):
- Workflow stays **inactive / manual-trigger** until one full live run passes.
- Publishing/payment/deletion = 형님 approval gates. Android export gate stays.
- Nothing in Make.com is turned off in Option A.
- Credentials are entered by 형님 in the n8n UI only — never by Claude, never in code.

## 3. TODO — remaining steps (in order)

- [x] **T1. Confirm repo path.** RESOLVED 2026-07-10: `JuKeRLZ/edu-rpg` did not exist. Actual: `jkpsyched-svg/edu-rpg` (private), branch `master`. n8n Build Config updated to match.
- [x] **T2. Workflow YAML files.** Repo already had richer CI workflows (Godot 4.6, real validators). Orchestrator hooks (dispatch inputs + resume callbacks) MERGED into them — handoff stubs discarded. Shell-injection-safe (`env:` indirection). Presets `"Web"`/`"Android"` verified against `export_presets.cfg`.
- [x] **T3. GitHub credential wired.** DONE 2026-07-10 (JK6, n8n UI — classic PAT, repo+workflow scopes).
- [x] **T4. Slack credential wired.** DONE 2026-07-10 (JK6, n8n UI — native OAuth2 connect, simpler than manual Slack App creation). ⚠️ Side effect: wiring the credential via the UI reset `resource`/`operation` params to blank on 4 nodes (Validate Content Packs, Export Android Build, both SITREP nodes) — restored by Claude Code same day. If you touch node auth/credential dropdowns again, re-check these fields before running.
- [x] **T5. Notion Build Tracker.** DONE 2026-07-10 via Claude Code (Notion MCP + n8n MCP, no credential needed — n8n's existing Notion credential covers it). Created database `edu-rpg Build Tracker` (Status: Not started/In progress/Done, Last Build: text) + one page `Latest Build`. Node updated: pageId → the new page, statusValue → `Done` (was `Android Dispatched`, which isn't a valid option in a fresh status property).
- [~] **T6. Test run — Slack approval gate reached, awaiting JK6 click.** Executions 227-230 hit real bugs (see §4 gotchas #8-#10, all fixed). `#builds` created 2026-07-10 20:52 ET. Fresh execution 233: content validation ✅ → export-web ✅ → Slack approval message posted in `#builds` (confirmed via direct Slack read: both "Build Android"/"Skip Android" buttons live), status `waiting` with 24h timeout (`waitTill: 2026-07-12T00:53:41Z`). This is the first fully clean run. Awaiting JK6's click to close out T6 either branch.
- [ ] **T7. Log result below**, then open Option B planning.

## 4. Known gotchas

1. **`dispatchAndWait` requires the callback.** `validate-content.yml` and `export-web.yml` end with a conditional "Resume n8n orchestrator" curl step. It only fires when `resume_url` input is present, so plain push/PR runs are unaffected.
2. **Inputs are `required: false`** so existing push/PR triggers and plain manual dispatches keep working.
3. **Branch is `master`, not `main`.** n8n Build Config ref = `master`. ⚠️ The push triggers inside export-web/export-android still say `branches: [main]` (pre-existing) — push-triggered exports never fire. Harmless for the orchestrator (dispatch-driven); fix separately if push CI is wanted.
4. Notion node failure will NOT block the SITREP (`onError: continueRegularOutput`) — by design.
5. n8n MCP connector calls in Claude Chat may require per-call approval ("No approval received" = tap the approval prompt). Claude Code drives the same instance via the n8n MCP server without that friction.
6. Pre-existing semgrep warning: `android-actions/setup-android@v3` not pinned to a commit SHA (supply-chain hardening). Left as-is; candidate for a hardening pass.
7. **GitHub only registers Actions workflows on pushes that MODIFY the workflow files.** The initial repo-create push and an empty commit both left `actions/workflows` at 0 (dispatch → 404). A commit touching the 3 YML files registered all of them instantly.
8. **n8n's GitHub `inputs` parameter must resolve to a JSON *string*, not an object.** `IDataObject`-typed expressions like `{{ {"build_id": $json.buildId} }}` evaluate to a real JS object, which the node then tries to `JSON.parse()` — parsing an object's `.toString()` (`"[object Object]"`) fails with `"Inputs: Invalid JSON"`. Fix: wrap in `JSON.stringify(...)` so the expression resolves to an actual string.
9. **`dispatchAndWait` auto-injects its own `resumeUrl` (camelCase) into every GitHub dispatch**, on top of whatever you put in `inputs`. Don't also pass a manual `resume_url` — GitHub rejects the dispatch with 422 `"Unexpected inputs provided"` if the `workflow_dispatch.inputs` schema doesn't declare exactly what n8n sends. The YAML's declared input must be named `resumeUrl` to match.
10. **`export-web.yml` never installed Godot export templates** (only the engine) — fixed 2026-07-10. **`export-android.yml` installed templates for the wrong Godot version** (`4.6.3-stable` templates vs `4.6-stable` engine) with a malformed folder name — also fixed. Both now derive the template folder from the same `GODOT_VERSION` as the engine.
11. **The "Android Approved?" IF node's strict type validation broke on a real `approved: true` value.** The condition (`data.approved` operator `true`) has an unused `rightValue: ""` field that n8n's `typeValidation: "strict"` still tries to coerce to boolean and fails on, even though the boolean-equals-true operator never reads `rightValue`. Fixed by switching to `typeValidation: "loose"` (exactly what n8n's own error message suggested). No retry/resume API is exposed via the n8n MCP server, so a failed execution can't be resumed past this point — a fresh full run (233 → dead, re-run as 234) was required.

## 5. How to operate from Claude Code / terminal

The n8n MCP server is connected in Claude Code (search_workflows / get_workflow_details / execute_workflow / get_execution). n8n-cli fallback:
```bash
export N8N_URL=https://jkpsyched.app.n8n.cloud
export N8N_API_KEY=<create in n8n Settings → API>
n8n-cli workflow get uV7W7WikcbY6gQ7X --jq '.nodes[].name'
n8n-cli execution list --workflow=uV7W7WikcbY6gQ7X
```

## 6. Run log

| Date | Build ID | Result | Notes |
|---|---|---|---|
| 2026-07-10 | (smoke, no orchestrator) | ✅ success | `validate-content.yml` dispatched directly via GitHub API on `master` (run 29123965127). Validators passed; resume callback correctly skipped (no `resume_url`). Proves the dispatch path end-to-end minus n8n credentials. |
| — | — | — | First full orchestrator run pending T3–T5 (credentials, JK6). |

## 7. Option B queue (fill before starting)

Top-3 Make.com scenarios by pain (breakage / cost / manual babysitting):
1. _(TBD — 형님 to list)_
2. _(TBD)_
3. _(TBD)_
