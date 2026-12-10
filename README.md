# NBA Award Predictor

Rutgers CS 210 group project. We are using NBA player stats to predict vote shares and the top three finishers for MVP and Defensive Player of the Year (DPOY).

## Team

- Aryan Patel: database and SQL
- Darsh Jha: data cleaning, preparing stats, exploratory data analysis
- Veer Patel: models, checking results, and charts



## Setup (first time only)

The models read their data from a local PostgreSQL database called `nba_awards`, so the database has to be built before the Python code will run. Do these steps once, in order, from the project folder.

### 1. Install PostgreSQL

**Mac** (with [Homebrew](https://brew.sh)):

```bash
brew install postgresql@17
brew services start postgresql@17
```

**Windows:** install PostgreSQL 14 from [postgresql.org/download](https://www.postgresql.org/download/windows/) and remember the password you set for the `postgres` user. Add PostgreSQL's `bin` folder (for example `C:\Program Files\PostgreSQL\14\bin`) to your PATH so `psql` and `createdb` work in the terminal.

Check that it works:

```bash
psql --version
```

### 2. Download the raw data

Download the Kaggle dataset [NBA Stats (1947-present)](https://www.kaggle.com/datasets/sumitrodatta/nba-aba-baa-stats), unzip it, and put the CSV files in `data/raw/`. The database needs these four files, with these exact names:

- `data/raw/Player Per Game.csv`
- `data/raw/Advanced.csv`
- `data/raw/Player Award Shares.csv`
- `data/raw/Team Summaries.csv`

The raw files are not in Git because they are large.

### 3. Build the database

Run these from the project folder, in this order:

```bash
createdb nba_awards
psql -d nba_awards -f db/schema.sql
psql -d nba_awards -f db/load_data.sql
psql -d nba_awards -f db/views.sql
psql -d nba_awards -f db/features.sql
psql -d nba_awards -f db/predictions.sql
```

`load_data.sql` should print `COPY 33829`, `COPY 33829`, `COPY 3465`, `COPY 1938`, then `DELETE 1` and `DELETE 90`. To rebuild later, run the same commands again without `createdb`; `schema.sql` always starts from empty tables.

On Mac the code connects as your own user with no password, so no credentials are stored in the project. On Windows, add `-U postgres` to each `createdb`/`psql` command and set the connection in Python before running it:

```bash
set DATABASE_URL=postgresql+psycopg2://postgres:YOUR_PASSWORD@localhost/nba_awards
```

(In PowerShell use `$env:DATABASE_URL="postgresql+psycopg2://postgres:YOUR_PASSWORD@localhost/nba_awards"` instead.) Never commit your password.

### 4. Set up Python

Use a virtual environment so the packages don't conflict with your system Python:

**Mac:**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

**Windows:**

```bash
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```

Run `source .venv/bin/activate` (Mac) or `.venv\Scripts\activate` (Windows) again each time you open a new terminal.

### 5. Check that everything works

```bash
psql -d nba_awards -f db/quality_checks.sql
python models/evaluation.py
```

The quality checks should show 0 duplicates and 0 dropped vote-getters, and `evaluation.py` should end with `Saved results and charts in reports/model_results/`.

### Troubleshooting

| Error | Fix |
| --- | --- |
| `psql: command not found` / `createdb: command not found` | PostgreSQL is not installed or not on your PATH (step 1). |
| `connection to server ... failed` | PostgreSQL is not running. Mac: `brew services start postgresql@14`. Windows: start the "postgresql-x64-14" service. |
| `database "nba_awards" does not exist` | Run step 3. |
| `could not open file "data/raw/..."` | The raw CSVs are missing or named differently (step 2), or you are not in the project folder. |
| `relation "mvp_features" does not exist` | Run `db/views.sql` and `db/features.sql` (step 3). |
| `duplicate key value` or `already exists` during loading | Run `db/schema.sql` first, then `db/load_data.sql` again. |
| `ModuleNotFoundError: No module named 'sqlalchemy'` (or pandas) | Activate the virtual environment and run `pip install -r requirements.txt` (step 4). |
| `externally-managed-environment` when installing | You are using the system Python; create and activate the virtual environment first (step 4). |

The schema is shown in `reports/figures/er_diagram.png`. `db/analysis_queries.sql` has the SQL analysis queries.

## How to run

With the database built and the virtual environment active, to see predictions for the test seasons (2021-2025), run:

```bash
python3 models/evaluation.py
```

To see how each model fits the seasons it trained on (2016-2020), run:

```bash
python3 models/mvp_model.py
python3 models/dpoy_model.py
```

The two award files print training results only. The models have already seen these seasons, so those scores don't tell us how well they predict new seasons. These commands don't change the saved results.

`evaluation.py` trains both awards on 2016-2020, prints predictions for the separate 2021-2025 test seasons, and saves the results. Each command trains from scratch, so you don't need to run the award files before running evaluation.

The terminal shows the actual and predicted top three for each season, plus a short score summary.

To generate the exploratory data analysis charts, run:

```bash
python3 models/plot.py
```

This script generates two visualizations comparing team win percentage and award vote share for MVP and DPOY. The charts are saved in `reports/eda_results/`.

## Files

- `db/`: database setup, loading, checks, and exports
- `data/processed/`: the original exports and Darsh's cleaned CSVs
- `notebooks/preprocessing.ipynb`: data cleaning and preparing stats
- `models/mvp_model.py`: trains MVP models and prints results for 2016-2020
- `models/dpoy_model.py`: trains DPOY models and prints results for 2016-2020
- `models/evaluation.py`: prints test predictions for 2021-2025 and saves the CSVs and charts
- `models/plot.py`: generates exploratory data analysis charts
- `reports/eda_results/`: contains scatterplots and a grouped bar chart comparing team success and award vote share
- `reports/model_results/`: predictions, scores, feature importance, and charts
- `models/database.py`: connects to PostgreSQL, loads model data and saves predictions
- `db/features.sql`: engineered features as views
- `db/predictions.sql`: table for model predictions
- `db/analysis_queries.sql`: advanced SQL queries on results and award winners


The code uses Pandas to read and organize data, scikit-learn to train models, and Matplotlib to draw charts. `Path` is built into Python and helps find the project files. Each award file runs from top to bottom. One shared function in `evaluation.py` calculates and prints the results.

## What the models do

We use Linear Regression and Random Forest to predict MVP and DPOY vote shares. A vote share shows how many voting points a player received out of the most they could receive.

The models learn from 2016-2020. We then use them to predict 2021-2025 and compare their picks with the real results. We save the top 10 players for each season and show the predicted and actual top three.

We also compare the models with two simple ways of ranking players: points per game for MVP, and steals plus blocks per game for DPOY.

We check four things:

- **MAE:** how far the predicted vote shares are from the real ones. Lower is better. We report it for all test players, actual vote-getters, and each method's predicted top 10 per season. The top-10 score averages the picks across all five test seasons. Each method can pick different players.
- **Winner accuracy:** how often we picked the right winner.
- **Winner in the top three:** how often the real winner was among our three picks.
- **Top-three overlap:** how many of our three picks matched the real top three. Two correct picks out of three is 67%.

These checks are in our proposal. The models use player stats to make predictions. They don't get the test seasons' voting results as hints.

We use Random Forest's built-in importance scores to show the top 10 stats for MVP and DPOY.

For DPOY, we compare our picks with the actual votes and look at the stats of players we picked incorrectly or missed.

## Results

Run `evaluation.py` to save these files in `reports/model_results/`:

- `top_10.csv`: the top 10 picks for each award, model, and test season, with predicted and real vote shares
- `top_three.csv`: our top three picks next to the real top three
- `metrics.csv`: overall MAE, vote-getter MAE, predicted top-10 MAE, and the three ranking scores
- `mvp_feature_importance.png` and `dpoy_feature_importance.png`: top 10 stats for Random Forest, with one chart per award
- `mvp_comparison.png` and `dpoy_comparison.png`: charts comparing the models with the simple picks

Running evaluation again replaces the old results. The two award files only print training results.

We only test on five seasons, so one more correct winner changes accuracy by 20 percentage points. Most players get no votes, so we look at all four scores to judge the models.

## Exploratory Data Analysis

We created two visualizations to explore the relationship between team success and award voting for MVP and DPOY.

- `team_win_scatterplot.png`: shows the relationship between team win percentage and individual player vote share. The correlations are 0.171 for MVP and 0.146 for DPOY, indicating a weak positive relationship.
- `team_win_vs_vote_share.png`: compares average vote share across five team win percentage ranges. Players on teams winning at least 70% of their games averaged 5.96% MVP vote share and 5.40% DPOY vote share.

The results suggest that team success is associated with award voting, but individual player performance and other factors are also important.

Both visualizations are saved in `reports/eda_results/`.

## Data source

We use Sumitro Datta's "NBA Stats (1947-present)" dataset from Kaggle. The cleaned data is included in the repo. The original CSVs go in `data/raw/` and aren't included in Git.
