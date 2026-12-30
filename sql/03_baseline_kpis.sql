-- Portfolio control metrics and segment summaries.

-- A) Portfolio KPI cards
WITH portfolio AS (
    SELECT
        COUNT(*) AS total_loans,
        SUM(loan_amount) AS funded_amount,
        SUM(loan_amount * interest_rate) / NULLIF(SUM(loan_amount), 0) AS weighted_interest_rate,
        AVG(dti_ratio) AS average_dti_ratio,
        COUNT(*) FILTER (WHERE loan_status = 'Current') AS current_loans,
        COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS charged_off_loans,
        COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loans,

        SUM(loan_amount) FILTER (
            WHERE loan_status = 'Charged Off') AS charged_off_amount,
        
        SUM(total_payment) FILTER (
            WHERE loan_status = 'Charged Off') AS charged_off_payments,
        
        SUM(total_payment) FILTER (
            WHERE is_closed_loan) AS closed_payments,

        SUM(loan_amount) FILTER (
            WHERE is_closed_loan) AS closed_principal,
        
        SUM(loan_amount) FILTER (
            WHERE grade IN ('E', 'F', 'G')) AS grade_eg_amount,
        
        SUM(loan_amount) FILTER (
            WHERE annual_income > 0 AND loan_amount >= 0.30 * annual_income) AS high_lti_amount
    FROM vw_loan_clean
),
purpose_totals AS (
    SELECT purpose, SUM(loan_amount) AS funded_amount
    FROM vw_loan_clean
    GROUP BY purpose
)
SELECT
    total_loans,
    funded_amount,
    ROUND(100 * weighted_interest_rate, 2) AS weighted_interest_rate,
    ROUND(100 * average_dti_ratio, 2) AS average_dti,
    current_loans,
    ROUND(100.0 * current_loans / NULLIF(total_loans, 0), 2) AS current_share,
    charged_off_loans,
    closed_loans,
    charged_off_amount,
    ROUND(100.0 * charged_off_loans / NULLIF(closed_loans, 0), 2) AS charge_off_rate_closed,
    ROUND(100 * charged_off_payments / NULLIF(charged_off_amount, 0), 2) AS payments_to_principal,
    ROUND(100 * (closed_payments - closed_principal) / NULLIF(closed_principal, 0), 2) AS reported_payment_surplus,
    ROUND(100 * COALESCE(high_lti_amount, 0) / NULLIF(funded_amount, 0), 2) AS high_lti_exposure,
    ROUND(100 * COALESCE(grade_eg_amount, 0) / NULLIF(funded_amount, 0), 2) AS grade_eg_exposure,
    ROUND(100 * (SELECT MAX(funded_amount) FROM purpose_totals) / NULLIF(portfolio.funded_amount, 0), 2) AS largest_purpose_share
FROM portfolio;

-- B) Credit grade
SELECT
    grade,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loan_count,
    SUM(loan_amount) AS funded_amount,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate_closed,
    ROUND(100 * SUM(loan_amount * interest_rate)
        / NULLIF(SUM(loan_amount), 0), 2) AS weighted_interest_rate
FROM vw_loan_clean
GROUP BY grade
ORDER BY grade;

-- C) Results by loan term
SELECT 
    term_months,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loan_count,
    SUM(loan_amount)::numeric(18,2) AS funded_amount,
    ROUND(100 * AVG(charged_off_flag) FILTER (WHERE is_closed_loan), 2) AS charge_off_rate_closed
FROM vw_loan_clean
GROUP BY term_months
ORDER BY term_months;

-- D) Monthly originations
SELECT 
    DATE_TRUNC('month', issue_date)::date AS issue_month,
    COUNT(*) AS loan_count,
    SUM(loan_amount)::numeric(18,2) AS funded_amount,
    AVG(loan_amount)::numeric(18,2) AS average_loan_amount
FROM vw_loan_clean
GROUP BY 1
ORDER BY 1;

-- E) Purpose segments: order by volume and show sample size with risk rate
SELECT
    purpose,
    COUNT(*) AS loan_count,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loan_count,
    SUM(loan_amount) AS funded_amount,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate_closed
FROM public.vw_loan_clean
GROUP BY purpose
ORDER BY funded_amount DESC;

-- F) Loan status
SELECT
    loan_status,
    COUNT(*) AS loan_count,
    SUM(loan_amount) AS funded_amount,
    AVG(loan_amount) AS average_loan_amount,
    SUM(total_payment) AS reported_total_payment,
    ROUND(100 * AVG(interest_rate), 2) AS average_interest_rate
FROM vw_loan_clean
GROUP BY loan_status
ORDER BY loan_count DESC;

-- G) State
SELECT
    address_state,
    COUNT(*) AS loan_count,
    SUM(loan_amount) AS funded_amount,
    COUNT(*) FILTER (WHERE is_closed_loan) AS closed_loan_count,
    ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
        / NULLIF(COUNT(*) FILTER (WHERE is_closed_loan), 0), 2) AS charge_off_rate_closed
FROM vw_loan_clean
GROUP BY address_state
ORDER BY funded_amount DESC;