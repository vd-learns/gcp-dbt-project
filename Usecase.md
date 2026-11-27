# ANALYZE CUSTOMER TRANSACTIONS

**Data Engineering Hackathon – Use Case**

**Use Case ID:** `Analyze_Customer_Transactions_UseCase`

ANALYZE CUSTOMER TRANSACTIONS

Data Engineering Hackathon – Use Case

Use Case ID: Analyze_Customer_Transactions_UseCase

> Build a repeatable, metadata-driven pipeline that turns interleaved BankEvalDB extracts into trusted customer transaction insights.

## 1. Business Context

The bank needs a governed analytics dataset for customer transaction behavior, personalized marketing, and anomaly detection. The solution must be reusable for recurring extracts rather than a one-off script.

## 2. Objective

- Analyze customer transaction volume, value, category and channel behavior.
- Identify unusual transaction activity and support compliance/risk review.
- Connect transactions to customers, accounts, products and branches.
- Process Day 0 as the baseline and Day 1 / Day 2 as incremental changes without duplication.
- Produce reusable Gold KPIs that update correctly as new files arrive.

## 3. Source Data & Incremental Scenario

| File | Purpose | Observed content |
| --- | --- | --- |
| Day 0 | Full / baseline load | Banking entities including Customers, Accounts, Transactions and supporting master data. |
| Day 1 | Incremental / delta load | Customer and Account changes; new customers 369–370 and new accounts 481–482 are present. |
| Day 2 | Incremental / delta load | Further Customer and Account changes; new customers 371–372 and new accounts 483–484 are present. |

Important: the supplied Day 1 and Day 2 files contain Customers and Accounts blocks only. They do not contain a Transactions block; therefore transaction analysis uses the baseline Day 0 transaction history, while Day 1/Day 2 validate incremental master-data processing.

## 4. Business Data Flow

| Customer analysis path | Purpose |
| --- | --- |
| Customers → Accounts → Transactions | Identify transaction activity by customer. |
| Accounts → Branches | Analyze branch-level transaction trends. |
| Accounts → AccountTypes | Analyze activity by banking product. |
| Transactions → TransactionTypes | Analyze transaction category mix. |
| Customers → Accounts | Track customer/account attribute changes and maintain historical versions using SCD Type 2. |
| Customers → Loans → LoanPayments | Add loan portfolio / repayment context. |
| Customers → Accounts → Cards | Measure card product adoption. |

## 5. Required Analytical KPIs

| KPI | Business question |
| --- | --- |
| Top 5 customers by transaction volume | Who moved the most money through their accounts? |
| Product-wise revenue contribution | Which account types contribute most transaction value? |
| Inactive accounts | Which accounts have had no transaction activity in the last 3 months? |
| Suspicious transactions | Which transactions exceed the high-value threshold (e.g. £100,000)? |
| Customer Profile & Account History (SCD Type 2) | How have customer/account attributes changed across Day 0, Day 1 and Day 2, while preserving historical versions? |
| Loan portfolio & repayment health | Which branches/customers show loan or repayment risk? |
| Card product adoption | Which customers have active cards and which are candidates for cross-sell? |

## 6. Data Quality & Anomaly Checks

| Check | Expected treatment |
| --- | --- |
| Duplicate customer identities | Deduplicate / quarantine using configured rule. |
| Missing critical customer fields | Flag missing/invalid email, phone or other required fields. |
| Exact duplicate transactions | Suppress duplicates and retain validation evidence. |
| Currency mismatch | Flag transaction currency vs account currency mismatch. |
| Invalid transaction dates | Flag transactions before OpenDate or after CloseDate. |
| Branch / sort-code integrity | Validate account sort code against branch prefix. |
| Negative balance beyond overdraft | Flag when negative balance exceeds AccountTypes.OverdraftLimit. |
| Structuring | Flag repeated near-threshold Deposit activity via Branch/ATM within a short rolling window; document the cash proxy assumption. |
| Dormant reactivation burst | Use transaction history to identify long inactivity followed by clustered activity. |

