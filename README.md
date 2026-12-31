# Bank Loan Portfolio Analytics

This project explores a portfolio of 38,576 loans using PostgreSQL, Supabase and Power BI. The report follows originations over time, compares historical credit outcomes and highlights where funded principal is concentrated.

## Dashboard Preview

<table align="center">
  <tr>
    <td width="33%">
      <img width="100%" alt="Portfolio Overview" src="https://github.com/user-attachments/assets/6100bedb-29f5-4f4f-a119-2bf79a3841cf" />
    </td>
    <td width="33%">
      <img width="100%" alt="Credit Risk Analysis" src="https://github.com/user-attachments/assets/37a79c46-1ab7-4e0a-8016-be4c22c89a2a" />
    </td>
    <td width="33%">
      <img width="100%" alt="Portfolio Segments" src="https://github.com/user-attachments/assets/bade6bc9-57bb-439e-b1f0-0d4c7c2a8343" />
    </td>
  </tr>
</table>

## Business questions

- How does funded principal vary over time, by state, purpose and credit grade?
- How do observed charge-off rates differ by grade, term and loan-to-income band?
- Which segments account for a large share of principal and warrant a closer review?
- How do interest rates and reported payment surpluses vary across credit grades?
- How does the share of charged-off loans vary across combinations of credit grade, loan term and loan-to-income band?

## Report pages

| Page | Focus |
|---|---|
| Portfolio Overview | Monthly originations, loan status, term and funded principal by purpose, state and grade. |
| Credit Risk Analysis | Charge-offs by grade, term and LTI band; grade/subgrade matrix and comparisons of interest rates and reported payments. |
| Portfolio Segments | Segment share versus charge-off rate, review priority and matrices by grade, LTI band and term. |

## Key findings

The **portfolio size and pricing** reflect 38,576 loans totaling 435.76 million in original funded principal, with a weighted average interest rate of 12.81%.

Looking at **observed credit risk**, 5,333 of the 37,478 closed loans are marked Charged Off, giving a charge-off rate of 14.23%. Another 1,098 loans are Current. The rate varies from approximately 5.72% for grade A to 33.1% for grade G. Grade G has 296 closed loans, so its result is based on a smaller group.

The **loan term** comparison shows a charge-off rate of about 10.71% for 36-month loans and 25.00% for 60-month loans among closed loans. This difference is a useful starting point for examining how term and credit grade interact.

In terms of **portfolio concentration**, debt consolidation accounts for approximately 53.3% of funded principal, making it the largest purpose segment. Grades E through G represent about 15.9% of principal, while loans with an LTI of at least 30% account for about 27.3%.

For **reported payments**, the total across closed loans exceeds original principal by approximately 7.67%. The figure describes the difference between reported payments and principal and should not be read as net profit.

## Data and tools

The supplied `Financial_loan_rows.csv` contains 24 columns. Observed issue dates range from January 1 to December 12, 2021. The source CSV is not included here.

- **Supabase / PostgreSQL** - source profiling, validation and the analytical view.
- **SQL** - portfolio summaries and segment comparisons.
- **Power BI / DAX** - interactive visuals, calculated bands and measures.

## SQL files

| Script | Purpose |
|---|---|
| [01_source_profile_and_quality.sql](sql/01_source_profile_and_quality.sql) | Check counts, missing values, ranges, dates and installment discrepancies. |
| [02_clean_view.sql](sql/02_clean_view.sql) | Create `public.vw_loan_clean` with standardized fields and status flags. |
| [03_baseline_kpis.sql](sql/03_baseline_kpis.sql) | Calculate portfolio KPIs and summaries by grade, term, month, purpose, status and state. |
| [04_segment_analysis.sql](sql/04_segment_analysis.sql) | Compare LTI bands, grades, subgrades, terms and segment shares. |

## Reproduce the analysis

1. Import the CSV into a PostgreSQL table named `"Financial_loan"`. Check that the columns match the source file.
2. Run the scripts in order in the Supabase SQL Editor. Review the quality checks before creating the view.
3. In Power BI Desktop, connect to PostgreSQL in Import mode and load `vw_loan_clean` as `Loans`.
4. Create measures for the KPIs below. Use `issue_date` with a calendar table for monthly reporting.

## Metric definitions

| Metric | Definition |
|---|---|
| Funded Amount | Sum of original loan principal. |
| Weighted Interest Rate | Sum of principal × interest rate divided by total principal. |
| Charge Off Rate Closed | Charged Off loans divided by Fully Paid plus Charged Off loans. |
| Charged Off Amount | Original principal of loans marked Charged Off. |
| Current Share | Current loans divided by all loans. |
| LTI | Original principal divided by annual income. |
| High LTI Exposure | Share of funded principal with LTI of at least 30%. |
| Grade E-G Exposure | Share of funded principal in grades E, F and G. |
| Payments to Principal (Charged Off) | Reported payments divided by original principal for charged-off loans. |
| Reported Payment Surplus Ratio | Reported payments minus original principal, divided by original principal, for closed loans. |
| Portfolio Share | Segment principal divided by principal in the selected population. |

