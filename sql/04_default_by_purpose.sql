-- Q5: Default rate by annual income band
WITH loan_level AS (
  SELECT
    CASE
      WHEN annual_inc <  40000  THEN '1. Under 40k'
      WHEN annual_inc <  60000  THEN '2. 40k-60k'
      WHEN annual_inc <  80000  THEN '3. 60k-80k'
      WHEN annual_inc < 100000  THEN '4. 80k-100k'
      WHEN annual_inc < 150000  THEN '5. 100k-150k'
      ELSE                           '6. 150k+'
    END AS income_band,
    loan_amnt,
    CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END AS is_default,
    CASE
      WHEN loan_status = 'Charged Off'
      THEN GREATEST(loan_amnt - total_rec_prncp - recoveries, 0)
      ELSE 0
    END AS loss_amount
  FROM workspace.default.loans
)
SELECT
  income_band,
  COUNT(*)                                             AS loans,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)   AS pct_of_portfolio,
  ROUND(AVG(is_default) * 100, 2)                      AS default_rate_pct,
  ROUND(AVG(is_default) * 100
        - SUM(SUM(is_default)) OVER () * 100.0 / SUM(COUNT(*)) OVER (), 2) AS vs_overall_pct_points,
  ROUND(AVG(loan_amnt), 0)                             AS avg_loan_amount,
  ROUND(SUM(loss_amount) * 100.0 / SUM(SUM(loss_amount)) OVER (), 2) AS pct_of_total_loss
FROM loan_level
GROUP BY income_band
ORDER BY income_band;