## 7. Candidate Solution Expectations

| Layer | Expectation | Key output |
| --- | --- | --- |
| Configuration / Metadata | Entity, column, key, required-field and validation rules are configuration-driven. | Metadata tables + validation-rule registry |
| Bronze | Detect entity blocks from delimiter/header; ingest raw data with batch/file metadata; support replay safety. | Raw entity tables |
| Silver | Apply typing, cleansing, deduplication, referential integrity and anomaly rules; retain failure reasons. | Cleansed tables + DQ/quarantine |
| Gold | Create a star schema, including SCD Type 2 dimensions for changing customer/account attributes, and standing KPI outputs. | Dimensions with effective dates/current flags, transaction fact and KPI views/tables |

## 8. Day 0 → Day 1 → Day 2 Processing

| Scenario | Expected behavior |
| --- | --- |
| Day 0 initial load | Load the full baseline dataset into Bronze/Silver/Gold. |
| Day 1 customer/account delta | MERGE changed existing CustomerID/AccountID records; INSERT new keys 369/370 and 481/482. |
| Day 2 customer/account delta | MERGE further changes; INSERT new keys 371/372 and 483/484. |
| Replay of Day 1 / Day 2 | Reprocessing the same file must not create duplicate business records. |
| Future transaction delta | When transaction deltas arrive, append new transactions using the same metadata-driven and replay-safe pattern. |

## 9. Candidate Tasks

1. Profile the Day 0 data and identify issues affecting transaction analysis.
2. Design metadata/configuration tables for entities, schemas, keys and validation rules.
3. Build a generalized parser for the interleaved file; do not depend on a fixed entity order.
4. Implement Bronze, Silver and Gold with replay-safe incremental processing.
5. Build the required KPI outputs and dimensional model with clear fact grain.
6. Demonstrate Day 0 → Day 1 → Day 2 processing and prove that updates are applied without duplication.
7. Implement SCD Type 2 for changing Customer and Account attributes using effective-from/effective-to dates and a current-record flag.
8. Document assumptions, validation decisions and how a future entity can be onboarded without changing core code.

## 10. Expected Deliverables

- End-to-end Bronze → Silver → Gold pipeline.
- Metadata/configuration tables populated for all source entities.
- Populated Bronze, Silver and Gold datasets.
- Validation/quarantine output with failed rows and reasons.
- Dimensional model with fact-table grain and keys.
- Reusable KPI tables/views.
- Evidence of replay-safe Day 0 / Day 1 / Day 2 incremental processing.
- Short solution note covering architecture, assumptions, profiling findings and onboarding approach.

## 11. Acceptance Criteria

| Area | Pass condition |
| --- | --- |
| Interleaved ingestion | Entity blocks are identified from delimiter/header and loaded correctly. |
| Metadata driven | Parsing, schema and validation behavior is configuration-driven rather than table-specific hardcoding. |
| Data quality | Required checks, deduplication and referential integrity are implemented; failures are traceable. |
| Incremental loads | Day 1 and Day 2 updates/new records are applied correctly after Day 0. |
| Replay safety | Same file can be reprocessed without duplicate business records. |
| Gold analytics | KPIs are reusable outputs and refresh correctly after incremental loads. |
| SCD Type 2 | Day 0 → Day 1 → Day 2 changes create new historical Customer/Account versions with effective dates and current-row flags; prior versions remain queryable. |

## 12. Technology Expectations

Candidates are expected to demonstrate cloud-native data engineering practices and adhere to modern ETL/ELT design principles.

**Mandatory Expectations**

Use Google Cloud Dataflow or Dataproc as the primary ETL processing framework.

Implement data ingestion, transformation, and orchestration using Python or PySpark.

Candidates with dbt (Data Build Tool) experience may use dbt for transformation and modeling within the Silver and Gold layers.

**Restrictions**

Do not perform direct table-to-table loading without transformation and processing logic.

Do not use Stored Procedures,airflow dag for data movement from GCS.
