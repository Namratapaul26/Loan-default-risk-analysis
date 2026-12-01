# Loan Default Risk Analysis & Approval Policy

A lender is losing money on loans that default. This project finds **which applicants are high-risk**, **what drives default**, and recommends an **approval cutoff** that cuts losses without turning away too many good customers.

**Tools:** Databricks SQL · Python (pandas, scipy, statsmodels, scikit-learn, matplotlib, seaborn) · Power BI · Git/GitHub

---

## Key results

| Metric | Result |
|---|---|
| Loans analysed | 200,000 (2014–2016, $2.91B lent) |
| Default rate | 20.74% |
| Credit losses | $395.5M (13.59% of money lent) |
| Highest-risk segments | 10 segments = ~12% of loans but ~36% of losses ($140.7M) |
| Model | Logistic regression, AUC 0.72 |
| Recommendation | Reject the riskiest 10% of applicants (risk score ≥ 0.722) |
| Impact | Avoids 32% of losses ($25.1M on 40,000 test loans, ~$125M at portfolio scale) while rejecting only 6.5% of good borrowers |

---

## Data

- **Source:** [Lending Club loan data on Kaggle](https://www.kaggle.com/datasets/wordsforthewise/lending-club) (`accepted_2007_to_2018Q4.csv.gz`)
- **Scope:** completed loans only (Fully Paid or Charged Off) issued 2014–2016, so every outcome is final
- **Sample:** 200,000 loans, 22 columns known at application time, plus the outcome and recovery columns used only to calculate dollar losses
- The raw data is not stored in this repo. See [`data/README.md`](data/README.md) for how to download it.

---

## Approach

1. **Data preparation** (`notebooks/01_prepare_data.py`): read the 1.6 GB file in chunks, filtered, sampled 200,000 loans, and loaded them into Databricks.
2. **SQL analysis** (`sql/`): 10 queries using CTEs and window functions (`RANK`, `DENSE_RANK`, `LAG`, `SUM() OVER`) covering the overall default rate, grade, term, purpose, income, home ownership, state, vintage trends and the top 10 riskiest segments.
3. **Cleaning** (`notebooks/02_cleaning.ipynb`): median imputation, a missing-value flag, 1st/99th-percentile capping, new features (`loan_to_income`, `credit_history_yrs`), encoding, and removal of outcome-leaking columns.
4. **EDA** (`notebooks/03_eda.ipynb`): distributions, default-rate charts, correlation matrix and a VIF check for multicollinearity.
5. **Hypothesis tests** (`notebooks/04_hypothesis_tests.ipynb`): chi-square, Welch t-test and ANOVA, each with effect sizes.
6. **Modelling and business recommendation** (`notebooks/05_modelling.ipynb`): logistic regression vs decision tree, top risk drivers, risk bands and a cutoff scenario simulation.
7. **Dashboard** (`dashboard/`): 2-page Power BI report (in progress).

---

## Key findings

**1. The lender's grade works, but pricing doesn't cover the risk.**
Default rises from **6.16% (grade A) to 52.62% (grade G)**. Interest rates rise too (7.01% → 27.26%), but defaults rise faster. Grades E–G are ~10% of loans and ~29% of losses.

**2. 60-month loans are much riskier.**
They default **2.2× as often** as 36-month loans (35.29% vs 16.18%) and cause **58% of losses** from 24% of loans.

**3. Risk concentrates in a few segments.**
The 10 riskiest grade × term × purpose segments (all grades D–G, 9 of 10 on 60-month terms) are ~12% of loans but ~36% of losses. The riskiest, G-grade 60-month debt consolidation, defaults at **55.23%**.

**4. Borrower finances matter.**
- FICO under 670 defaults **3.4×** more than 760+ (26.40% vs 7.82%).
- Borrowing more than ~31% of yearly income defaults **2.2×** more than under ~11% (29.95% vs 13.85%).
- Leaving employment length blank signals risk (27.63% vs 20.31% default).

**5. Data limitation found and handled: maturity bias.**
The vintage chart showed a jump in 2016, but many 2016 loans hadn't finished when the data ends, so defaults were over-represented. Fully matured 36-month loans from 2014–2015 give a clean benchmark default rate of ~14.3%.

---

## Statistical tests

| Test | Question | Result | Effect size |
|---|---|---|---|
| Chi-square | Is loan purpose linked to default? | Yes (p ≈ 1.8e-125) | Weak (Cramér's V 0.055) |
| Welch t-test | Do defaulters have higher debt-to-income? | Yes (20.48 vs 18.08) | Small (Cohen's d 0.283) |
| ANOVA | Do interest rates differ by grade? | Yes | Very large (grade explains 92.7%) |

With 200,000 rows almost every difference is significant, so effect sizes were used to judge business importance.

---

## Model

| Metric (40,000 unseen test loans) | Logistic regression | Decision tree |
|---|---|---|
| AUC | **0.720** | 0.708 |
| Precision | **34.29%** | 32.58% |
| Recall | 63.78% | 65.24% |
| Good customers wrongly flagged | **10,141** | 11,199 |

**Chosen model: logistic regression.** It ranks risk better, wrongly flags 1,058 fewer good customers, and every decision can be explained.

**Top 5 risk drivers:** grade (+52% odds per step), loan term (+33%), FICO score (−20%), renting (+18%), debt-to-income (+16%).

---

## Recommendation

| Risk band | Share of applicants | Default rate | Share of losses |
|---|---|---|---|
| Low | 40% | 8.93% | 11.91% |
| Medium | 40% | 22.19% | 37.46% |
| High | 20% | 41.46% | 50.63% |

**Cutoff scenarios (40,000 test loans):**

| Reject riskiest | Loss avoided | Good customers rejected | Net benefit* |
|---|---|---|---|
| 5% | $14.6M (18.6%) | 3.0% | $2.63M |
| **10%** | **$25.1M (32.0%)** | **6.5%** | **$2.36M** |
| 15% | $33.1M (42.2%) | 10.5% | $0.85M |
| 20% | $39.7M (50.6%) | 14.8% | −$1.21M |

*Net benefit = loss avoided − interest given up on rejected good loans (a conservative, upper-bound estimate of that cost).

**Policy:**
- Risk score below 0.388: approve
- 0.388 – 0.722: approve; consider higher pricing or manual review above 0.622
- **0.722 and above (riskiest 10%): reject**

Rejecting beyond ~15% costs more in lost interest than it saves, so the riskier remainder should be repriced rather than declined.

---

## Dashboard

A 2-page interactive Power BI report: portfolio overview, and risk bands with an approval-cutoff what-if slider. *Screenshots coming soon.*

---

## Repository structure

```
├── data/          # Not uploaded – see data/README.md
├── sql/           # 10 Databricks SQL queries
├── notebooks/     # Data prep, cleaning, EDA, hypothesis tests, modelling
│   └── figures/   # Charts used in this README
├── dashboard/     # Power BI file, background designs, theme
└── requirements.txt
```

## How to run

```bash
python -m venv venv
venv\Scripts\activate          # Windows
pip install -r requirements.txt
python notebooks/01_prepare_data.py
```
Then open the notebooks in order (02 → 05).

## Limitations

- Default rates for 2016 loans and all 60-month loans are somewhat inflated by maturity bias.
- Interest forgone assumes every good loan runs to full term, so the true net benefit of the cutoff is likely higher.
- Portfolio-scale figures (~$125M) multiply the 20% test-set results by 5 and are estimates.

---

**Author:** Namrata Paul · [GitHub](https://github.com/Namratapaul26)
