
-- = Verify the batch audit

SELECT
  batch_id,
  status,
  started_at,
  ended_at,
  source_record_count,
  appended_record_count,
  quarantined_record_count,
  message
FROM `vd-learns-hackathon.control_vd_learns.ingestion_batch_audit`
WHERE batch_id = 'DAY0_BASELINE';

-- = Verify the entity audit

SELECT *
FROM `vd-learns-hackathon.control_vd_learns.ingestion_entity_audit`
WHERE batch_id = 'DAY0_BASELINE'
ORDER BY entity_name;

-- ==============================================================
SELECT 'ingestion_batch_audit' AS table_name, COUNT(*) AS row_count
FROM `vd-learns-hackathon.control_vd_learns.ingestion_batch_audit`

UNION ALL

SELECT 'ingestion_entity_audit', COUNT(*)
FROM `vd-learns-hackathon.control_vd_learns.ingestion_entity_audit`

UNION ALL

SELECT 'ingestion_quarantine', COUNT(*)
FROM `vd-learns-hackathon.control_vd_learns.ingestion_quarantine`;

-- ==============================================================
WITH validation AS (

  SELECT
    'branches' AS entity,
    8 AS expected_count,
    COUNT(*) AS actual_count,
    COUNTIF(BranchID IS NULL) AS null_pk_count,
    COUNTIF(BranchID IS NOT NULL) - COUNT(DISTINCT BranchID) AS duplicate_pk_count
  FROM `vd-learns-hackathon.bronze_vd_learns.branches`

  UNION ALL

  SELECT
    'employees', 30, COUNT(*),
    COUNTIF(EmployeeID IS NULL),
    COUNTIF(EmployeeID IS NOT NULL) - COUNT(DISTINCT EmployeeID)
  FROM `vd-learns-hackathon.bronze_vd_learns.employees`

  UNION ALL

  SELECT
    'customers', 368, COUNT(*),
    COUNTIF(CustomerID IS NULL),
    COUNTIF(CustomerID IS NOT NULL) - COUNT(DISTINCT CustomerID)
  FROM `vd-learns-hackathon.bronze_vd_learns.customers`

  UNION ALL

  SELECT
    'accounttypes', 5, COUNT(*),
    COUNTIF(AccountTypeID IS NULL),
    COUNTIF(AccountTypeID IS NOT NULL) - COUNT(DISTINCT AccountTypeID)
  FROM `vd-learns-hackathon.bronze_vd_learns.accounttypes`

  UNION ALL

  SELECT
    'accounts', 480, COUNT(*),
    COUNTIF(AccountID IS NULL),
    COUNTIF(AccountID IS NOT NULL) - COUNT(DISTINCT AccountID)
  FROM `vd-learns-hackathon.bronze_vd_learns.accounts`

  UNION ALL

  SELECT
    'cards', 336, COUNT(*),
    COUNTIF(CardID IS NULL),
    COUNTIF(CardID IS NOT NULL) - COUNT(DISTINCT CardID)
  FROM `vd-learns-hackathon.bronze_vd_learns.cards`

  UNION ALL

  SELECT
    'transactiontypes', 10, COUNT(*),
    COUNTIF(TransactionTypeID IS NULL),
    COUNTIF(TransactionTypeID IS NOT NULL) - COUNT(DISTINCT TransactionTypeID)
  FROM `vd-learns-hackathon.bronze_vd_learns.transactiontypes`

  UNION ALL

  SELECT
    'transactions', 12985, COUNT(*),
    COUNTIF(TransactionID IS NULL),
    COUNTIF(TransactionID IS NOT NULL) - COUNT(DISTINCT TransactionID)
  FROM `vd-learns-hackathon.bronze_vd_learns.transactions`

  UNION ALL

  SELECT
    'loans', 110, COUNT(*),
    COUNTIF(LoanID IS NULL),
    COUNTIF(LoanID IS NOT NULL) - COUNT(DISTINCT LoanID)
  FROM `vd-learns-hackathon.bronze_vd_learns.loans`

  UNION ALL

  SELECT
    'loanpayments', 1138, COUNT(*),
    COUNTIF(PaymentID IS NULL),
    COUNTIF(PaymentID IS NOT NULL) - COUNT(DISTINCT PaymentID)
  FROM `vd-learns-hackathon.bronze_vd_learns.loanpayments`
)

SELECT
  entity,
  expected_count,
  actual_count,
  actual_count - expected_count AS count_difference,
  null_pk_count,
  duplicate_pk_count,
  CASE
    WHEN actual_count != expected_count THEN 'COUNT_MISMATCH'
    WHEN null_pk_count > 0 THEN 'NULL_PRIMARY_KEY'
    WHEN duplicate_pk_count > 0 THEN 'DUPLICATE_PRIMARY_KEY'
    ELSE 'PASS'
  END AS validation_status
FROM validation
ORDER BY entity;