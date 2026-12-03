# Evidence index

All evidence was produced by running the lab locally (`make up`, `make reset`, `make load`, plus targeted reproductions) and reading the system directly: the portal, the API, the ASP mock, PostgreSQL, Prometheus, Loki and Docker.

**Clocks.** Evidence timestamps are the **real clock** of my reproduction on 3 Dec 2026, in **UTC**. The portal and Grafana screenshots show the same moments in **GST (UTC+4)**: 19:41 UTC appears as 23:41. The replies in `SUBMISSION.md` use the **exercise clock** (Mon 7 Dec 2026, Asia/Dubai).

**Source code was not modified.** The proposed fix in `proposed-fixes/` was applied and tested only in a scratch copy of `services/api`, outside the repository.

**Test data suffix.** `make load` appends a run tag (`-HIL5`) to invoice numbers. That's why the replayed invoices look like `ASF-2611-0044-HIL5`. The Falcon and Sidr reproductions used the sample files unchanged.

## Text evidence (logs, queries, metrics)

| File | What it shows | Incident |
|---|---|---|
| [00-make-up.log](00-make-up.log) | Stack start-up (`make up`) | setup |
| [00b-environment.txt](00b-environment.txt) | Docker/WSL versions and services, plus environment limitations (cAdvisor; Grafana OOM during screenshots) | setup |
| [01-baseline-date-palm.txt](01-baseline-date-palm.txt) | What "normal" looks like: 12 rows in 2.5 s, all Accepted | baseline |
| [02-make-load.log](02-make-load.log) | Output of `make load`: Falcon 121 s, Zahra 32 Submitted, Al Sabah 3 Rejected, Sidr 4 Rejected, 37 peak uploads failed (EOF, connection refused) | all |
| [03-api-oom-docker.txt](03-api-oom-docker.txt) | `docker inspect`/`events`, kernel OOM-killer lines, api log lines around the kills, Grafana alert state | 2 |
| [04-api-memory-prometheus.txt](04-api-memory-prometheus.txt) | Heap, RSS, up, queue and process start time every 15 s: heap climbs to the 128 MiB limit and never comes back down | 2 |
| [05-db-state-after-load.txt](05-db-state-after-load.txt) | Imports stuck in Processing; Parsed/Validated/Submitted invoices by seller (Harbour View included) | 2, 4 |
| [06-al-sabah-br-co-15-db.txt](06-al-sabah-br-co-15-db.txt) | Payload totals IBT-109/110/112 for each Al Sabah invoice, line detail, and the ASP's rejection logs | 3 |
| [07-zahra-429-logs.txt](07-zahra-429-logs.txt) | 32 × HTTP 429 in the asp-mock log and 32 × `status_code 429` in the api log (logged at INFO) | 4 |
| [08-zahra-asp-vs-portal.txt](08-zahra-asp-vs-portal.txt) | The ASP received only 8 of 40; 32 Submitted with no ASP reference; Retry returns 409 / requeues 0 | 4 |
| [09-falcon-portal-uploads.txt](09-falcon-portal-uploads.txt) | Three uploads through the portal: 504 after 60 s each while the api completed after 121 s; per-invoice outcome; AE-BR-09 against status 'Parsed'; one participant lookup per row | 1 |
| [10-memory-retention-experiment.txt](10-memory-retention-experiment.txt) | Controlled test: 25 small uploads grow RSS from 55 to 84 MiB, and it stays there when idle | 2 |
| [11-orphaned-invoices-retry.txt](11-orphaned-invoices-retry.txt) | Retry recovers Validated invoices but not Parsed ones (409) | 2 |
| [12-sidr-ae-br-04-and-fix.txt](12-sidr-ae-br-04-and-fix.txt) | 16 × AE-BR-04 and nothing else; the corrected file gives 4/4 Accepted | 5 |
| [13-al-sabah-unit-test-before-after.txt](13-al-sabah-unit-test-before-after.txt) | Unit test with the customer's exact lines: current code fails 0042/0044/0046, the proposed patch passes all 6 | 3 |
| [queries.sql](queries.sql) | Reusable support queries (SQL, LogQL, PromQL) | all |
| [files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx](files/sidr-cafe-nov-2026-CORRECTED-dates.xlsx) | Sidr's file with only the 16 date cells converted to YYYY-MM-DD | 5 |
| [proposed-fixes/br-co-15-pint-totals.diff](proposed-fixes/br-co-15-pint-totals.diff) | Proposed patch for `pint.go` (not applied to the repo) | 3 |
| [proposed-fixes/brco15_test.go.txt](proposed-fixes/brco15_test.go.txt) | The unit test used to verify it | 3 |

## Screenshots

| File | What it shows |
|---|---|
| [01-portal-batches-after-load.png](screenshots/01-portal-batches-after-load.png) | Batch list after the replay: imports stuck in Processing |
| [02](screenshots/02-falcon-upload1-batch.png), [04](screenshots/04-falcon-upload2-batch-all-rejected.png), [05](screenshots/05-falcon-upload3-batch.png) | Falcon uploads 1/2/3: 4 Accepted + 4 Rejected; 8 Rejected; 4 Accepted + 4 Rejected (121 s each) |
| [03-falcon-upload1-FBS-2611-005-AE-BR-09-Parsed.png](screenshots/03-falcon-upload1-FBS-2611-005-AE-BR-09-Parsed.png) | FBS-2611-005 rejected because the *later* upload's copy existed with status 'Parsed' |
| [15](screenshots/15-falcon-customer-view-processing-30s.png), [16](screenshots/16-falcon-customer-view-504-error.png) | The customer's view: "Processing your file…", then "504 Gateway Timeout. Please try again." |
| [06-harbour-view-batch-stuck-processing.png](screenshots/06-harbour-view-batch-stuck-processing.png) | Harbour View batch left in Processing with Parsed invoices after an OOM kill |
| [07](screenshots/07-al-sabah-batch.png), [08](screenshots/08-al-sabah-ASF-2611-0044-BR-CO-15.png) | Al Sabah batch, and invoice 0044 with BR-CO-15 "Got 11817.57, expected 11817.59" |
| [09](screenshots/09-zahra-batch-32-submitted-no-asp-ref.png), [10](screenshots/10-zahra-ZMS-1207-010-stuck-submitted.png) | Zahra: 32 Submitted with no ASP reference; history ends at "Sent to ASP"; no Retry button |
| [11](screenshots/11-sidr-original-batch-AE-BR-04.png), [12](screenshots/12-sidr-STC-118-errors.png), [13](screenshots/13-sidr-corrected-file-all-accepted.png) | Sidr: AE-BR-04 on every row; the corrected file gives 4/4 Accepted |
| [14-baseline-date-palm-batch.png](screenshots/14-baseline-date-palm-batch.png) | Baseline clean import |
| [20-grafana-overview-dashboard.png](screenshots/20-grafana-overview-dashboard.png) | Full dashboard, 23:36–23:58 GST: 3 restarts, 429 spike, heap saw-tooth, 2-minute imports |
| [21](screenshots/21-grafana-api-restarts-stat.png)–[28](screenshots/28-grafana-submissions-by-outcome.png) | Single panels: restarts, Go heap, ASP responses by status (429s), ASP-side documents, import time, participant lookups, validation failures, submissions |
| [29-grafana-alert-rules.png](screenshots/29-grafana-alert-rules.png) | "Invoicely API restarted" firing; "Invoicely API 5xx responses" stays Normal |
