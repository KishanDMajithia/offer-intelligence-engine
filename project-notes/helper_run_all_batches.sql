-- helper_run_all_batches.sql (local helper, NOT for GitHub)
-- Repeats the CALLs from sql/04.1 Sections 1-3. Each CALL stops by itself once its process is COMPLETE.
USE digital_offer_analytics;
SET SESSION net_read_timeout = 1200;
SET SESSION net_write_timeout = 1200;
SET SESSION wait_timeout = 28800;
SET SESSION interactive_timeout = 28800;

CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_transaction_batches(7, 10);
CALL run_customer_campaign_batches(250, 30);
CALL run_customer_campaign_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
CALL run_affinity_batches(250, 30);
SELECT process_name, status, batches_completed, last_batch_end, updated_at FROM etl_04_progress ORDER BY process_name;
