# Snowflake for Business Users · Labs

Copyright © 2026 Innovation In Software Corporation. All rights reserved.

One-day class for people who use Snowflake (not build it). Labs use Summit Outfitters, a fictional outdoor-gear retailer, with synthetic data.

| Folder / file | For | Purpose |
|---|---|---|
| `Lab Guide.docx` | Students | Step-by-step Exercises 1 to 8 |
| `Setup/00-Instructor-Setup.sql` | Instructor | Builds the whole class environment (run as ACCOUNTADMIN) |
| `Setup/Account-Checklist.md` | Instructor | Account requirements and dry-run items |
| `Setup/make-student-keys.py` | Instructor | Creates each student's key pair for Power BI sign-in, plus the SQL that registers the public keys |
| `Setup/01-Student-Keys.sql` | Instructor | Registers the Power BI public keys for STUDENT01 to STUDENT20 (run as ACCOUNTADMIN after the setup script). The matching private keys are not in this zip |
| `Setup/Day-Plan.md` | Instructor | Minute-by-minute plan for the 9:00 to 5:00 day |
| `Labs/02-Roles-and-Cost.sql` | Students | Hands-on #02 |
| `Labs/05-First-Reports.sql` | Students | Hands-on #05 (fill in the blanks) |
| `Labs/05-First-Reports-ANSWERS.sql` | Instructor | Answers for Hands-on #05 |
| `Labs/07-Region-App.py` | Instructor | Streamlit app for the Hands-on #07 demo |
| `Labs/08-Bring-In-Data.sql` | Students | Hands-on #08 |
| `Data/store_targets.csv` | Students | File to upload in Hands-on #08 (25 stores x 4 quarters of 2026) |

Exercises 1, 3 and 4 run entirely from the Lab Guide in Snowsight. Exercise 6 (CoWork) and the Cortex Code steps are not run in this class: Cortex AI is out of scope, so they are kept in the files as comments.

## What the setup script creates

- Roles SUMMIT_ANALYST (students) and SUMMIT_MANAGER; warehouses SUMMIT_WH (X-Small) and SUMMIT_SMALL_WH (Small) with a resource monitor
- Database SUMMIT: SALES, MARKETING, SUPPORT, FINANCE (no student access), SANDBOX (students create here)
- About 100,000 order lines (Jan 2025 to Oct 2026), with a Central sales dip in 2026-Q1 and two duplicate product names as a join trap
- Email masking policy and semantic view SALES_SV
<!-- Not used in this class (no Cortex AI): Cortex Search service KNOWLEDGE_SEARCH, agent SUMMIT_ASSISTANT added to CoWork, schema SUMMIT.AI. Commented out in Steps 9 and 10 of the setup script. -->
- WEATHER_SHARE, a database that stands in for shared or Marketplace data
- Users STUDENT01 to STUDENTnn with a temporary password
