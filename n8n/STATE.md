# STATE.md — edu-rpg Build Orchestrator (Option A)
> 4-SHP source of truth. Update this file after every meaningful action, on any surface (Chat / Code / Cowork / Design).

**Last updated:** 2026-07-22 (Claude Code session — **Hostinger migration in progress**)
**Phase:** Option A — proven complete on n8n Cloud (T1-T7, execution 333). Now migrating to self-hosted n8n on Hostinger (`srv1772727.hstgr.cloud`) for consistency with the rest of JKRLZ's automation, which has already moved off n8n Cloud. See §8 below.
**Make.com:** confirmed retired for new orchestration as of 2026-07-05 (Notion page "Make.com Automation Hub" marked historical-only: *"New JKDailyMana / SPRINT-001 orchestration should be re-specified as an n8n workflow"*). No conflict with this build — n8n is the only automation tool touching edu-rpg.
**Next phase gate:** Close out Hostinger migration (§8 TODO) → cut over → decide fate of the old Cloud workflow. Option B (migrate top-3 Make.com pain scenarios) still needs JK6 input on §7 queue if applicable.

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
- [x] **T6. Test run — CLOSED, first fully clean end-to-end pass.** DONE 2026-07-13. Execution 333: validate ✅ → export-web ✅ → Slack approval (`#builds`, JK6 clicked Build Android) ✅ → Android export ✅ → Notion tracker updated (`Status: Done`) ✅ → final SITREP posted ✅. Verified independently via Slack read + Notion fetch + GH Actions run status, not just n8n's own "success" label.
- [x] **T7. Result logged** (§6 below). Option B queue (§7) still needs JK6 input — top-3 Make.com pain scenarios (moot if Make.com is already fully retired per §"Make.com" note above).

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
12. **The 2 SITREP Slack nodes had zero credential bound** even after Slack was "wired" — JK6 only attached the credential while editing the "Approve Android Build" node in the UI; it didn't propagate to the other 2 Slack nodes. Also needed `authentication` flipped from `accessToken` to `oAuth2` to match the attached `slackOAuth2Api` credential (the two are paired — n8n picks the credential *type* based on the `authentication` param, not the other way around).
13. **The Notion Build Tracker page (T5) was created via Claude's own Notion MCP connection — a different integration than the one wired into n8n.** Notion pages are private-by-default to whichever integration created them; a separate integration (like n8n's) gets `"resource could not be found"` even with valid API credentials, until a human explicitly adds that integration under the page's `···` → Connections menu. Notion's API has no endpoint to grant this — UI-only, by design. Fixed 2026-07-13 (JK6 added the connection).
14. **`export-android.yml` never actually signed the APK.** `export_presets.cfg` ships with empty `keystore/release*` fields (relies on Godot's `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD` env-var fallback), but the workflow never set them → "Could not find release keystore." Fixed 2026-07-13: generated a fresh self-signed release keystore locally (`keytool`, JDK 17), stored as 3 repo secrets (`ANDROID_KEYSTORE_BASE64`/`ANDROID_KEY_ALIAS`/`ANDROID_KEYSTORE_PASSWORD` — JK6 approved pushing these; local plaintext copies deleted immediately after), wired into a new "Set up release keystore" step + env vars on the export step. ⚠️ **This keystore is the only signing key edu-rpg has** — if this ever ships to Play Store, losing it means losing the ability to update the app under the same listing. Currently backed up nowhere but GH Secrets (encrypted, but GitHub-only). Revisit before any real release: back this up to Bitwarden or equivalent.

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
| 2026-07-10~13 | executions 227, 228, 229, 230, 233, 242 | ❌ each hit exactly one new bug, then dead-ended | See §4 gotchas #8-#14 for the full bug list found+fixed across these runs (n8n `inputs` JSON encoding, `resumeUrl` naming, missing/mismatched Godot templates, IF-node type validation, missing SITREP credentials, Notion cross-integration permission, missing Android signing keystore). No n8n retry/resume-from-failure API exists via MCP, so every bug required a fresh full run to re-test. |
| 2026-07-13 | build-20260712-211116 (n8n exec 333) | ✅ **FULL SUCCESS — first fully clean end-to-end run** | validate ✅ → export-web ✅ → Slack approval (JK6 clicked Build Android) ✅ → Android export ✅ → Notion `Status: Done` ✅ → final SITREP posted ✅. Verified via Slack read, Notion fetch, and GH Actions run status — not just n8n's own execution label. |

## 7. Option B queue (fill before starting)

Top-3 Make.com scenarios by pain (breakage / cost / manual babysitting):
1. _(TBD — 형님 to list)_
2. _(TBD)_
3. _(TBD)_

## 8. Hostinger migration (in progress, 2026-07-22)

**Why:** company-wide automation already moved off n8n Cloud onto a self-hosted instance on Hostinger VPS (`srv1772727.hstgr.cloud`) for consistency/cost. edu-rpg's orchestrator was still on Cloud — this migrates it to match.

| Asset | Status | Location |
|---|---|---|
| New workflow `edu-rpg Build Orchestrator` | ✅ CREATED via `create_workflow_from_code`, 11 nodes, `validate_workflow` passed pre-submit, **inactive**, `triggerCount: 0` | https://srv1772727.hstgr.cloud/workflow/v6kFQXzSpVkdzunr |
| Slack credential | ✅ Auto-bound to existing instance credential "Slack account" (`slackApi`/`accessToken` — this instance uses access-token auth, not OAuth2 like Cloud did) | reused, no action needed |
| Notion credential | ✅ Auto-bound to existing instance credential "Notion account" | credential reused, but **page connection is separate** — see TODO below |
| GitHub credential | ❌ Does NOT exist on this instance yet | needs creation |
| Old Cloud workflow `uV7W7WikcbY6gQ7X` | Untouched, still active-capable | https://jkpsyched.app.n8n.cloud/workflow/uV7W7WikcbY6gQ7X — recommend: leave inactive as fallback until Hostinger version passes its own full test run, same pattern as "Content Staging Loop"/"Gen Lane E2E Test" migrations |

**All 14 gotchas from §4 carried over verified** (JSON.stringify inputs, `resumeUrl` naming match, loose IF-node type validation, correct Slack auth/credential-type pairing, Godot template version consistency, Android signing wiring) — confirmed via `get_workflow_details` node-by-node diff against the Cloud build. Nothing was lost in the port.

**TODO before first Hostinger test run** (a sticky note in the workflow itself also lists these):
- [ ] **Create a GitHub credential** on the Hostinger instance (classic PAT, `repo`+`workflow` scopes — same scopes as the Cloud one). No create-credential API exists via the n8n MCP server; this is a UI-only step, same constraint as T3 was on Cloud. Needs JK6 in the n8n UI (Settings → Credentials → New → GitHub).
- [ ] **Grant this instance's Notion integration access** to the Build Tracker page (`···` → Connections on https://app.notion.com/p/3996be56ac0081c1a76df6b75ebc19f8). Same class of issue as gotcha #13 — Notion connections are per-integration and don't transfer even for the same page, and there's no API for it.
- [ ] **Confirm `#builds` Slack channel is reachable** by this instance's Slack credential (should be, since Slack auth is instance-wide, but not yet verified live).
- [ ] Once the above 3 are done: run one full test execution, verify independently (GH Actions run status + Slack message content + Notion page state — same T6 standard as Cloud), then log the result in §6.
- [ ] Decide cutover: deactivate/archive the Cloud workflow once Hostinger passes, update this doc's canonical Workflow ID.
