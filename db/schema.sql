
-- NBA Award Predictor: database schema (Aryan Patel)
-- Drops and recreates all tables so this file can be rerun safely

DROP TABLE IF EXISTS award_votes, player_advanced, player_per_game, team_seasons, players, teams CASCADE;


-- Per-game stats: one row per player, team, and season
-- Traded players have one row per team plus a combined row (2TM, 3TM, ...)

CREATE TABLE player_per_game (
    season INT NOT NULL, lg TEXT NOT NULL, player TEXT NOT NULL, player_id TEXT NOT NULL,
    age INT, team TEXT NOT NULL, pos TEXT, g INT, gs INT,
    mp_per_game NUMERIC, fg_per_game NUMERIC, fga_per_game NUMERIC, fg_percent NUMERIC,
    x3p_per_game NUMERIC, x3pa_per_game NUMERIC, x3p_percent NUMERIC,
    x2p_per_game NUMERIC, x2pa_per_game NUMERIC, x2p_percent NUMERIC, e_fg_percent NUMERIC,
    ft_per_game NUMERIC, fta_per_game NUMERIC, ft_percent NUMERIC,
    orb_per_game NUMERIC, drb_per_game NUMERIC, trb_per_game NUMERIC, ast_per_game NUMERIC,
    stl_per_game NUMERIC, blk_per_game NUMERIC, tov_per_game NUMERIC, pf_per_game NUMERIC, pts_per_game NUMERIC,
    PRIMARY KEY (season, player_id, team)
);


-- Advanced stats (PER, win shares, DWS, BPM, VORP), same rows as player_per_game

CREATE TABLE player_advanced (
    season INT NOT NULL, lg TEXT NOT NULL, player TEXT NOT NULL, player_id TEXT NOT NULL,
    age INT, team TEXT NOT NULL, pos TEXT, g INT, gs INT, mp INT,
    per NUMERIC, ts_percent NUMERIC, x3p_ar NUMERIC, f_tr NUMERIC,
    orb_percent NUMERIC, drb_percent NUMERIC, trb_percent NUMERIC, ast_percent NUMERIC,
    stl_percent NUMERIC, blk_percent NUMERIC, tov_percent NUMERIC, usg_percent NUMERIC,
    ows NUMERIC, dws NUMERIC, ws NUMERIC, ws_48 NUMERIC, obpm NUMERIC, dbpm NUMERIC, bpm NUMERIC, vorp NUMERIC,
    PRIMARY KEY (season, player_id, team)
);


-- Award voting results: only players who received votes appear here
-- No primary key yet: one old row has no player_id, it is removed during loading

CREATE TABLE award_votes (
    season INT NOT NULL, award TEXT NOT NULL, player TEXT NOT NULL, player_id TEXT,
    age INT, first NUMERIC, pts_won NUMERIC, pts_max NUMERIC,
    share NUMERIC CHECK (share BETWEEN 0 AND 1), winner BOOLEAN
);

-- Team records per season (wins, losses), used for team win %
-- Primary key added after loading, once the "League Average" row is removed

CREATE TABLE team_seasons (
    season INT NOT NULL, lg TEXT NOT NULL, team_name TEXT NOT NULL, team TEXT,
    playoffs BOOLEAN, age NUMERIC, w INT, l INT, pw INT, pl INT, mov NUMERIC, sos NUMERIC, srs NUMERIC,
    o_rtg NUMERIC, d_rtg NUMERIC, n_rtg NUMERIC, pace NUMERIC, f_tr NUMERIC, x3p_ar NUMERIC,
    ts_percent NUMERIC, e_fg_percent NUMERIC, tov_percent NUMERIC, orb_percent NUMERIC, ft_fga NUMERIC,
    opp_e_fg_percent NUMERIC, opp_tov_percent NUMERIC, drb_percent NUMERIC, opp_ft_fga NUMERIC,
    arena TEXT, attend INT, attend_g INT
);