# Submission — Invoicely Lite Support Lab (Round 3)

| | |
|---|---|
| **Name** | _[Your full name]_ |
| **Email address (same as application)** | _[Your application email]_ |
| **Assignment email received (IST)** | _[dd Mon yyyy, hh:mm]_ |
| **Submitted (IST)** | _[dd Mon yyyy, hh:mm]_ |
| **Repository link** | _[https://github.com/your-username/your-repo]_ |
| **Total time spent (real time)** | _[h:mm — see time log]_ |
| **Contact rule** | _[yes]_ — I contacted Complyance only by email to hr@complyance.io. |

> All customer replies below are **drafts** written on the **exercise clock** (Monday 7 December 2026, Asia/Dubai, GST). No real emails were sent. Evidence timestamps come from my local reproduction of the lab (real clock, 3 December 2026, **UTC**; the portal and Grafana show the same moments in GST = UTC+4).

---

## 1. Assignment Overview

I worked the shift as the on-call **L1 Product Support Engineer** for Invoicely Lite, a fictional UAE e-invoicing portal. Five items arrived in the inbox during the morning:

| # | Arrived (GST) | From | Subject |
|---|---|---|---|
| 1 | 09:05 | Imran Al Hashmi, Falcon Builders Supply | Monthly upload stuck on "Processing", "already exists" errors |
| 2 | 09:42 / 09:50 | Grafana alert + Meera Pillai (CSM) | API restarted 3 times; 502s; invoices stuck in "Validated"; Harbour View go-live Wed |
| 3 | 10:15 | Mariam Haddad, Al Sabah Fuel & Lubricants | Invoices rejected with BR-CO-15; auditor needs an explanation |
| 4 | 11:30 | Kevin Mensah, Skyline ERP (for Zahra Medical) | Invoices "Submitted" but the buyer did not receive them |
| 5 | 12:10 | Aisha Al Mazrouei, Sidr Tree Café | All invoices rejected because of the date format |

**Items fully investigated:** all five. The assignment asks for at least three. I investigated all five because tickets 1, 2 and 4 share the same import and submission code. Checking all of them made it easier to separate one cause from another, and ticket 5 was quick to verify.

**What I can say is resolved and what is not:**

- **Ticket 5 (Sidr):** a workaround is verified. A corrected file was accepted in the lab.
- **Ticket 1 (Falcon):** the customer can be answered (in the reproduction all 8 invoices were delivered exactly once), but the product defect is escalated, not fixed.
- **Tickets 2, 3 and 4:** root causes are confirmed and escalated to engineering. They are **not resolved**. They need code changes and, for tickets 2 and 4, a data repair.

---

## 2. Environment and Setup

| Item | Detail |
|---|---|
| Machine | Windows 11, Docker Engine 29.10.1 and Compose v5.8.1 inside WSL2 Ubuntu 22.04 (4 CPUs, ~3.7 GiB for Docker) |
| Stack | `make up` (all 9 services healthy), then `make reset` for a clean database ([00-make-up.log](evidence/00-make-up.log), [00b-environment.txt](evidence/00b-environment.txt)) |
| Extra tools | Python packages Playwright (screenshots through the existing Microsoft Edge) and openpyxl (to read the Excel samples) |
| Docker access | Commands ran as root inside WSL, because the WSL user is not in the `docker` group. No system settings were changed. |

**How the morning was reproduced:**

1. Uploaded the clean Date Palm sample to see what "normal" looks like.
2. Ran `make load`, which replays the four customer files plus 240 peak-hour uploads.
3. Reproduced Falcon by uploading its file three times **through the portal**, the way the customer did.
4. Ran small targeted tests: a memory experiment, Retry behaviour, and the corrected Sidr file.

**Known limitations of my lab environment:**

- The cAdvisor "Containers" panels in Grafana show *No data* under WSL. Memory evidence came from the API's own metrics, `docker events` and the kernel log instead.
- Grafana itself ran out of memory twice while full-dashboard screenshots were being taken. That was caused by the screenshot tool, not by the incidents, and it's noted in [00b-environment.txt](evidence/00b-environment.txt).
- The dashboard shows 3 API restarts: 2 are out-of-memory kills during the load, and 1 is a deliberate restart before the Falcon test.

**No application source code or seed data was changed.** The one code fix I propose was tested in a separate scratch copy and is attached only as a diff.

---

## 3. Support Ticket Summary

| # | Customer | What the customer sees | What is actually happening (confirmed) | Status at end of shift |
|---|---|---|---|---|
| 1 | Falcon Builders | Upload "fails"; some invoices say "already exists" | The 600-row file takes ~121 s; the portal stops waiting at 60 s. The API keeps processing, so each retry creates a competing import. | Customer answer ready; defect **escalated** (P2) |
| 2 | Several (alert, CSM) | 502 errors, invoices stuck in "Validated" | The API is killed for running out of memory, because it keeps every uploaded file in memory | **Escalated** (P1); partial workaround |
| 3 | Al Sabah Fuel | 3 invoices rejected with BR-CO-15 | Our "total with VAT" calculation uses unrounded amounts and comes out 1–2 fils short | **Escalated** (P2); fix proposed and unit-tested |
| 4 | Zahra Medical / Skyline | 32 of 40 invoices "Submitted", never received | The ASP answered "too many requests" (HTTP 429) and our system ignored it | **Escalated** (P1, linked to #2) |
| 5 | Sidr Tree Café | Every invoice rejected (AE-BR-04) | Dates typed as `13/11/2026`; the portal only accepts `2026-11-13`. Works as documented. | Workaround verified; reply sent (draft) |

---

## 4. Priority and SLA Assessment

I set priorities with the questions in `docs/sla-matrix.md`:

1. Can invoices reach the ASP at all?
2. How many invoices or customers are affected?
3. Is it one user, with a workaround?
4. Is it a question, or documented behaviour?

Business deadlines then moved items up within their level.

| # | Priority | Why | First response due / sent | Updates | Resolution target |
|---|---|---|---|---|---|
| 2 | **P1** | API repeatedly killed; 502s for several customers; invoices not reaching the ASP; go-live in two days | 10:12 / **09:55** | every 30–60 min | 13:42 (4 h) |
| 4 | P2 → **P1** | Opened as P2. Raised at 11:40 once I saw 80 % of the batch was never delivered and the same problem affected every high-volume sender, including Harbour View | 12:00 / **11:45** | every 30–60 min | 15:30 |
| 1 | **P2** | One customer, part of the invoices in an unknown state, risk of duplicates; month-end close | 10:05 / **09:15** | every 2–4 h | 17:05 |
| 3 | **P2** | Some invoices rejected; same defect can hit any seller with 3-decimal prices; external auditor involved | 11:15 / **10:30** | every 2–4 h | Tue 08:15 |
| 5 | **P3** | One user, product working as documented, simple workaround. Not P4, because she's blocked from invoicing today. | 16:10 / **12:25** | daily | Thu 10 Dec 12:10 |

**Order I worked them:**

1. Falcon (first to arrive).
2. Paused Falcon at 09:50 for the P1 alert.
3. Acknowledged Al Sabah at 10:30.
4. Acknowledged Zahra at 11:45 and linked it to the P1.
5. Returned to Falcon, Al Sabah and Sidr between P1 updates.

**Where I changed my mind:** Zahra went from P2 to P1 once the ASP data showed a silent, platform-wide failure. My go-live advice for Harbour View also changed: after ticket 2 alone it was "OK once memory is fixed". After ticket 4 it became "conditional on both fixes and a full-volume test".

---

## 5. Investigation and Findings

The times in each table follow the exercise shift. The findings come from the lab reproduction and are linked to evidence.

### Ticket 1 — Falcon Builders: upload stuck on "Processing"

| Time | Check | Finding |
|---|---|---|
| 09:10 | Opened the attached file | 600 rows, 8 invoices (FBS-2611-001…008), only **5 distinct buyers**. Dates and TRNs valid. Nothing wrong with the file. |
| 09:20 | Baseline: clean Date Palm upload ([01](evidence/01-baseline-date-palm.txt)) | 12 rows in 2.5 s, roughly 0.2 s per row. At that rate 600 rows take ~120 s. |
| 09:25 | Falcon file sent straight to the API ([02](evidence/02-make-load.log)) | HTTP 201 after **121.3 s**, all 8 Accepted. The file works; it's just slow. |
| 09:30 | Portal proxy code | `web/app/api/[...path]/route.ts:6` stops waiting after **60 s** and returns 504. |
| 09:35 | Importer code | `importer.go:38` runs the import on `context.Background()`, so it **continues after the user gets the error**. |
| 09:40 | Validation code + metrics ([09](evidence/09-falcon-portal-uploads.txt)) | `validate.go:166` looks up the buyer on Peppol **once per row** (~0.2 s each, no cache). Prometheus: 1,831 lookups for 3 uploads. |
| 11:00 | 3 uploads through the portal, ~65 s apart ([09](evidence/09-falcon-portal-uploads.txt)) | Each one: **504 shown at 60 s** (web log `TimeoutError`), while the API logged **201 at ~121 s**. The error text ends with "Please try again" (`UploadForm.tsx:8`). |
| 11:10 | Outcome per invoice (SQL + ASP document list) | Upload 1: 001–004 Accepted, 005–008 rejected AE-BR-09. Upload 2: all rejected. Upload 3: 005–008 Accepted. The ASP holds **each number once**: no duplicates. |
| 11:15 | Why did upload 1 reject its own invoices? (`store.go:298-307`) | The message says "already exists … with status **'Parsed'**". Upload 2's rows were saved before validation, and the duplicate check counts *Parsed* rows from another upload as existing. |
| 11:30 | Worst case, linked to ticket 2 | If the API is killed mid-import, invoices stay *Parsed*, cannot be retried (409) and block future uploads ([11](evidence/11-orphaned-invoices-retry.txt)). |

**Ruled out:** a file-size problem (163 KB, parsed in 85 ms) and duplicate invoices reaching buyers.

### Ticket 2 — API restarts, 502 errors, invoices stuck in "Validated"

| Time | Check | Finding |
|---|---|---|
| 09:52 | Grafana dashboard and alert rules ([20](evidence/screenshots/20-grafana-overview-dashboard.png), [29](evidence/screenshots/29-grafana-alert-rules.png)) | "API process restarts" in red. *API restarted* alert firing; the *5xx responses* alert stayed Normal, so it missed the outage. |
| 09:58 | `docker inspect` / `docker events` ([03](evidence/03-api-oom-docker.txt)) | `oom` → `die exitCode=137` → `start` at 19:41:38Z and 19:42:06Z (repro clock). |
| 10:00 | Kernel log ([03](evidence/03-api-oom-docker.txt)) | "Memory cgroup out of memory: Killed process … (api) anon-rss:129764kB". The limit is 128 MiB (`docker-compose.yml:60-61`). |
| 10:10 | Memory over time ([04](evidence/04-api-memory-prometheus.txt), [22](evidence/screenshots/22-grafana-api-go-heap.png)) | Memory rises with each upload and **stays high when idle** (~90 MiB heap, 109 MiB RSS). Goroutines return to normal, so it's not a goroutine leak. |
| 10:20 | Source code | `importer.go:95` saves every uploaded file, its parsed workbook and its invoices into `SourceCache` (`sources.go:31-36`). Nothing ever removes them. |
| 10:40 | Controlled test ([10](evidence/10-memory-retention-experiment.txt)) | 25 small uploads: RSS 55 → 84 MiB, no drop after 60 s idle. The first upload's rows are still in memory. |
| 10:50 | Database impact ([05](evidence/05-db-state-after-load.txt)) | **15 imports stuck in Processing**, **48 invoices Parsed**, **30 Validated**. 37 of 240 peak uploads failed (connection refused or EOF). |
| 11:00 | Why "Validated" invoices stop moving (`submit.go:65`, `main.go:56-57`) | The send queue lives in memory and is lost on restart. Nothing re-queues those invoices at start-up. |
| 11:05 | Tested Retry ([11](evidence/11-orphaned-invoices-retry.txt)) | "Retry stuck invoices" recovers *Validated* (5 → Accepted). *Parsed* returns 409, so engineering is needed. |
| 12:00 | Monitoring gaps | 502s are generated by the web proxy, which has no metrics. 429s are logged at INFO. The queue gauge shows 0 after a restart, which hides the lost work. |

### Ticket 3 — Al Sabah Fuel: BR-CO-15 rejections

| Time | Check | Finding |
|---|---|---|
| 10:35 | Opened the file | 6 invoices, prices per litre with 3 decimals. Every line amount is correctly rounded (e.g. 3125 × 2.917 = 9115.625 → 9115.63). **The customer's figures are correct.** |
| 10:40 | Replay ([02](evidence/02-make-load.log), [08](evidence/screenshots/08-al-sabah-ASF-2611-0044-BR-CO-15.png)) | 3 Accepted; **0042, 0044 and 0046 rejected by the ASP** with BR-CO-15. |
| 10:50 | Totals sent to the ASP ([06](evidence/06-al-sabah-br-co-15-db.txt)) | 0042: sent 15022.42, expected 15022.43. 0044: 11817.57 vs 11817.59. 0046: 5610.99 vs 5611.00. |
| 11:00 | `pint.go:157-187` | Total excluding VAT and VAT use the rounded line amounts, but the **total including VAT is recalculated from unrounded quantity × price** (`pint.go:171`, `:184-185`). |
| 11:10 | Why only some invoices fail | Only lines whose quantity × price ends in half a fils produce a difference. 0041, 0043 and 0045 have none. |
| 11:20 | Dead end | A first offline simulation predicted only 2 rejections, because the script rounded 9115.625 down in floating point. The live system showed 3. I went with the system. |
| 13:00 | Unit test in a scratch copy, run in the project's Go image ([13](evidence/13-al-sabah-unit-test-before-after.txt)) | Current code fails 0042/0044/0046 exactly as in the lab. With the proposed one-line change, all 6 pass ([diff](evidence/proposed-fixes/br-co-15-pint-totals.diff)). |

### Ticket 4 — Zahra Medical: invoices "Submitted" but not received

| Time | Check | Finding |
|---|---|---|
| 11:35 | Opened the file | 40 invoices: 35 for Emirates Palm Hospital, 5 for Coral Reef Resorts. |
| 11:38 | Replay ([02](evidence/02-make-load.log)) | HTTP 201, then **8 Accepted and 32 Submitted**. The 32 never change. |
| 11:40 | ASP side: `GET /v1/documents?sender=0235:1006453719` ([08](evidence/08-zahra-asp-vs-portal.txt)) | The ASP received **only 8** (ZMS-1207-001 to 008: 7 to the hospital, 1 to Coral Reef). The other 32 never arrived. |
| 11:45 | Logs in Loki ([07](evidence/07-zahra-429-logs.txt)) | ASP: 32 × "rate limit exceeded". API: 32 × `status_code 429`, logged as INFO. |
| 11:50 | Docs and ASP mock (`asp-mock/main.go:36-37`) | Fair-use limit: 8 at once, then 2 per second per sender. A 429 means "not received, send again". |
| 11:55 | `submit.go:114`, `:133-155` | The invoice is marked Submitted **before** sending, and the code has **no handling for 429**, so it stays Submitted forever. |
| 12:00 | Retry test ([08](evidence/08-zahra-asp-vs-portal.txt)) | Invoice retry returns **409**; batch retry requeues **0**. Support can't recover them. |
| 12:05 | Other customers ([05](evidence/05-db-state-after-load.txt), [23](evidence/screenshots/23-grafana-asp-responses-by-status.png)) | **686 invoices** stuck the same way across 5 sellers, **including Harbour View (165)**. This is why I raised it to P1. |
| 12:10 | Would a connector resend help? | No. The numbers already exist as Submitted, so a resend gets AE-BR-09. Because the ASP never received the 32, sending them again from our side won't create duplicates. |

### Ticket 5 — Sidr Tree Café: date format rejection

| Time | Check | Finding |
|---|---|---|
| 12:15 | Opened the file | Dates are stored as **text** (`'13/11/2026'`) in both the issue date and the due date columns. Payment by cash, no IBAN needed. |
| 12:20 | Replay ([12](evidence/12-sidr-ae-br-04-and-fix.txt), [11](evidence/screenshots/11-sidr-original-batch-AE-BR-04.png)) | 4 of 4 rejected; **16 × AE-BR-04 and no other error**. |
| 12:30 | `sheet.go:169-186` vs `docs/template-field-guide.md` | Only `YYYY-MM-DD` text or real Excel dates are accepted, exactly as documented. |
| 12:40 | Corrected copy, dates only ([file](evidence/files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx)) | **4 of 4 Accepted** with ASP references ([13](evidence/screenshots/13-sidr-corrected-file-all-accepted.png)). |

---

## 6. Root Cause Analysis

| # | Root cause | Where in the code | Status | Confidence | Still open |
|---|---|---|---|---|---|
| 1 | The import takes longer than the portal's 60 s timeout, but continues in the background. Retries create competing imports, and the duplicate check counts *Parsed* rows from those competing imports. | `route.ts:6`, `importer.go:38`, `validate.go:166`, `importer.go:87` + `store.go:298-307`, `UploadForm.tsx:8` | **Confirmed** (reproduced 4 times) | High | Imran's real end state depends on his timing. I'd confirm it with query 1 in [queries.sql](evidence/queries.sql) before sending the final reply. |
| 2 | The API keeps every uploaded file in memory and never frees it, so the kernel kills it at 128 MiB. Restarts lose the in-memory queue and leave unfinished imports. | `sources.go:31-36`, `importer.go:95`, `docker-compose.yml:60-61`, `submit.go:65`, `main.go:56-57` | **Confirmed** (kernel log, metrics, controlled test) | High | Exact numbers for production. Whether large files also add memory pressure (a heap profile would show this). |
| 3 | The total including VAT (IBT-112) is calculated from unrounded quantity × price instead of rounded total excluding VAT + rounded VAT. | `pint.go:171`, `pint.go:184-185` | **Confirmed** (live system + unit test) | Very high | How many other sellers are affected (query 4 across all sellers). |
| 4 | HTTP 429 from the ASP is not handled; invoices are left "Submitted" with no retry. | `submit.go:114`, `submit.go:133-155`, `httpapi.go:270` | **Confirmed** (ASP list, both logs and the DB agree: 32 = 32 = 32) | Very high | The real ASP's limits (the mock uses 8 + 2/s). Confirm with the ASP that 429'd documents are not stored. |
| 5 | Dates entered as DD/MM/YYYY text; the portal accepts only ISO dates by design. | `sheet.go:169-186`, `validate.go:113-119` | **Confirmed — not a defect** | Very high | None. The error message and template could be clearer (product suggestion). |

---

## 7. Resolution / Escalation Actions

| # | Action | Who | Status |
|---|---|---|---|
| 1 | Reply with the per-invoice delivery list; ask customer not to re-upload; escalate defect to L3 | L1 → L3 | Customer reply drafted; escalation raised |
| 2 | Page engineering on-call; advise "Retry stuck invoices" for Validated; request a memory fix and a data repair for stuck imports | L1 → L3 (P1) | Escalated; workaround partial |
| 3 | Written explanation for the auditor; escalate with a tested patch | L1 → L3 | Escalated; waiting for deployment |
| 4 | Ask for a data repair (Submitted → Failed), then a paced retry by support; code fix for 429 | L1 → L3 (P1) | Escalated; waiting for data repair |
| 5 | Send the corrected file and how-to; product suggestion for clearer error and template | L1 only | Workaround verified; not escalated |

### Escalation notes

<details>
<summary><b>Ticket 1 — Falcon (P2 defect)</b></summary>

```markdown
### Escalation: Large uploads time out at the portal (504) but keep processing; retries race on AE-BR-09

**Priority:** P2 — month-end customers with large files cannot upload through the portal; retries create
competing imports; if the api restarts mid-import, invoices stay Parsed and block re-upload.
**Customer / seller:** Falcon Builders Supply LLC, seller_id 2 (any seller with large files)
**Reported by / at:** Imran Al Hashmi, email, Mon 7 Dec 09:05 GST
**Affected:** 3 imports of falcon-builders-nov-2026.xlsx, FBS-2611-001..008 (all 8 Accepted once in the lab)

**Symptoms (customer view):** "Processing your file…" for 60 s, then "504 Gateway Timeout. Please try again."
Batches show the same numbers as Accepted and as Rejected AE-BR-09 "already exists … status 'Parsed'".

**Evidence:** evidence/09-falcon-portal-uploads.txt
- web: {"msg":"proxy","status":504,"durationMs":60006,"error":"TimeoutError…"}
- api, same request: {"msg":"http request","path":"/v1/imports","status":201,"duration_ms":121241}
- import durations 121210 / 121208 / 121259 ms for 600 rows; parsing only 85 ms
- 1,831 participant lookups for 3 uploads (one per row); file has 5 distinct buyers

**Steps to reproduce:** make reset → upload samples/falcon-builders-nov-2026.xlsx for Falcon at
http://localhost:3000 three times, ~65 s apart → compare batches (query 1, evidence/queries.sql)

**Ruled out:** bad file (direct API upload gives 8/8 Accepted); size limit; duplicates at the ASP (1 per number)

**Suspected cause (high):** route.ts:6 (60 s timeout); validate.go:166 (lookup per row, no cache);
importer.go:38 (no link to request, no idempotency); store.go:298-307 + importer.go:87 (Parsed rows count as existing);
UploadForm.tsx:8 ("Please try again")

**Workaround in place:** yes — upload once and wait for "Completed" in Batches; support can watch large uploads

**Ask:** (1) cache participant lookups per import; (2) async upload or matching timeouts; (3) block an identical file
while one is processing; (4) AE-BR-09 should ignore Parsed rows of unfinished imports; (5) change the 504 message.
Owner and target release by Tue 8 Dec 12:00 please.
**Next customer update due:** when a fix date is agreed (latest Wed 9 Dec 12:00)
```
</details>

<details>
<summary><b>Ticket 2 — API out-of-memory restarts (P1 page)</b></summary>

```markdown
### Escalation: P1 — api killed repeatedly for out-of-memory (unbounded SourceCache); 502s, stuck imports, stuck invoices

**Priority:** P1 — api restarting (3 in 15 min), portal 502s for several customers, invoices not reaching the ASP;
Harbour View go-live Wed 9 Dec.
**Customer / seller:** multiple — in the lab: Harbour View (3), Date Palm (1), Palm Coast (7), Zayed Port (8); Falcon at risk
**Reported by / at:** Grafana alert 09:42 GST; Meera Pillai (CSM) 09:50
**Affected:** lab: 15 imports stuck "Processing", 48 invoices Parsed, 30 Validated

**Symptoms (customer view):** intermittent "502 Bad Gateway", mostly on upload; invoices sitting in "Validated"

**Evidence:** evidence/03, 04, 05, 10, 11
- docker events: 19:41:38Z oom → die exitCode=137 → start; 19:42:06Z the same
- dmesg: "Memory cgroup out of memory: Killed process 2601 (api) … anon-rss:129764kB" (limit 128 MiB)
- heap stays ~90 MiB after load (RSS 109 MiB); goroutines back to normal
- 25 small uploads → RSS 55 → 84 MiB, no release when idle
- "Invoicely API 5xx responses" alert stayed Normal throughout

**Steps to reproduce:** make reset && make load → watch restarts and dmesg

**Ruled out:** goroutine leak; database or ASP down; bad files

**Suspected cause (high):** sources.go:31-36 + importer.go:95 (every file kept forever); docker-compose.yml:60-61 (128 MiB);
submit.go:65 + main.go:56-57 (queue in memory, nothing re-queued after restart); importer.go:87-114 (unfinished imports)

**Workaround in place:** partial — "Retry stuck invoices" recovers Validated; Parsed returns 409

**Ask (by 11:00 GST):** (1) immediate mitigation: raise the memory limit and/or limit the cache; (2) re-queue Validated/Failed
on start-up; data fix to mark stale "Processing" imports Failed and their Parsed invoices Rejected (list via query 2);
(3) input for the Harbour View go-live decision by 12:30.
**Next update due:** 10:30 GST to CSM, then every 30–60 min
```
</details>

<details>
<summary><b>Ticket 3 — Al Sabah BR-CO-15 (P2 defect)</b></summary>

```markdown
### Escalation: BR-CO-15 rejections — IBT-112 calculated from unrounded qty × price (pint.go:171)

**Priority:** P2 — part of a customer's invoices rejected; affects any line with a half-fils product;
external auditor reviewing November VAT.
**Customer / seller:** Al Sabah Fuel & Lubricants LLC, seller_id 4 (possibly all per-litre sellers)
**Reported by / at:** Mariam Haddad, email, Mon 7 Dec 10:15 GST
**Affected:** ASF-2611-0042, 0044, 0046 (rejected by ASP); 0041, 0043, 0045 accepted

**Evidence:** evidence/06 and 13
- 0042: 14307.08 + 715.35 = 15022.43, sent 15022.42
- 0044: 11254.84 + 562.75 = 11817.59, sent 11817.57
- 0046: 5343.80 + 267.20 = 5611.00, sent 5610.99
- ASP: 422 {"rule":"BR-CO-15","message":"… Got 11817.57, expected 11817.59."}
- Unit test with the customer's lines: current code fails 3; patched code passes 6/6

**Steps to reproduce:** make replay CUSTOMER=al-sabah → 3 Accepted / 3 Rejected BR-CO-15

**Ruled out:** customer rounding (correct); AE-BR-08 (passes); VAT category or rate

**Suspected cause (very high):** pint.go:171 and :184-185. Patch and test: evidence/proposed-fixes/

**Workaround in place:** none safe — the customer's figures are correct and should not be changed

**Ask:** review and merge the patch with the test; deploy by Tue 8 Dec 12:00 if possible; run query 4 across all sellers
to find other affected customers. Tell me when it's live so I can arrange the re-upload.
**Next customer update due:** Tue 8 Dec 12:00 GST
```
</details>

<details>
<summary><b>Ticket 4 — Zahra 429 handling (P1, linked to ticket 2)</b></summary>

```markdown
### Escalation: HTTP 429 from the ASP not handled — invoices left "Submitted", never delivered, not retryable

**Priority:** P1 (linked to ticket 2) — 32 of 40 Zahra invoices not delivered; 686 invoices in the same state across
5 sellers in the peak, including Harbour View (165). No error and no alert.
**Customer / seller:** Zahra Medical Supplies FZE (seller_id 5) via Skyline ERP; also sellers 1, 3, 7, 8
**Reported by / at:** Kevin Mensah (Skyline ERP), email, Mon 7 Dec 11:30 GST
**Affected:** ZMS-1207-009..040 Submitted with no ASP response; 001..008 Accepted

**Evidence:** evidence/07 and 08
- asp-mock ×32: {"level":"WARN","msg":"rate limit exceeded","sender":"0235:1006453719","retry_after_s":1}
- api ×32: {"level":"INFO","msg":"asp response","status_code":429}
- ASP GET /v1/documents?sender=0235:1006453719 → 8 documents only
- invoice retry → 409; batch retry → requeued 0

**Steps to reproduce:** make reset; make replay CUSTOMER=zahra → Accepted 8, Submitted 32

**Ruled out:** connector problem (got 201); Peppol registration; duplicates at the ASP

**Suspected cause (very high):** submit.go:133-155 (no 429 case); submit.go:114 (Submitted set before sending);
httpapi.go:270 (Submitted cannot be retried); no pacing per sender

**Workaround in place:** no — support cannot retry Submitted. Customer told not to resend.

**Ask:** (1) data repair today: Submitted with no ASP response older than 5 min → Failed, so support can retry,
paced to ≤ 8 per sender then 2/s; (2) code fix: honour Retry-After, back off, never leave Submitted without an answer,
log 429 as WARN; (3) alert on 429s and on Submitted > 5 min. Data repair by 13:00 GST please.
**Next customer update due:** 12:45 GST
```
</details>

### Workarounds and prevention

| # | Workaround now | Prevention |
|---|---|---|
| 1 | Upload large files once; wait for "Completed" in Batches; don't retry after a 504 | Cache buyer lookups per import; async upload; block identical files while processing; fix the AE-BR-09 check; clearer 504 message; alert when import time nears 60 s |
| 2 | "Retry stuck invoices" for Validated; no re-uploads; engineering can raise the memory limit | Limit or remove the in-memory file cache; durable queue with re-pick on start-up; clean up stale imports; alerts on memory, stuck invoices and web 502s; fix cAdvisor |
| 3 | None on the customer side. Re-upload the 3 invoices with the same numbers after the fix. | Merge the patch and test; check BR-CO-10/14/15 in the portal before sending; use decimal arithmetic for money; add 3-decimal prices to release tests |
| 4 | Don't resend from the connector; after the data repair, support retries in small paced groups | Handle 429 with Retry-After and backoff; pace per sender; daily reconciliation against the ASP document list; allow retry of old Submitted invoices |
| 5 | Corrected file; ISO dates or a `yyyy-mm-dd` cell format | Date-formatted template columns; a clearer AE-BR-04 message with an example; optional per-seller date-format setting |

---

## 8. Customer Communication

All messages are drafts on the exercise clock. "_[Your name]_" is where I would sign.

### Ticket 1 — Falcon Builders

**Acknowledgement — 09:15**

> Subject: RE: URGENT - monthly invoice upload stuck on "Processing"
>
> Dear Imran,
>
> Thank you for your email. I understand your November file stayed on "Processing" three times, you are now seeing "already exists" messages, and you need to know what has been sent before your month-end close. I'm treating this as a priority this morning.
>
> I'm checking each of today's uploads, invoice by invoice, against what our delivery partner (the ASP, which sends invoices to your customers over the Peppol network) has actually received.
>
> Please **don't upload the file again** for now. The "already exists" message means our system blocked a second copy of an invoice number, so nothing is lost by waiting.
>
> I'll email you by **11:00 today** with a clear list and the next steps. If you'd still like a call after that, let me know a good time.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support

**Resolution reply — 11:00** _(invoice list and ASP references come from my lab reproduction. On a real shift I'd fill them from the customer's own imports with query 1 in [queries.sql](evidence/queries.sql).)_

> Subject: RE: URGENT - monthly invoice upload stuck on "Processing" — all 8 November invoices delivered
>
> Dear Imran,
>
> Thank you for waiting. Here are the answers to your two questions.
>
> **1. Which invoices have been sent?** All eight, each **exactly once**:
>
> | Invoice | Buyer | Sent from | ASP reference |
> |---|---|---|---|
> | FBS-2611-001 | Crescent Contracting LLC | 1st upload | a557369e-d99a-41ec-b5d0-d254fc6463e6 |
> | FBS-2611-002 | Northstar Engineering Consultants LLC | 1st upload | 024d6e79-9649-4ba9-bf44-7bae9140bad5 |
> | FBS-2611-003 | Coral Reef Resorts LLC | 1st upload | e4cbf946-46e4-414a-92e1-88b458bb0a98 |
> | FBS-2611-004 | Bluewater Facilities Management LLC | 1st upload | 4a947642-d1c2-4440-ba87-276a35349b1a |
> | FBS-2611-005 | Crescent Contracting LLC | 3rd upload | 86f90a59-ea4c-4c48-87bd-383025ce637c |
> | FBS-2611-006 | Gulf Horizon Transport LLC | 3rd upload | fef074b4-b002-468c-bb04-ae4eaf80492e |
> | FBS-2611-007 | Northstar Engineering Consultants LLC | 3rd upload | 0eccce6f-f339-4c68-813c-43a54ceaf721 |
> | FBS-2611-008 | Coral Reef Resorts LLC | 3rd upload | 51bcd014-cdd3-4d74-a133-8d2059a77548 |
>
> **2. What should you do now?** Nothing more for November, and please don't upload the file again. The "already exists" lines are extra copies that our system correctly refused to send twice. No duplicates reached your customers.
>
> **What happened:** your file was fine. Because it's a large month (600 lines), our system needs about two minutes to check it, but the upload screen only waits one minute before showing an error. The file kept processing in the background, so each retry started another copy. That's an issue on our side, and I'm sorry for the stress it caused.
>
> **Next steps:** I've reported this to our engineering team. Until it's fixed, for large files: upload once, then wait in **Batches** until the batch shows "Completed" (about 2 minutes). You're also welcome to send me the file, and I'll watch it go through with you.
>
> Could you confirm this matches your records? If anything doesn't, reply here and I'll check straight away.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support

### Ticket 2 — CSM and internal

**Acknowledgement to Meera / #cs-escalations — 09:55**

> Hi Meera, thanks for forwarding. I'm taking ownership of this.
>
> It looks like the same issue. The API restarted three times between about 09:27 and 09:42. While it restarts, the portal can't reach it, which causes the "502 Bad Gateway". Invoices waiting to be sent at that moment can be left in "Validated".
>
> I've opened it as **P1** and I'm bringing in engineering on-call. For your customers right now: if an invoice has been "Validated" for more than 15 minutes, open the batch and press **"Retry stuck invoices"**. Please ask them **not to re-upload whole files**, because that creates extra copies.
>
> On Harbour View's go-live: I don't have a reliable answer yet. I'll give you one with a recommendation **before 13:00**, ahead of your call. Next update by **10:30**, then every 30–60 minutes.
>
> _[Your name]_, Support

**Update to Meera — 12:30 (go-live advice)**

> Hi Meera, here's where we are before your call.
>
> **The restarts:** the API keeps a copy of every uploaded file in memory and never releases it. In the busy morning it runs out of memory and is restarted automatically. Engineering is working on a short-term fix (more memory) and a proper one (releasing files after processing). "Retry stuck invoices" recovers anything in "Validated". Engineering will repair a small number of batches that were cut off mid-upload.
>
> **A second issue that affects Harbour View:** when a customer sends many invoices at once, our delivery partner asks us to slow down, and our system currently doesn't handle that. Those invoices stay "Submitted" and are not delivered. Harbour View's pilot traffic this morning has **165 invoices** in that state. They aren't lost and can be sent safely once fixed. This is also with engineering as P1.
>
> **My recommendation:** don't confirm Wednesday unconditionally today. Suggested wording for the GM: *"During the pilot we found two issues that only appear at peak volume. Both are being fixed, and we'll test with your own volumes before go-live. I'll confirm Wednesday by Tuesday 4 pm."*
>
> Next update by **13:30**.
>
> _[Your name]_

### Ticket 3 — Al Sabah Fuel

**Acknowledgement — 10:30**

> Subject: RE: Invoices rejected with BR-CO-15 – November fuel invoices
>
> Dear Ms Haddad,
>
> Thank you for your clear message and the file. I understand some November fuel invoices were rejected under rule BR-CO-15, while others prepared the same way were accepted, and that your auditor needs a written explanation.
>
> BR-CO-15 checks that the total including VAT equals the total excluding VAT plus the VAT. I'm now comparing your figures with the totals our system calculated and sent.
>
> Please **don't change your figures or re-upload** for now. Rejected invoices were not delivered, and their numbers can be reused, so nothing is lost by waiting.
>
> I'll send a written explanation, suitable for your auditor, by **14:00 today**.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support

**Written explanation — 14:00** _(an update, not a resolution: the fix is still with engineering)_

> Subject: RE: Invoices rejected with BR-CO-15 – explanation for your auditor
>
> Dear Ms Haddad,
>
> Thank you for your patience. You're welcome to share this email with your auditor.
>
> **1. Why were these invoices rejected?** Three invoices were rejected: **ASF-2611-0042, 0044 and 0046**. The cause is a **rounding error in our system, not in your figures.** Our system calculated the total including VAT from the unrounded price per litre, which gave a total 1–2 fils lower than the correct sum:
>
> | Invoice | Excl. VAT | VAT | Correct total | Total our system sent |
> |---|---|---|---|---|
> | ASF-2611-0042 | 14,307.08 | 715.35 | **15,022.43** | 15,022.42 |
> | ASF-2611-0044 | 11,254.84 | 562.75 | **11,817.59** | 11,817.57 |
> | ASF-2611-0046 | 5,343.80 | 267.20 | **5,611.00** | 5,610.99 |
>
> Your other three invoices have no half-fils amounts in their lines, so both calculations agree and they were accepted.
>
> **2. Do you need to correct anything?** **No.** Your quantities, prices and line amounts are correct and correctly rounded.
>
> **3. How and when can they be issued?** The three invoices were **not delivered** to your customers, and the figures in your own records are correct. Our engineering team has a proposed fix, which we've tested with your exact invoices. Once it's released, you can upload the same three invoices again with the same numbers, or I can do it with you. I'll update you on the release by **Tuesday 8 December, 12:00**.
>
> I'm sorry for the extra work during your audit. If your auditor needs anything else, please let me know.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support

### Ticket 4 — Skyline ERP / Zahra Medical

**Acknowledgement — 11:45**

> Subject: RE: Zahra Medical - invoices "Submitted" but buyer not receiving them
>
> Hi Kevin,
>
> Thanks for the detailed report, and for holding off on resending. That was the right call.
>
> Your connector did its part: the 201 means our portal received and checked the file. Sending each invoice to our delivery partner (the ASP) happens after that, on our side, and that's where I'm looking now. I'm comparing what we sent with what the ASP received.
>
> Please **keep holding the resend**. I've linked this to an incident we're already handling with engineering. Next update by **12:45 today**.
>
> Best regards,
> _[Your name]_, Invoicely Lite Support

**Update — 12:45** _(not a resolution: the 32 invoices are waiting on the engineering data repair)_

> Hi Kevin,
>
> Here's what we found.
>
> **1. Is Invoicely losing invoices?** Not at random. Our system sent all 40 invoices to the ASP at once. The ASP accepts 8 at a time from one sender and asks for the rest to be sent more slowly. **Our system didn't handle that reply**: it left the other 32 marked "Submitted" without sending them again. That's a defect on our side, not in your connector.
>
> - **Delivered (8):** ZMS-1207-001 to 007 to Emirates Palm Hospital, and ZMS-1207-008 to Coral Reef Resorts.
> - **Not delivered (32):** ZMS-1207-009 to 040 (28 for the hospital, 4 for Coral Reef). The ASP never received them, so there's no risk of duplicates when they're sent.
>
> **2. Should you resend?** **No, please don't.** The numbers already exist in our portal, so a resend would be refused as "already exists". Our engineering team is preparing these invoices so we can send them again from our side, at a pace the ASP accepts. I'll confirm each one with its ASP reference.
>
> Next update by **15:00 today**. Until the fix is live, please let me know before sending any batch of more than 8 invoices.
>
> Best regards,
> _[Your name]_, Invoicely Lite Support

### Ticket 5 — Sidr Tree Café

**Acknowledgement — 12:25**

> Subject: RE: your system is broken - all my invoices rejected
>
> Dear Ms Al Mazrouei,
>
> Thank you for getting in touch, and I'm sorry this is holding up your invoices. You're right that 13/11/2026 is a correct date. The issue is only in how it's written in the file.
>
> Our system needs dates written as year-month-day, like **2026-11-13**. A date like 05/11/2026 means 5 November in the UAE but 11 May in some other countries, and on a tax invoice we must never guess.
>
> I'm checking the rest of your file now and will send you a corrected copy by **14:00 today**.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support

**Resolution reply — 14:00**

> Subject: RE: your system is broken - all my invoices rejected — corrected file attached
>
> Dear Ms Al Mazrouei,
>
> I've checked your whole file, and **only the dates need to change**. Amounts, VAT and customer details are all correct.
>
> The dates were typed as text (13/11/2026). Our system needs **2026-11-13**, in both the **invoice date** and the **payment due date** columns.
>
> I've attached your file with **only the dates changed**, and I tested it: all four invoices (STC-118 to STC-121) pass. Please check the dates look right, then upload it as usual. They weren't sent before, so there's no risk of duplicates.
>
> **For next time**, either type dates as 2026-11-13, or select the two date columns → right-click → **Format Cells** → **Custom** → type `yyyy-mm-dd` → OK.
>
> After uploading, open **Batches**. All four invoices should show **Accepted** with an ASP reference. I've also passed your feedback to our product team so the message and template are clearer. If anything doesn't go through, just reply here.
>
> Kind regards,
> _[Your name]_, Invoicely Lite Support
>
> _Attachment: [sidr-cafe-nov-2026-CORRECTED-dates.xlsx](evidence/files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx)_

---

## 9. Evidence Index

A full description of every file is in [evidence/README.md](evidence/README.md). The main items:

**Logs, queries and metrics**

| File | What it shows | Ticket |
|---|---|---|
| [00-make-up.log](evidence/00-make-up.log), [00b-environment.txt](evidence/00b-environment.txt) | Stack start-up, versions, environment limitations | Setup |
| [01-baseline-date-palm.txt](evidence/01-baseline-date-palm.txt) | Normal import: 12 rows in 2.5 s, all Accepted | Baseline |
| [02-make-load.log](evidence/02-make-load.log) | Replay of the morning: Falcon 121 s, Zahra 32 Submitted, Al Sabah 3 Rejected, Sidr 4 Rejected, 37 peak uploads failed | All |
| [03-api-oom-docker.txt](evidence/03-api-oom-docker.txt) | Docker events, kernel out-of-memory lines, API logs around the kills, alert state | 2 |
| [04-api-memory-prometheus.txt](evidence/04-api-memory-prometheus.txt) | API memory, uptime and queue every 15 s | 2 |
| [05-db-state-after-load.txt](evidence/05-db-state-after-load.txt) | Stuck imports and invoice status per seller (Harbour View included) | 2, 4 |
| [06-al-sabah-br-co-15-db.txt](evidence/06-al-sabah-br-co-15-db.txt) | Totals sent per invoice, line details, ASP rejection logs | 3 |
| [07-zahra-429-logs.txt](evidence/07-zahra-429-logs.txt) | 32 rate-limit lines in the ASP log and 32 matching API lines | 4 |
| [08-zahra-asp-vs-portal.txt](evidence/08-zahra-asp-vs-portal.txt) | ASP received 8 of 40; Retry returns 409 / requeues 0 | 4 |
| [09-falcon-portal-uploads.txt](evidence/09-falcon-portal-uploads.txt) | 3 portal uploads: 504 at 60 s vs 201 at 121 s; per-invoice outcome; lookup counts | 1 |
| [10-memory-retention-experiment.txt](evidence/10-memory-retention-experiment.txt) | 25 uploads: memory grows and is never released | 2 |
| [11-orphaned-invoices-retry.txt](evidence/11-orphaned-invoices-retry.txt) | Retry recovers Validated, not Parsed | 1, 2 |
| [12-sidr-ae-br-04-and-fix.txt](evidence/12-sidr-ae-br-04-and-fix.txt) | 16 × AE-BR-04 only; corrected file 4/4 Accepted | 5 |
| [13-al-sabah-unit-test-before-after.txt](evidence/13-al-sabah-unit-test-before-after.txt) | Unit test: current code fails 3, patched code passes 6 | 3 |
| [queries.sql](evidence/queries.sql) | Reusable SQL, LogQL and PromQL used in the investigation | All |
| [proposed-fixes/](evidence/proposed-fixes/) | Proposed patch and test (not applied to the repo) | 3 |
| [files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx](evidence/files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx) | Sidr's file with only the dates corrected | 5 |

**Screenshots**

| Screenshot | Ticket |
|---|---|
| [15 – customer view "Processing…"](evidence/screenshots/15-falcon-customer-view-processing-30s.png), [16 – 504 "Please try again"](evidence/screenshots/16-falcon-customer-view-504-error.png) | 1 |
| [02 – upload 1](evidence/screenshots/02-falcon-upload1-batch.png), [03 – AE-BR-09 'Parsed'](evidence/screenshots/03-falcon-upload1-FBS-2611-005-AE-BR-09-Parsed.png), [04 – upload 2](evidence/screenshots/04-falcon-upload2-batch-all-rejected.png), [05 – upload 3](evidence/screenshots/05-falcon-upload3-batch.png) | 1 |
| [01 – batch list after load](evidence/screenshots/01-portal-batches-after-load.png), [06 – Harbour View batch stuck](evidence/screenshots/06-harbour-view-batch-stuck-processing.png) | 2 |
| [20 – Grafana overview](evidence/screenshots/20-grafana-overview-dashboard.png), [21 – restarts](evidence/screenshots/21-grafana-api-restarts-stat.png), [22 – heap](evidence/screenshots/22-grafana-api-go-heap.png), [29 – alert rules](evidence/screenshots/29-grafana-alert-rules.png) | 2 |
| [07 – Al Sabah batch](evidence/screenshots/07-al-sabah-batch.png), [08 – ASF-2611-0044 BR-CO-15](evidence/screenshots/08-al-sabah-ASF-2611-0044-BR-CO-15.png) | 3 |
| [09 – Zahra batch](evidence/screenshots/09-zahra-batch-32-submitted-no-asp-ref.png), [10 – stuck invoice](evidence/screenshots/10-zahra-ZMS-1207-010-stuck-submitted.png), [23 – ASP responses (429)](evidence/screenshots/23-grafana-asp-responses-by-status.png), [24 – ASP side](evidence/screenshots/24-grafana-asp-documents-asp-side.png), [28 – submissions](evidence/screenshots/28-grafana-submissions-by-outcome.png) | 4 |
| [11 – Sidr batch](evidence/screenshots/11-sidr-original-batch-AE-BR-04.png), [12 – errors](evidence/screenshots/12-sidr-STC-118-errors.png), [13 – corrected file accepted](evidence/screenshots/13-sidr-corrected-file-all-accepted.png) | 5 |
| [14 – baseline](evidence/screenshots/14-baseline-date-palm-batch.png), [25 – import time](evidence/screenshots/25-grafana-import-processing-time.png), [26 – lookups](evidence/screenshots/26-grafana-participant-lookups.png), [27 – validation failures](evidence/screenshots/27-grafana-validation-failures-by-rule.png) | Baseline / 1 / 5 |

---

## 10. What I Learned

- **UAE e-invoicing basics.** How an invoice moves from the portal to the ASP and over Peppol, what a participant lookup is, and what the BR-CO checks on totals mean (IBT-109, IBT-110, IBT-112). I learned these from `docs/architecture.md`, the template field guide and the ASP mock's validation code. Next, I'd like to read the official PINT AE specification and the FTA's guidance on VAT rounding.
- **Rounding money.** Rounding a sum is not the same as summing rounded values, and floating-point numbers can round half-values the "wrong" way. Money should be handled as decimals or whole fils.
- **Out-of-memory restarts.** Exit code 137, the `oom` event in Docker, the kernel's "Memory cgroup out of memory" line, and the difference between heap and resident memory. Next: Go heap profiling (`pprof`) to point at the exact allocation.
- **Rate limits.** How a burst-then-refill limit works, what `Retry-After` means, and why a client should treat any unexpected reply as a failure instead of ignoring it.
- **Logs and metrics.** Filtering Loki logs, querying Loki through Grafana, and PromQL functions such as `changes()`, `increase()` and `histogram_quantile()`. Also how an alert can miss an outage completely: the 5xx alert stayed quiet because a killed process can't count its own failed requests.
- **Timeouts across layers.** When the front end gives up before the back end finishes, the user sees "failed" for something that actually worked. This is why idempotent uploads and background jobs matter.

## 11. What I Would Do Differently

- **Check the ASP side first** for any "not received" complaint. `GET /v1/documents?sender=` answered the Zahra question in one call.
- **Look at all customers, not just the one who wrote in.** The Harbour View exposure only showed up because the status query covered every seller. I'd make that a standard triage step.
- **Trust the system over my own calculation.** My first BR-CO-15 estimate missed one invoice. I'd always confirm against the live system before writing to a customer.
- **Be careful with tooling.** Heavy dashboard screenshots ran Grafana out of memory in the lab. In production I'd avoid adding load during an incident.
- **Set up evidence capture from the start:** saved queries, UTC timestamps and one file per finding, so evidence is easier to trace back.

## 12. AI Assistance Disclosure

I used **Claude Code** (Anthropic, Claude Opus 5.5 model) in VS Code, with access to the terminal on my machine.

**What Claude Code did:**

- Read the repository, documentation and tickets.
- Set up the environment: used Docker inside WSL, and installed Playwright and openpyxl.
- Ran the lab commands (`make up`, `make reset`, `make load`) and the targeted reproductions.
- Wrote and ran small helper scripts for SQL queries, Prometheus and Loki queries, and screenshots.
- Built and ran the BR-CO-15 unit test in a scratch copy of the API.
- Drafted the analysis, priorities, customer replies, escalation notes and this document.

**What I did:** _[Describe your own part, for example: directed the work, reviewed each finding against the evidence files and screenshots, checked the code references, and edited the replies and priorities. Only list what you actually did.]_

**How the output was checked:**

- Every factual claim in this document is backed by saved output in `evidence/`: command results, SQL output, log lines, metrics and screenshots from the running system.
- Code references were checked against the source with line numbers.
- Where the AI's own calculation disagreed with the system (BR-CO-15: 2 predicted rejections vs 3 actual), the system's result was used and the difference is recorded above.
- No application source code or database seed data in the repository was changed.

---

### Time Log (real time)

| Date | From–to (IST) | What I worked on |
|---|---|---|
| _[date]_ | _[hh:mm–hh:mm]_ | Read the assignment, docs, tickets and source code |
| _[date]_ | _[hh:mm–hh:mm]_ | Environment setup, baseline upload, `make load` replay |
| _[date]_ | _[hh:mm–hh:mm]_ | Investigation of tickets 2 and 4 (memory, 429 handling) |
| _[date]_ | _[hh:mm–hh:mm]_ | Investigation of tickets 1, 3 and 5; screenshots |
| _[date]_ | _[hh:mm–hh:mm]_ | Writing and reviewing this submission |
