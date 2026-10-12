# AWS Hyper-Efficient FinOps Automation Engine

**Category:** Cloud FinOps · Cost Optimization · AWS Automation  
**Target Region:** `eu-north-1` (Europe - Stockholm)  
**Status:** Functional Analytics Pipeline & Scheduled Remediation Prototype  

> [!NOTE]
> **Environment & Implementation Context:**  
> This project was developed and validated in an AWS Academy sandbox environment (November–December 2025). As sandbox environments expire, this repository preserves the exact implementation artifacts: Athena SQL queries, serverless Lambda handler, EventBridge scheduling configurations, architecture diagrams, project report, and AWS Management Console verification screenshots.

---

## Table of Contents
- [Project Overview](#project-overview)
- [Problem Statement](#problem-statement)
- [Key Features](#key-features)
- [Architecture](#architecture)
  - [Architecture Workflow Diagram](#architecture-workflow-diagram)
  - [Pipeline Design](#pipeline-design)
- [Technology Stack](#technology-stack)
- [Project Workflow](#project-workflow)
- [Cost & Usage Analysis (Amazon Athena)](#cost--usage-analysis-amazon-athena)
  - [1. Cost Breakdown by AWS Service](#1-cost-breakdown-by-aws-service)
  - [2. Daily Cost Trends](#2-daily-cost-trends)
  - [3. EC2 Usage Analysis & Idle Detection](#3-ec2-usage-analysis--idle-detection)
  - [Heuristic Considerations for Idle Resources](#heuristic-considerations-for-idle-resources)
- [Remediation Bot (AWS Lambda & EventBridge)](#remediation-bot-aws-lambda--eventbridge)
  - [Implementation Status & Handler Logic](#implementation-status--handler-logic)
  - [Scheduled Execution](#scheduled-execution)
- [Screenshots & AWS Console Evidence](#screenshots--aws-console-evidence)
- [Dashboard Limitation (Amazon QuickSight)](#dashboard-limitation-amazon-quicksight)
- [Limitations & Engineering Considerations](#limitations--engineering-considerations)
- [Repository Structure](#repository-structure)
- [Setup and Execution Guide](#setup-and-execution-guide)
- [Future Improvements](#future-improvements)
- [Author](#author)

---

## Project Overview

The **AWS Hyper-Efficient FinOps Automation Engine** is a cloud cost governance and optimization workflow built using AWS-native services. The project ingests AWS Cost and Usage Report (CUR) data, structures and catalogs it using AWS Glue, enables interactive SQL analytics through Amazon Athena, and deploys a scheduled AWS Lambda automation bot triggered by Amazon EventBridge.

The primary objective is to evaluate cloud spending patterns, identify potentially idle or underutilized compute resources, and establish a scheduled serverless execution framework for automated remediation.

> [!NOTE]
> **Dashboard Scope Notice:**  
> The project architecture originally planned for an Amazon QuickSight visualization dashboard. However, QuickSight signup was unavailable in the project's AWS account and region (`eu-north-1`), redirecting to Amazon QuickSuite without accessible dashboard configuration options. Cost breakdown and trend analyses were conducted directly via Amazon Athena SQL queries against cataloged CUR data.

---

## Problem Statement

Uncontrolled cloud spending often stems from:
1. **Opaque Usage Visibility:** Without granular, structured billing data, organizations struggle to identify which services drive cost spikes.
2. **Zombie and Idle Resources:** Development and staging EC2 instances left running continuously accumulate hourly compute charges (`BoxUsage`) despite generating negligible workloads.
3. **Manual FinOps Governance:** Manual billing audits are slow and inconsistent. Establishing automated, scheduled pipelines is essential to monitor usage signals regularly.

This project addresses these challenges by transforming raw CUR Parquet exports into queryable tables and establishing an automated scheduler to trigger remediation logic.

---

## Key Features

- **Automated CUR 2.0 Ingestion:** Delivers granular billing and usage data in Apache Parquet format to Amazon S3 (`s3://finops-cur-data-ungabunga/`).
- **Data Cataloging via AWS Glue:** An AWS Glue Crawler (`finops-cur-crawler`) scans S3 data partitions and creates the `finops_cur_db` catalog and `cur_data` table.
- **Serverless SQL Cost Analytics:** Amazon Athena executes SQL queries to analyze expenditures without infrastructure overhead:
  - Service-level cost attribution (`product_servicecode`, `line_item_unblended_cost`)
  - Daily spending trends (`line_item_usage_start_date`)
  - EC2 instance usage tracking (`line_item_usage_amount`, `line_item_resource_id`)
- **Scheduled Serverless Remediation Framework:** Amazon EventBridge rule `FinOps-Remediation-Scheduler` runs on a fixed 6-hour rate to invoke the `FinOpsRemediationBot` AWS Lambda function.
- **Execution Monitoring:** AWS CloudWatch captures Lambda runtime executions, EventBridge rule triggers, and error logs.
- **Least-Privilege Access:** Uses dedicated IAM roles (`GlueCURCrawlerRole`) and IAM user accounts rather than root credentials.

> [!IMPORTANT]
> **Detection vs. Modification Distinction:**  
> Querying CUR data identifies *historical usage signals* (e.g., low usage hours). The current Lambda function operates as an execution harness prototype. It does not perform live EC2 instance shutdowns or state modifications, and no empirical cost savings figures are claimed.

---

## Architecture

### Architecture Workflow Diagram

```mermaid
flowchart TD
    subgraph DataPipeline["Cost Data & Analytics Pipeline"]
        A["AWS Cost & Usage Report (CUR 2.0)"] -->|"Daily Parquet Export"| B["Amazon S3 Bucket<br/>(finops-cur-data-ungabunga)"]
        B -->|"Partition Crawl"| C["AWS Glue Crawler<br/>(finops-cur-crawler)"]
        C -->|"Builds Schema & Tables"| D["AWS Glue Data Catalog<br/>(finops_cur_db.cur_data)"]
        D -->|"Catalog Queries"| E["Amazon Athena<br/>(Interactive SQL Queries)"]
        E -->|"Manual Review & Reports"| F["FinOps Cost Insights<br/>(Service Breakdown / Spikes / Usage)"]
    end

    subgraph AutomationPipeline["Scheduled Remediation Framework (Prototype)"]
        G["Amazon EventBridge<br/>(FinOps-Remediation-Scheduler)"] -->|"Fixed Rate: Every 6 Hours"| H["AWS Lambda Function<br/>(FinOpsRemediationBot)"]
        H -->|"Execution Logs & Telemetry"| I["Amazon CloudWatch Logs"]
        H -.->|"Future Enhancement<br/>(ec2:StopInstances)"| J["Target EC2 Instances<br/>(Idle Workloads)"]
    end
```

### Pipeline Design

The architecture consists of two decoupled subsystems:
1. **Analytics Pipeline:** Ingests raw AWS billing exports from Amazon S3 into the AWS Glue Data Catalog, allowing Amazon Athena to run analytical queries on demand.
2. **Scheduled Remediation Subsystem:** EventBridge triggers the Lambda remediation bot every 6 hours. In the current prototype, Athena analysis and Lambda execution operate independently; query results are reviewed interactively in Athena, while the Lambda function serves as an automated trigger framework.

The reference architectural diagram documented during the project is available at [`architecture/architecture.jpg`](architecture/architecture.jpg):

<p align="center">
  <img src="architecture/architecture.jpg" alt="Architecture Diagram" width="700">
</p>

---

## Technology Stack

| Domain | Technology | Purpose in Project |
| :--- | :--- | :--- |
| **Cost Data & Storage** | **AWS Cost and Usage Report (CUR 2.0)** | Generates granular, hourly/daily usage records and cost line items. |
| | **Amazon S3** | Stores raw and partitioned CUR data in Apache Parquet format (`s3://finops-cur-data-ungabunga/`). |
| **Data Catalog & Analytics** | **AWS Glue Crawler** | Traverses S3 objects, infers schemas, and catalogs partitions (`finops-cur-crawler`). |
| | **AWS Glue Data Catalog** | Serves as the central metadata store (`finops_cur_db`, table `cur_data`). |
| | **Amazon Athena** | Serverless SQL engine used to query CUR data directly against S3. |
| | **SQL (Presto/Trino Dialect)** | Used for service-level aggregations, daily trends, and compute usage filtering. |
| **Automation & Scheduling** | **AWS Lambda** | Serverless Python function (`FinOpsRemediationBot`) executing automated remediation handler logic. |
| | **Amazon EventBridge** | Scheduled rule (`FinOps-Remediation-Scheduler`) triggering Lambda every 6 hours. |
| **Monitoring & Governance** | **Amazon CloudWatch** | Collects execution logs, rule invocation metrics, and runtime telemetry. |
| | **AWS IAM** | Granular permissions and service roles (`GlueCURCrawlerRole`, Lambda execution roles). |

---

## Project Workflow

1. **IAM & Billing Setup:** Configured an IAM administrative user, enabled AWS Billing Preferences, and verified access to Data Exports and Budgets.
2. **CUR 2.0 Export Configuration:** Created a standard CUR 2.0 export configured with Parquet formatting, daily delivery cadence, and resource IDs enabled, targeting `s3://finops-cur-data-ungabunga/cur/`.
3. **S3 Bucket Organization:** Verified that CUR exports populated `/cur/` with partitioned `/data/` and `/metadata/` folders.
4. **AWS Glue Crawling:** Created the Glue database `finops_cur_db` and crawler `finops-cur-crawler`. Executed the crawler to generate the `cur_data` table.
5. **Athena Cost Analysis:** Executed SQL queries to analyze service costs, track daily spending, and identify low-usage EC2 instances.
6. **Remediation Bot Deployment:** Created the Python Lambda function `FinOpsRemediationBot` to handle scheduled waste remediation events.
7. **EventBridge Automation:** Created a scheduled rule `FinOps-Remediation-Scheduler` with a `rate(6 hours)` frequency targeting the Lambda function.
8. **Logging & Monitoring:** Validated rule triggers and function executions via Amazon CloudWatch Logs.

---

## Cost & Usage Analysis (Amazon Athena)

All SQL queries are maintained in the [`athena/`](athena/) directory.

### 1. Cost Breakdown by AWS Service
Aggregates total unblended costs grouped by AWS service to identify the primary drivers of expenditure.

- **File:** [`athena/cost_by_service.sql`](athena/cost_by_service.sql)
- **Key Columns:** `product_servicecode`, `line_item_unblended_cost`

```sql
SELECT product_servicecode AS service,
       SUM(line_item_unblended_cost) AS total_cost
FROM finops_cur_db.cur_data
GROUP BY product_servicecode
ORDER BY total_cost DESC;
```

### 2. Daily Cost Trends
Tracks total daily spending across the billing cycle to detect anomalous cost spikes over time.

- **File:** [`athena/daily_cost_trend.sql`](athena/daily_cost_trend.sql)
- **Key Columns:** `line_item_usage_start_date`, `line_item_unblended_cost`

```sql
SELECT 
    DATE(line_item_usage_start_date) AS day,
    SUM(CAST(line_item_unblended_cost AS DOUBLE)) AS cost
FROM finops_cur_db.cur_data
GROUP BY 1
ORDER BY day;
```

### 3. EC2 Usage Analysis & Idle Detection
Filters EC2 instance line items (`line_item_usage_type LIKE '%BoxUsage%'`) and aggregates usage hours (`line_item_usage_amount`) grouped by instance ID (`line_item_resource_id`) to highlight instances with minimal billed operating hours.

- **File:** [`athena/idle_ec2_detection.sql`](athena/idle_ec2_detection.sql)
- **Key Columns:** `line_item_resource_id`, `line_item_usage_amount`, `line_item_product_code`, `line_item_usage_type`

```sql
SELECT
    line_item_resource_id AS instance_id,
    SUM(CAST(line_item_usage_amount AS DOUBLE)) AS total_hours
FROM finops_cur_db.cur_data
WHERE line_item_product_code = 'AmazonEC2'
  AND line_item_usage_type LIKE '%BoxUsage%'
GROUP BY line_item_resource_id
ORDER BY total_hours ASC;
```

### Heuristic Considerations for Idle Resources
While low `total_hours` or low usage metrics in CUR indicate underutilized compute, **billing data alone does not prove an instance is safe to terminate**:
- A newly launched instance will naturally have low cumulative hours in a recent CUR snapshot.
- Intermittent batch processing or standby disaster-recovery instances may exhibit sporadic usage patterns while remaining critical to operations.
- CUR reports are updated on a 4–24 hour delay; real-time memory or CPU metrics are not captured in CUR billing tables and must be evaluated alongside CloudWatch metrics before triggering modifications.

---

## Remediation Bot (AWS Lambda & EventBridge)

### Implementation Status & Handler Logic
The remediation function is located at [`lambda/remediation_bot.py`](lambda/remediation_bot.py). The current implementation serves as an automated execution harness:

```python
import json

def lambda_handler(event, context):
    return {
        "status": "success",
        "message": "FinOps remediation bot executed. (EC2 idle resources will be stopped when they appear in CUR)"
    }
```

### Scheduled Execution
- **EventBridge Rule:** `FinOps-Remediation-Scheduler`
- **Schedule Expression:** Fixed rate of `6 hours`
- **Target:** `FinOpsRemediationBot` Lambda function
- **Verification:** The rule is enabled and triggers Lambda on schedule, with invocations logged to AWS CloudWatch.
- **Current Limitation:** The Lambda handler does not yet execute AWS SDK (`boto3`) calls to stop or terminate EC2 instances (`ec2.stop_instances`), nor does it programmatically parse Athena query execution outputs.

---

## Screenshots & AWS Console Evidence

All screenshots are stored in the [`screenshots/`](screenshots/) directory and document the deployed AWS infrastructure:

| Component | Screenshot | Description |
| :--- | :--- | :--- |
| **S3 Storage** | ![S3 Bucket](screenshots/s3bucket.png) | Dedicated general-purpose bucket `finops-cur-data-ungabunga` created in region `eu-north-1` (Europe - Stockholm). |
| **S3 CUR Data** | ![S3 Data Structure](screenshots/s3data.png) | Partitioned CUR export folders (`data/` and `metadata/`) under the `FinOpsCUR/` prefix. |
| **Glue Crawler** | ![Glue Crawler](screenshots/gluecrawler.png) | AWS Glue crawler `finops-cur-crawler` with IAM role `GlueCURCrawlerRole`, database `finops_cur_db`, and table prefix `cur_`. |
| **Glue Data Catalog** | ![Glue Database](screenshots/gluedatabase.png) | Database `finops_cur_db` displaying generated tables: `cur_data` (Parquet) and `cur_metadata` (JSON). |
| **Athena Service Cost** | ![Athena Service Cost Query](screenshots/servicecost.png) | Athena query editor displaying Query 8: Aggregating total cost by AWS service (`product_servicecode`). |
| **Athena Daily Trend** | ![Athena Daily Trend Query](screenshots/dailyusage.png) | Athena query editor displaying Query 5: Daily expenditure aggregation using `DATE(line_item_usage_start_date)`. |
| **Athena EC2 Idle Query** | ![Athena Idle EC2 Query](screenshots/idleec2.png) | Athena query editor displaying Query 7: Identifying EC2 instance usage hours filtered by `BoxUsage`. |
| **EventBridge Scheduler** | ![EventBridge Rule](screenshots/eventbridge.png) | EventBridge rule `FinOps-Remediation-Scheduler` configured with a 6-hour fixed rate schedule. |

---

## Dashboard Limitation (Amazon QuickSight)

The initial project specification included building an executive cost dashboard in Amazon QuickSight. During implementation, the following constraints occurred:
1. **Regional & Account Availability:** Navigating to QuickSight in the active AWS account and region (`eu-north-1`) redirected to Amazon QuickSuite.
2. **Missing Signup Workflow:** The standard QuickSight subscription and user registration interface was unavailable in the console.
3. **Design Decision:** In accordance with the project guidelines requiring native AWS services, third-party visualization tools (such as Microsoft Excel or Power BI) were not substituted.
4. **Resolution:** All cost distributions, daily trends, and compute usage evaluations were performed directly using Athena SQL queries against the Glue Data Catalog.

---

## Limitations & Engineering Considerations

1. **CUR Ingestion Latency:** AWS Cost and Usage Reports are delivered asynchronously with a typical refresh delay of 4 to 24 hours. Changes in resource state or newly launched instances do not appear immediately in query results.
2. **Billing Signals vs. Runtime Telemetry:** CUR records report billed usage units (such as instance-hours), not live operating metrics (such as CPU utilization, memory pressure, or network I/O). Accurate production remediation requires correlation with Amazon CloudWatch agent telemetry.
3. **Decoupled Automation Prototype:** Athena analysis and Lambda execution currently function as separate workflows. Athena queries are executed interactively, while Lambda is triggered on a fixed EventBridge schedule.
4. **No Direct Resource State Modification:** The current Lambda code returns an execution status payload; it does not issue EC2 stop or terminate API calls.
5. **No Empirical Cost Savings Claimed:** Because this project was implemented in an experimental testing environment, no measured dollar savings, percentage reductions, or verified instance shutdowns are reported.

---

## Repository Structure

The actual repository structure is organized as follows:

```text
aws-finops-automation-engine/
├── README.md                           # Project documentation and architectural overview
├── architecture/
│   └── architecture.jpg                # Architectural flowchart diagram
├── athena/
│   ├── cost_by_service.sql             # SQL query: expenditure breakdown by AWS service
│   ├── daily_cost_trend.sql            # SQL query: daily spending trends over time
│   └── idle_ec2_detection.sql          # SQL query: compute instance usage hour detection
├── lambda/
│   └── remediation_bot.py              # AWS Lambda remediation bot handler (prototype)
├── report/
│   └── AWS-Hyper-Efficient-FinOps.pdf   # Complete project report and implementation details
└── screenshots/
    ├── dailyusage.png                  # Console screenshot: Athena daily cost query
    ├── eventbridge.png                 # Console screenshot: EventBridge rule configuration
    ├── gluecrawler.png                 # Console screenshot: AWS Glue crawler configuration
    ├── gluedatabase.png                # Console screenshot: AWS Glue database and tables
    ├── idleec2.png                     # Console screenshot: Athena EC2 usage query
    ├── s3bucket.png                    # Console screenshot: S3 CUR storage bucket
    ├── s3data.png                      # Console screenshot: S3 CUR partition objects
    └── servicecost.png                 # Console screenshot: Athena service cost query
```

---

## Setup and Execution Guide

### Prerequisites
- An active AWS Account with an IAM user possessing permissions for S3, Glue, Athena, Lambda, EventBridge, CloudWatch, and Billing Data Exports.
- AWS Management Console access in a supported region (e.g., `eu-north-1`).

### Step 1: Configure S3 Bucket for CUR Storage
1. Navigate to the **Amazon S3** console.
2. Create a general-purpose S3 bucket (e.g., `finops-cur-data-ungabunga`) with default server-side encryption enabled.
3. Create a folder prefix (e.g., `cur/`).

### Step 2: Configure AWS Cost and Usage Report (CUR 2.0)
1. Open the **AWS Billing and Cost Management** console → **Data Exports**.
2. Click **Create Export**:
   - **Export Type:** Standard CUR 2.0
   - **Data Format:** Apache Parquet
   - **Cadence:** Daily refresh
   - **Options:** Enable *Include Resource IDs*
   - **S3 Destination:** Specify `s3://finops-cur-data-ungabunga/cur/`
3. Save and activate the export. *Note: Initial report generation takes between 4 and 24 hours.*

### Step 3: Configure AWS Glue Crawler & Data Catalog
1. Navigate to **AWS Glue** → **Databases** and create a database named `finops_cur_db`.
2. Go to **Crawlers** and create a crawler named `finops-cur-crawler`:
   - **Data Source:** S3 path `s3://finops-cur-data-ungabunga/cur/`
   - **IAM Role:** Assign or create `GlueCURCrawlerRole` with S3 read and Glue service permissions.
   - **Target Database:** `finops_cur_db`
   - **Table Prefix:** `cur_`
3. Run the crawler. Upon completion, verify that the table `cur_data` is generated in `finops_cur_db`.

### Step 4: Run Cost Analytics Queries in Athena
1. Open **Amazon Athena** and set the query result location in S3 (e.g., `s3://finops-cur-data-ungabunga/athena-results/`).
2. Select database `finops_cur_db`.
3. Execute the SQL queries located in the [`athena/`](athena/) directory:
   - Run [`athena/cost_by_service.sql`](athena/cost_by_service.sql) to review high-spend services.
   - Run [`athena/daily_cost_trend.sql`](athena/daily_cost_trend.sql) to analyze day-to-day cost trends.
   - Run [`athena/idle_ec2_detection.sql`](athena/idle_ec2_detection.sql) to identify low-usage EC2 resource IDs.

### Step 5: Deploy Lambda Remediation Bot
1. Navigate to **AWS Lambda** → **Create function**.
2. Set function name: `FinOpsRemediationBot`.
3. Runtime: **Python 3.x**.
4. Deploy the code from [`lambda/remediation_bot.py`](lambda/remediation_bot.py).
5. Attach basic CloudWatch logging permissions (`AWSLambdaBasicExecutionRole`).

### Step 6: Configure EventBridge Schedule
1. Open **Amazon EventBridge** → **Rules** → **Create rule**.
2. Set rule name: `FinOps-Remediation-Scheduler`.
3. Rule type: **Schedule**.
4. Schedule pattern: Rate-based, `rate(6 hours)`.
5. Target: Select **Lambda function** and choose `FinOpsRemediationBot`.
6. Enable the rule.

### Step 7: Verify Execution in CloudWatch
1. In the **Amazon CloudWatch** console, open **Log groups**.
2. Locate `/aws/lambda/FinOpsRemediationBot`.
3. Confirm scheduled invocation entries and verify execution status.

---

## Future Improvements

- **End-to-End Programmatic Remediation:** Use `boto3` in Lambda to query Athena via the Athena API (`StartQueryExecution`), parse low-usage EC2 instances from the results, and trigger remediation.
- **CloudWatch Metric Correlation:** Combine CUR usage amounts with real-time CloudWatch metrics (`CPUUtilization < 5%` over 7 days, zero network traffic) before flagging resources.
- **Automated EC2 Remediation with Safety Guardrails:** Implement `ec2.stop_instances` with safety tags (e.g., `AutoStop: True`), excluding production environments (`Environment: Production`).
- **Notification & Approval Workflows:** Integrate Amazon SNS to notify engineering teams via email or Slack prior to stopping idle instances.
- **Managed Visualization Dashboard:** Revisit QuickSight dashboard configuration or connect Grafana / open-source BI tooling once supported in the deployment region.
- **Empirical Savings Auditing:** Measure before-and-after spend data across consecutive billing cycles to quantify realized cost reductions.

---

## Author

**Shivangi Dubey**  
B.Tech Computer Science & Engineering (AI & ML)  
SRM University-AP  
