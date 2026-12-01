-- Q8: Vintage analysis - default rate by issue quarter
WITH loan_level AS (
  SELECT
    TO_DATE(CONCAT('01-', issue_d), 'dd-MMM-yyyy') AS issue_date,
    loan_amnt,
    CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END AS is_default
  FROM workspace.default.loans
),
quarterly AS (
  SELECT
    CONCAT(YEAR(issue_date), '-Q', QUARTER(issue_date)) AS issue_quarter,
    COUNT(*)                         AS loans,
    ROUND(SUM(loan_amnt), 0)         AS amount_lent,
    ROUND(AVG(is_default) * 100, 2)  AS default_rate_pct
  FROM loan_level
  GROUP BY YEAR(issue_date), QUARTER(issue_date)
)
SELECT
  issue_quarter,
  loans,
  amount_lent,
  default_rate_pct,
  ROUND(default_rate_pct - LAG(default_rate_pct) OVER (ORDER BY issue_quarter), 2) AS change_vs_prev_qtr
FROM quarterly
ORDER BY issue_quarter;