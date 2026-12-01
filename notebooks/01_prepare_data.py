"""
Step 2: Data preparation
- Keep only completed loans (Fully Paid / Charged Off) issued 2014-2016
- Keep only columns known at application time (+ outcome and loss columns)
- Sample 200,000 rows and save to data/
"""
import glob
import pandas as pd

# 1. Find the raw file anywhere inside data/
matches = glob.glob("data/**/accepted_2007_to_2018Q4.csv*", recursive=True)
if not matches:
    raise FileNotFoundError("Could not find accepted_2007_to_2018Q4.csv(.gz) inside the data folder")
path = matches[0]
print("Reading:", path)

# 2. Columns to keep
APPLICATION_COLS = [
    "loan_amnt", "term", "int_rate", "installment", "grade", "sub_grade",
    "emp_length", "home_ownership", "annual_inc", "verification_status",
    "issue_d", "purpose", "addr_state", "dti", "delinq_2yrs",
    "fico_range_low", "inq_last_6mths", "open_acc", "pub_rec",
    "revol_util", "total_acc", "earliest_cr_line",
]
OUTCOME_COLS = ["loan_status", "total_rec_prncp", "recoveries"]  # used only for target & $ loss, NOT for modelling
COLS = APPLICATION_COLS + OUTCOME_COLS

# 3. Read in chunks (the file is too big to load at once) and filter
kept = []
total_read = 0
for chunk in pd.read_csv(path, usecols=COLS, chunksize=250_000, low_memory=False):
    total_read += len(chunk)
    chunk = chunk[chunk["loan_status"].isin(["Fully Paid", "Charged Off"])]
    year = pd.to_datetime(chunk["issue_d"], format="%b-%Y", errors="coerce").dt.year
    chunk = chunk[year.between(2014, 2016)]
    kept.append(chunk)
    print(f"  read {total_read:,} rows ... kept so far {sum(len(c) for c in kept):,}")

df = pd.concat(kept, ignore_index=True)
print("\nTotal rows in raw file:", f"{total_read:,}")
print("Completed loans 2014-2016:", f"{len(df):,}")

# 4. Sample 200k rows (random, reproducible)
if len(df) > 200_000:
    df = df.sample(n=200_000, random_state=42).reset_index(drop=True)
print("Rows after sampling:", f"{len(df):,}")

# 5. Quick summary
df["issue_year"] = pd.to_datetime(df["issue_d"], format="%b-%Y").dt.year
print("\nLoans by issue year:\n", df["issue_year"].value_counts().sort_index())
print("\nLoan status:\n", df["loan_status"].value_counts())
print("\nDefault rate (Charged Off): {:.2%}".format((df["loan_status"] == "Charged Off").mean()))
print("\nShape:", df.shape)
print("\nMissing values (columns with any):\n", df.isna().sum()[lambda s: s > 0])

# 6. Save
df.drop(columns="issue_year").to_csv("data/loans_2014_2016_sample.csv", index=False)
print("\nSaved -> data/loans_2014_2016_sample.csv")