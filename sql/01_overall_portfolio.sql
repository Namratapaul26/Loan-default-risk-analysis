-- Q1: Overall portfolio summary and default rate
WITH loan_level AS (
  SELECT
    loan_amnt,
    int_rate,
    CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END AS is_default,
    CASE
      WHEN loan_status = 'Charged Off'
      THEN GREATEST(loan_amnt - total_rec_prncp - recoveries, 0)
      ELSE 0
    END AS loss_amount
  FROM workspace.default.loans
)
SELECT
  COUNT(*)                              AS total_loans,
  SUM(is_default)                       AS defaults,
  ROUND(AVG(is_default) * 100, 2)       AS default_rate_pct,
  ROUND(SUM(loan_amnt), 0)              AS total_amount_lent,
  ROUND(SUM(loss_amount), 0)            AS total_loss,
  ROUND(SUM(loss_amount) / SUM(loan_amnt) * 100, 2) AS loss_rate_pct,
  ROUND(AVG(int_rate), 2)               AS avg_interest_rate
FROM loan_level;