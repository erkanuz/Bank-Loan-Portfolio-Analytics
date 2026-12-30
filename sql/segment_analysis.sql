-- Segment analyses for the Power BI report.

-- A) Charge off rate by loan-to-income band
-- Positive income is required for a meaningful LTI.
WITH bands AS (
    SELECT *,
        CASE
            WHEN annual_income IS NULL OR annual_income <= 0 THEN 'Unknown'
            WHEN loan_amount / annual_income < 0.1 THEN '<10%'
            WHEN loan_amount / annual_income < 0.2 THEN '10-20%'
            WHEN loan_amount / annual_income < 0.3 THEN '20-30%'
            ELSE '30%+'
        END AS lti_band
    FROM vw_loan_clean
)
SELECT 
    lti_band,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,
    COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
    SUM(loan_amount) AS funded_amount,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate
FROM bands
GROUP BY lti_band
ORDER BY CASE lti_band WHEN '<10%' THEN 1 WHEN '10-20%' THEN 2 WHEN '20-30%' THEN 3 WHEN '30%+' THEN 4 ELSE 5 
END;

-- B) Credit grade and LTI band
WITH bands AS (
    SELECT *,
        CASE
            WHEN annual_income IS NULL OR annual_income <= 0 THEN 'Unknown'
            WHEN loan_amount / annual_income < 0.1 THEN '<10%'
            WHEN loan_amount / annual_income < 0.2 THEN '10-20%'
            WHEN loan_amount / annual_income < 0.3 THEN '20-30%'
            ELSE '30%+'
        END AS lti_band
    FROM vw_loan_clean
)
SELECT
    grade, 
    lti_band,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,
    COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate
FROM bands
GROUP BY grade, lti_band
ORDER BY grade, CASE lti_band WHEN '<10%' THEN 1 WHEN '10-20%' THEN 2 WHEN '20-30%' THEN 3 WHEN '30% +' THEN 4 ELSE 5 
END;

-- C) Credit grade and loan term
SELECT 
    grade, term_months,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,
    COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate
FROM vw_loan_clean
GROUP BY grade, term_months
ORDER BY grade, term_months;

-- D) Credit grade and subgrade
SELECT grade, sub_grade,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,
    COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
    SUM(loan_amount) AS funded_amount,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate
FROM vw_loan_clean
GROUP BY grade, sub_grade
ORDER BY grade, sub_grade;

-- E) Segment share and review priority
-- Purpose is the default selection in the report.
WITH segments AS (
    SELECT 
        purpose AS segment,
        SUM(loan_amount) AS funded_amount,
        COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,
        COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
        SUM(total_payment) FILTER (WHERE is_closed_loan) AS closed_payments,
        SUM(loan_amount) FILTER (WHERE is_closed_loan) AS closed_principal
    FROM vw_loan_clean
    GROUP BY purpose
), benchmark AS (
    SELECT 
        SUM(funded_amount) AS total_funded,
        SUM(charged_off_loans)::numeric / NULLIF(SUM(closed_loans), 0) AS risk
    FROM segments
), rates AS (
    SELECT 
        segments.*,
        funded_amount / NULLIF(total_funded, 0) AS portfolio_share,
        charged_off_loans::numeric / NULLIF(closed_loans, 0) AS risk,
        benchmark.risk AS benchmark_risk
    FROM segments CROSS JOIN benchmark
)
SELECT 
    segment, 
    funded_amount, 
    closed_loans, 
    charged_off_loans,
    ROUND(100 * portfolio_share, 2) AS portfolio_share,
    ROUND(100 * risk, 2) AS charge_off_rate,
    ROUND(100 * (closed_payments - closed_principal)
      / NULLIF(closed_principal, 0), 2) AS reported_payment_surplus,
       CASE
           WHEN closed_loans < 100 OR risk IS NULL THEN 'Insufficient Data'
           WHEN benchmark_risk IS NULL THEN 'No Benchmark'
           WHEN risk > benchmark_risk * 1.25 THEN 'High Review Priority'
           WHEN risk < benchmark_risk * 0.85 THEN 'Lower Review Priority'
           ELSE 'Standard Review'
       END AS segment_review_priority
FROM rates
ORDER BY funded_amount DESC;