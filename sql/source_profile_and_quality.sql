-- 1) Table size and date coverage
SELECT COUNT(*) AS row_count,
  COUNT(DISTINCT id) AS distinct_loan_ids,
  COUNT(DISTINCT member_id) AS distinct_member_ids,
  MIN(issue_date) AS first_issue_date,
  MAX(issue_date) AS last_issue_date,
  SUM(loan_amount)::numeric(18,2) AS total_funded_amount
FROM "Financial_loan";

-- 2) Exact duplicate loan IDs (expected: no rows)
SELECT id, COUNT(*) AS row_count
FROM "Financial_loan"
GROUP BY id
HAVING COUNT(*) > 1
ORDER BY row_count DESC, id;

-- 3) Missing values (NULL or blank) for every source column
SELECT
    col.key AS column_name,
    COUNT(*) FILTER (
        WHERE col.value IS NULL OR BTRIM(col.value) = ''
    ) AS missing_count
FROM "Financial_loan" AS f
CROSS JOIN LATERAL jsonb_each_text(to_jsonb(f)) AS col
GROUP BY col.key
ORDER BY missing_count DESC, column_name;

-- 4) Category domains and spelling variants
SELECT
    v.field,
    COALESCE(v.value, '<NULL>') AS value,
    COUNT(*) AS row_count
FROM public."Financial_loan" AS f
CROSS JOIN LATERAL (VALUES
    ('loan_status',         f.loan_status),
    ('grade',               f.grade),
    ('sub_grade',           f.sub_grade),
    ('term',                f.term),
    ('home_ownership',      f.home_ownership),
    ('verification_status', f.verification_status),
    ('application_type',    f.application_type)
) AS v(field, value)
GROUP BY v.field, v.value
ORDER BY v.field, row_count DESC;

-- 5) Numeric range scan
SELECT
    v.field,
    MIN(v.value) AS min_value,
    MAX(v.value) AS max_value,
    COUNT(*) FILTER (WHERE v.is_invalid) AS invalid_rows
FROM "Financial_loan" AS f
CROSS JOIN LATERAL (VALUES
    ('annual_income', f.annual_income::numeric, f.annual_income <= 0),
    ('dti',           f.dti::numeric,           f.dti < 0 OR f.dti > 1),
    ('installment',   f.installment::numeric,   f.installment <= 0),
    ('int_rate',      f.int_rate::numeric,      f.int_rate <= 0 OR f.int_rate >= 1),
    ('loan_amount',   f.loan_amount::numeric,   f.loan_amount <= 0),
    ('total_acc',     f.total_acc::numeric,     f.total_acc < 0),
    ('total_payment', f.total_payment::numeric, f.total_payment < 0)
) AS v(field, value, is_invalid)
GROUP BY v.field
ORDER BY v.field;

-- 6) Date and business rule exceptions. Review these
SELECT id, issue_date, last_credit_pull_date, last_payment_date, next_payment_date, loan_status
FROM "Financial_loan"
WHERE 
     (last_payment_date IS NOT NULL AND last_payment_date < issue_date)
  OR (last_credit_pull_date IS NOT NULL AND last_credit_pull_date < issue_date)
  OR (next_payment_date IS NOT NULL AND next_payment_date < issue_date)
  OR (loan_status IN ('Fully Paid', 'Charged Off') AND next_payment_date IS NOT NULL)
ORDER BY id;

-- 7) Grade/sub-grade consistency
SELECT id, grade, sub_grade
FROM "Financial_loan"
WHERE grade IS DISTINCT FROM LEFT(BTRIM(sub_grade), 1)
ORDER BY id;

--8) Check recorded installments against estimated monthly payments
WITH loan_terms AS (
    SELECT
        id,
        loan_amount,
        term,
        int_rate,
        installment,
        CASE
            WHEN BTRIM(term) ~ '^[0-9]+ months$'
            THEN NULLIF(SPLIT_PART(BTRIM(term), ' ', 1)::integer, 0)
        END AS months
    FROM "Financial_loan"
),
payment_estimates AS (
    SELECT *, int_rate / 12 AS monthly_rate,
        CASE
            WHEN months IS NULL THEN NULL
            WHEN int_rate = 0 THEN loan_amount / months::numeric
            WHEN int_rate > 0 THEN
                loan_amount * (int_rate / 12) / (1 - POWER(1 + int_rate / 12, -months))
        END AS estimated_installment
    FROM loan_terms
)
SELECT
    id,
    loan_amount,
    term,
    int_rate,
    installment,
    ROUND(estimated_installment::numeric, 2) AS estimated_installment
FROM payment_estimates
WHERE ABS(installment - estimated_installment) > 2
ORDER BY id;

-- 9) Status counts and funded amount
SELECT 
    loan_status, 
    COUNT(*) AS loan_count,
    SUM(loan_amount)::numeric(18,2) AS funded_amount,
    AVG(loan_amount)::numeric(18,2) AS average_loan_amount
FROM "Financial_loan"
GROUP BY loan_status
ORDER BY loan_count DESC;