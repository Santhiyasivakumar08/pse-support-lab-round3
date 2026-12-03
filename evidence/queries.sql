-- Support queries used during the investigation (run with `make psql`).
-- Read-only. Output of each is saved in the numbered evidence files.

-- 1. Which invoice numbers of a seller have actually reached the ASP, across ALL uploads?
--    (Falcon: seller_id = 2. Answers "which of our November invoices have been sent?")
SELECT v.invoice_number,
       string_agg(v.status || CASE WHEN v.asp_message_id <> '' THEN ' [' || v.asp_message_id || ']' ELSE '' END,
                  ' | ' ORDER BY i.created_at)                    AS status_per_upload_oldest_first,
       count(*) FILTER (WHERE v.status = 'Accepted')               AS times_accepted
FROM invoices v JOIN imports i ON i.id = v.import_id
WHERE v.seller_id = 2 AND v.invoice_number LIKE 'FBS-2611-%'
GROUP BY 1 ORDER BY 1;

-- 2. Imports that never finished (API killed mid-import) and their orphaned invoices.
SELECT i.id, s.name, i.filename, i.created_at, i.invoice_count,
       count(v.*) FILTER (WHERE v.status = 'Parsed')    AS parsed,
       count(v.*) FILTER (WHERE v.status = 'Validated') AS validated
FROM imports i JOIN sellers s ON s.id = i.seller_id LEFT JOIN invoices v ON v.import_id = i.id
WHERE i.status = 'Processing' AND i.created_at < now() - interval '10 minutes'
GROUP BY i.id, s.name ORDER BY i.created_at;

-- 3. Invoices "Submitted" with no ASP answer stored (silently dropped HTTP 429), by seller.
SELECT s.name, count(*) AS stuck_submitted, min(v.updated_at) AS oldest
FROM invoices v JOIN sellers s ON s.id = v.seller_id
WHERE v.status = 'Submitted' AND v.asp_response IS NULL AND v.updated_at < now() - interval '2 minutes'
GROUP BY 1 ORDER BY 2 DESC;

-- 4. BR-CO-15 check on what the portal sent (IBT-112 vs IBT-109 + IBT-110).
SELECT v.invoice_number, v.status,
       (v.payload->'totals'->>'taxExclusiveAmount')::numeric AS ibt109,
       (v.payload->'totals'->>'taxAmount')::numeric          AS ibt110,
       (v.payload->'totals'->>'taxInclusiveAmount')::numeric AS ibt112,
       (v.payload->'totals'->>'taxInclusiveAmount')::numeric
         - (v.payload->'totals'->>'taxExclusiveAmount')::numeric
         - (v.payload->'totals'->>'taxAmount')::numeric      AS diff
FROM invoices v WHERE v.seller_id = 4 ORDER BY v.created_at DESC, v.invoice_number;

-- 5. Status history of one invoice.
SELECT e.status, e.detail, e.created_at
FROM invoice_events e JOIN invoices v ON v.id = e.invoice_id
WHERE v.invoice_number = 'ZMS-1207-010' ORDER BY e.id;

-- Useful non-SQL checks
--   ASP side:   curl "http://localhost:8090/v1/documents?sender=0235:1006453719"   (what the ASP really received)
--   Loki:       {service="asp-mock"} |= "rate limit exceeded"
--               {service="api"} |= "asp response" |= "\"status_code\":429"
--               {service="web"} |= "proxy" | json | status >= 500
--   Prometheus: changes(process_start_time_seconds{job="api"}[15m])
--               go_memstats_heap_inuse_bytes{job="api"}
--               sum by (code) (increase(invoicely_asp_responses_total[5m]))
--   Docker:     docker events --filter container=invoicely-lite-api-1 ; dmesg | grep -i "killed process"
