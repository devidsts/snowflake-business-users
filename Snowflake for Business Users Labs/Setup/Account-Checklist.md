# Snowflake for Business Users · Instructor Account Checklist

Copyright © 2026 Innovation In Software Corporation. All rights reserved.

## One week before class

- [ ] **Account:** Enterprise Edition or higher.
- [ ] **Instructor user** with ACCOUNTADMIN, MFA enrolled.
- [ ] **Compute pool (for your Streamlit demo):** Streamlit apps in Workspaces run on a compute pool, and the account needs a default compute pool. Check with `SHOW COMPUTE POOLS;`. Students don't need it unless they build apps themselves.
- [ ] **Run** `Setup/00-Instructor-Setup.sql` top to bottom as ACCOUNTADMIN. Set `class_size` and `temp_password` in Step 12 first.
- [ ] **Power BI keys** (Exercise 7): students can't make their own key, so you make one per student and send it to them. Do this after the setup script has created the STUDENTnn users. For this class the keys for STUDENT01 to STUDENT20 are already made: `Setup/01-Student-Keys.sql` is included, and the 20 private key files were sent to you separately. Skip to step 4 unless you need new keys (new account or different class size).
  1. Install Python 3 on your computer if needed (python.org). Open a terminal (Windows: Command Prompt; Mac: Terminal) and go to the labs `Setup` folder, for example `cd "Downloads\Snowflake for Business Users Labs\Setup"`.
  2. Run `pip install cryptography` (on Windows, if `pip` or `python` isn't found, use `py -m pip install cryptography` and `py` instead of `python` below).
  3. Run `python make-student-keys.py 20`, using the same number as `class_size` in Step 12. This writes one file per student in `Setup/student-keys` (`STUDENT01_rsa_key.p8`, `STUDENT02_rsa_key.p8` ...) and `Setup/01-Student-Keys.sql`.
  4. In Snowsight, open `01-Student-Keys.sql` in a Workspaces SQL file, select role ACCOUNTADMIN and run all. The last statement, `DESC USER STUDENT01`, should show `RSA_PUBLIC_KEY_FP` with a value starting `SHA256:`.
  5. Send each student only their own file, as soon as you know who has which user (the morning of class at the latest): email the file as an attachment, or a private class-chat message. If a mail filter blocks `.p8` attachments, open the file in a text editor and paste its full text, BEGIN and END lines included, into the message; students can paste that text into Power BI directly.
  6. Delete the `student-keys` folder after class.
- [ ] **Student laptops:** send the Windows pre-class checklist (Chrome or Edge, Power BI Desktop, Excel). Power BI Desktop must be the 64-bit version: key-pair sign-in uses the ADBC driver, which doesn't work in 32-bit Power BI Desktop.

## Dry-run items (confirm in the class account)

These steps rely on preview features or settings that vary by account. Test each one signed in as a student user.

| Item | What to check | Fallback |
|---|---|---|
| Snowflake Dashboards (preview) | A student can create a .dash file in Workspaces and add tiles. | Instructor demo, or use a Streamlit app. |
| Request Access (Exercise 4, GA since Oct 28, 2026) | Querying SUMMIT.FINANCE shows **Resolve Access Error**; the request appears under **Governance & security » Requests & Approvals** for ACCOUNTADMIN or SECURITYADMIN. | Approve by granting the role SUMMIT_FINANCE_READER (created in Step 11) to the student: `GRANT ROLE summit_finance_reader TO USER STUDENTnn;`. Never approve with ACCOUNTADMIN. |
| Streamlit demo (Exercise 7) | You can create, run and deploy `Labs/07-Region-App.py` to SUMMIT.SANDBOX (Settings » Targets: query warehouse SUMMIT_WH plus the compute pool). | Show slide 97 and its diagram. |
| Export Results (Exercise 5) | **Monitoring » Query History » Query Details » Export Results** downloads a CSV (only the user who ran the query can export it). | Copy results from the grid. |
| Power BI key-pair sign-in (Exercise 7) | On a student laptop: Get Data » Database » Snowflake, role SUMMIT_ANALYST under Advanced options, **Key pair** sign-in with STUDENTnn and the pasted contents of the .p8 file. Load ORDER_LINES in Import and in DirectQuery. Check that no authentication policy in the account blocks key-pair for PERSON users. | Run Part B as your demo; or set up Microsoft Entra ID SSO (DirectQuery only). |
| Marketplace (Exercise 8) | Students can **Get** a free listing (needs CREATE DATABASE and IMPORT SHARE: commented grants in Step 11). Paid listings need ORGADMIN to accept terms. | Use the WEATHER_SHARE database. |

## Morning of class

- [ ] Resume SUMMIT_WH once and run the semantic-view check in Step 8.
- [ ] Have the list of student user names and the temporary password ready.
- [ ] Be ready to approve access requests during Exercise 4.
- [ ] Check that every student has received their own Power BI key file before Exercise 7.

<!-- NOT USED IN THIS CLASS (no Cortex AI). Kept for reference; this section does not display.

## Cortex AI items (not used in this class)

- [ ] **Account:** Enterprise Edition or higher, in a region where Cortex Analyst, Cortex Search, Cortex Code (CoCo) and Snowflake CoWork are available. Check the feature-availability pages for your cloud and region.

| Item | What to check | Fallback |
|---|---|---|
| Cortex agent (Step 10) | `CREATE AGENT` succeeds and the agent answers numeric questions in CoWork. If numeric answers fail, set warehouse SUMMIT_WH on the SalesAnalyst tool (AI & ML » Agents). Run the commented `CREATE SNOWFLAKE INTELLIGENCE` line only if `SHOW SNOWFLAKE INTELLIGENCES` returned no rows. | Create the agent in Snowsight under **AI & ML » Agents** with the same two tools. |
| CoWork access | A student user sees **Summit Assistant** at ai.snowflake.com. | Check USAGE grants on the CoWork object, agent, database, schemas and search service, and SELECT on SALES_SV. |
| CoCo for Excel add-in | Only if an admin has configured OAuth for the add-in (preview). | Use Power BI. |
| CoWork automations (Exercise 6) | Class users have no email address, so automations are created but never delivered (CoWork emails a linked, verified address only). Tell students this before step 8. | Demo an automation from your own user, which has a verified email. |
| CoCo credit limit | If your account sets `CORTEX_CODE_SNOWSIGHT_DAILY_EST_CREDIT_LIMIT_PER_USER`, make sure it allows a day of class use. | Raise it for the class day. |

Morning of class:
- [ ] Ask the agent one sample question in CoWork.
-->

## After class

- [ ] Run the CLEANUP block at the end of the setup script, and drop the STUDENTnn users.
