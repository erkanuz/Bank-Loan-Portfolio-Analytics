CREATE OR REPLACE VIEW public.vw_loan_clean AS
SELECT
    id AS loan_id,
    member_id,
    UPPER(BTRIM(address_state)) AS address_state,
    UPPER(BTRIM(application_type)) AS application_type,
    NULLIF(BTRIM(emp_length), '') AS emp_length_raw,
    CASE
        WHEN BTRIM(emp_length) = '< 1 year' THEN 0
        WHEN BTRIM(emp_length) = '10+ years' THEN 10
        WHEN BTRIM(emp_length) ~ '^[0-9]+ years?$' THEN REGEXP_REPLACE(BTRIM(emp_length), '[^0-9]', '', 'g')::integer
        ELSE NULL
    END AS emp_years_min,
    grade,
    sub_grade,
    UPPER(BTRIM(home_ownership)) AS home_ownership,
    issue_date,
    last_credit_pull_date,
    last_payment_date,
    next_payment_date,
    BTRIM(loan_status) AS loan_status,
    CASE WHEN BTRIM(loan_status) IN ('Fully Paid', 'Charged Off') THEN TRUE ELSE FALSE END AS is_closed_loan,
    CASE WHEN BTRIM(loan_status) = 'Charged Off' THEN 1 ELSE 0 END AS charged_off_flag,
    CASE WHEN BTRIM(loan_status) = 'Fully Paid' THEN 1 ELSE 0 END AS fully_paid_flag,
    CASE WHEN BTRIM(loan_status) = 'Current' THEN 1 ELSE 0 END AS current_flag,
    CASE
        WHEN LOWER(BTRIM(purpose)) = 'debt consolidation' THEN 'Debt consolidation'
        WHEN LOWER(BTRIM(purpose)) = 'credit card' THEN 'Credit card'
        ELSE INITCAP(BTRIM(purpose))
    END AS purpose,
    CASE
        WHEN BTRIM(term) ~ '^[0-9]+ months$' THEN REGEXP_REPLACE(BTRIM(term), '[^0-9]', '', 'g')::integer
        ELSE NULL
    END AS term_months,
    BTRIM(verification_status) AS verification_status,
    annual_income::numeric(18,2) AS annual_income,
    dti::numeric(10,6) AS dti_ratio,
    installment::numeric(18,2) AS installment,
    int_rate::numeric(10,6) AS interest_rate,
    loan_amount::numeric(18,2) AS loan_amount,
    total_acc,
    total_payment::numeric(18,2) AS total_payment
FROM "Financial_loan";