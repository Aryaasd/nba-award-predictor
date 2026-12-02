# NBA Award Predictor — Database Handoff (Aryan)

Dec 2, 2026 · Aryan Patel

## Summary

Aryan owns the database layer: he loads the Kaggle data into PostgreSQL and hands Darsh and Veer two clean, one-row-per-player tables (one for MVP, one for DPOY) that they can model from directly. Everything downstream reads from these tables, so they come first.

The tables also settle the TA's two questions: how traded players are counted and how players with no votes are included.

**Status:** the database work is done and pushed to [github.com/Aryaasd/nba-award-predictor](https://github.com/Aryaasd/nba-award-predictor). The two modeling files are in `data/processed/`.

## What Aryan builds

Done and pushed. The database is `nba_awards` in PostgreSQL 14, built with plain SQL files run through `psql`.

| File | What it does |
| --- | --- |
| `db/schema.sql` | Drops and recreates the 4 base tables |
| `db/load_data.sql` | Loads the Kaggle CSVs with `\copy`, removes bad rows, adds primary keys, builds `players` and `teams`, adds foreign keys |
| `db/views.sql` | 6 views: one row per player-season, team win %, qualified players, model population, MVP and DPOY populations |
| `db/quality_checks.sql` | 5 checks: duplicates, players per season, vote-getters dropped, missing team info, baseline leaders |
| `db/export.sql` | Writes `data/processed/mvp_data.csv` and `dpoy_data.csv` |

To rebuild from scratch, put the Kaggle CSVs in `data/raw/`, then run from the repo folder: `createdb nba_awards`, then `psql -d nba_awards -f` with `db/schema.sql`, `db/load_data.sql`, `db/views.sql`, `db/export.sql` in that order. `load_data.sql` only works on empty tables, so always run `schema.sql` first.

- [x] Install PostgreSQL and create the `nba_awards` database
- [x] Write and run `schema.sql`
- [x] Load the CSVs
- [x] Write the views and run the quality checks
- [x] Export the two CSVs
- [ ] Draw the ER diagram for the reports

## Database schema

Six tables, keyed by `player_id`, `team` and `season`. `season` is the year the season ends, as in the dataset (2016 = 2015-16). The data also includes the in-progress 2027 season; the views filter to 2016–2025.

| Table | One row per | Primary key | Rows | Source CSV |
| --- | --- | --- | --- | --- |
| `player_per_game` | player × team × season | `season`, `player_id`, `team` | 33,829 | Player Per Game |
| `player_advanced` | player × team × season | `season`, `player_id`, `team` | 33,829 | Advanced |
| `award_votes` | award × player × season (vote-getters only) | `season`, `award`, `player_id` | 3,464 | Player Award Shares |
| `team_seasons` | team × season | `season`, `team` | 1,848 | Team Summaries |
| `players` | player | `player_id` | 5,474 | built from `player_per_game` |
| `teams` | team abbreviation | `team` | 104 | built from `team_seasons` |

Foreign keys link `player_per_game`, `player_advanced` and `award_votes` to `players`, and `team_seasons` to `teams`. Two kinds of bad rows are removed during loading: 1 old award row with no `player_id`, and 90 "League Average" rows with no team.

## Data rules (answers the TA's comment)

The TA asked us to define how traded players and players with no votes are represented. These rules are built into `db/views.sql`, and `db/quality_checks.sql` confirms them.

| Question | Rule | Check result |
| --- | --- | --- |
| Traded mid-season | Keep only the combined row (`2TM`, `3TM`, `4TM`, `5TM`; this dataset has no `TOT`) and drop the per-team rows. | 0 duplicate player-seasons |
| Team win % for a traded player | Games-weighted average of the win % of each team he played for. | Example: Luka Dončić 2025 (DAL + LAL) = 0.551 |
| Players with no votes | Every qualified player is included; anyone missing from `award_votes` gets a vote share of 0 (`LEFT JOIN` + `COALESCE`). Done separately for MVP and DPOY. | 0 players missing team info |
| Who qualifies | At least 50% of his team's games and at least 20 minutes per game. | 218–236 players per season |
| Vote-getters the filter drops | Counted, not added back. | 0 dropped, 2016–2025 |
| Actual top 3 | Rank by real vote share among players with votes, ties broken by `player_id`. | 2025 MVP: Gilgeous-Alexander, Jokić, Antetokounmpo |
| Baselines | Top points per game (MVP) and top steals + blocks per game (DPOY), qualified players only. | 2025 PPG leader: Gilgeous-Alexander, 32.7 |
| Train / test split | Seasons 2016–2020 = train, 2021–2025 = test. | 1,115 train rows, 1,138 test rows per award |

## What Darsh and Veer get

Two files in the repo, `data/processed/mvp_data.csv` and `data/processed/dpoy_data.csv`, each 2,253 rows: one per qualified player-season, 2016–2025. No PostgreSQL needed to use them; they are also the views `mvp_population` and `dpoy_population`.

| Column group | Columns | Used by |
| --- | --- | --- |
| IDs | `award`, `season`, `player_id`, `player`, `team`, `age`, `pos`, `split` (train/test) | Everyone |
| Target | `vote_share` (0 to 1; 0 = no votes), `is_winner`, `actual_rank` (empty = no votes) | Veer |
| Playing time | `g`, `gs`, `mp_per_game`, `team_games` | Darsh |
| Box score per game | `pts_per_game`, `trb_per_game`, `ast_per_game`, `stl_per_game`, `blk_per_game`, `drb_per_game`, `tov_per_game`, `fg_percent`, `x3p_percent`, `ft_percent` | Darsh, Veer |
| Advanced | `per`, `ts_percent`, `usg_percent`, `ows`, `dws`, `ws`, `ws_48`, `obpm`, `dbpm`, `bpm`, `vorp`, `stl_percent`, `blk_percent`, `drb_percent` | Darsh, Veer |
| Team | `team_win_pct` | Darsh, Veer |
| Baseline flag | `is_ppg_leader` (MVP file), `is_stocks_leader` (DPOY file) | Veer |

Both files have the same features; the MVP and DPOY models pick different ones. Some shooting percentages can be empty for players who took no shots of that type. Booleans are written as `t` / `f`.

**Darsh** takes these files and does the cleaning checks, missing-value handling, scaling and any extra features (for example per-36 stats). **Veer** trains Linear Regression and Random Forest on the `train` rows, predicts vote share for the `test` rows, ranks the players, and compares the predicted top 3 to `actual_rank`.

## Order of work

Steps 1 and 2 are done, so Darsh and Veer can start now from the exported CSVs.

1. **Aryan (done):** set up PostgreSQL, the schema and the data load.
2. **Aryan (done):** build the views, run the quality checks and export `mvp_data.csv` and `dpoy_data.csv`.
3. **Darsh (next):** clean the exported data and prepare the features.
4. **Veer:** train both models, predict the test seasons, and score them against the baselines.
5. **Everyone:** analyse the misses together and write the final report. Aryan writes the database and data-integration section.

For the interim report: the 5 SQL files, the quality-check output, an ER diagram and the data rules above, plus whatever model code exists by then.

## Open decisions

Confirm these as a team before the views are final.

- [ ] Is the qualification rule (at least 50% of games and 20 minutes per game) okay, or should it be stricter?
- [ ] Do the CSV files plus the views work for everyone, or should Veer query PostgreSQL directly from Python?
- [ ] Do we stick with 2016–2020 for training, or go back further (for example to 2006) for more winners to learn from?
- [ ] Which features beyond the ones listed should go in the export?
- [ ] Have Darsh and Veer accepted their GitHub collaborator invites?
