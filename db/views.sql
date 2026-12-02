DROP VIEW IF EXISTS mvp_population, dpoy_population, model_population, qualified_players, player_team_context, player_season CASCADE;

-- One row per player-season (NBA, 2016-2025). 

CREATE VIEW player_season AS
SELECT pg.season, pg.player_id, pg.player, pg.team, pg.age, pg.pos, pg.g, pg.gs,
       pg.mp_per_game, pg.pts_per_game, pg.trb_per_game, pg.ast_per_game,
       pg.stl_per_game, pg.blk_per_game, pg.drb_per_game, pg.tov_per_game,
       pg.fg_percent, pg.x3p_percent, pg.ft_percent,
       adv.per, adv.ts_percent, adv.usg_percent, adv.ows, adv.dws, adv.ws, adv.ws_48,
       adv.obpm, adv.dbpm, adv.bpm, adv.vorp, adv.stl_percent, adv.blk_percent, adv.drb_percent
FROM player_per_game pg
JOIN player_advanced adv
  ON adv.season = pg.season AND adv.player_id = pg.player_id AND adv.team = pg.team
WHERE pg.lg = 'NBA'
  AND pg.season BETWEEN 2016 AND 2025
  AND (pg.team LIKE '_TM'
       OR NOT EXISTS (SELECT 1 FROM player_per_game c
                      WHERE c.season = pg.season AND c.player_id = pg.player_id
                        AND c.team LIKE '_TM'));

-- Team win % weighted by games played with each team (handles traded players)

CREATE VIEW player_team_context AS
SELECT pg.season, pg.player_id,
       SUM(pg.g * ts.w::numeric / (ts.w + ts.l)) / SUM(pg.g) AS team_win_pct,
       MAX(ts.w + ts.l) AS team_games
FROM player_per_game pg
JOIN team_seasons ts ON ts.season = pg.season AND ts.team = pg.team
WHERE pg.lg = 'NBA' AND pg.team NOT LIKE '_TM'
GROUP BY pg.season, pg.player_id;

-- Qualified = 50%+ of team games and 20+ minutes per game. Up to 2020 = train, 2021+ = test

CREATE VIEW qualified_players AS
SELECT ps.*, ctx.team_win_pct, ctx.team_games,
       CASE WHEN ps.season <= 2020 THEN 'train' ELSE 'test' END AS split
FROM player_season ps
JOIN player_team_context ctx ON ctx.season = ps.season AND ctx.player_id = ps.player_id
WHERE ps.g >= 0.5 * ctx.team_games
  AND ps.mp_per_game >= 20;

-- Every qualified player for MVP and DPOY. No votes = vote share 0

CREATE VIEW model_population AS
SELECT a.award, q.*,
       COALESCE(v.share, 0) AS vote_share,
       COALESCE(v.winner, FALSE) AS is_winner,
       CASE WHEN v.share > 0
            THEN RANK() OVER (PARTITION BY a.award, q.season
                              ORDER BY COALESCE(v.share, 0) DESC, q.player_id)
       END AS actual_rank
FROM qualified_players q
CROSS JOIN (VALUES ('nba mvp'), ('nba dpoy')) AS a(award)
LEFT JOIN award_votes v
  ON v.season = q.season AND v.player_id = q.player_id AND v.award = a.award;

-- MVP rows plus baseline flag: top scorer each season

CREATE VIEW mvp_population AS
SELECT *,
       ROW_NUMBER() OVER (PARTITION BY season ORDER BY pts_per_game DESC, player_id) = 1 AS is_ppg_leader
FROM model_population WHERE award = 'nba mvp';

-- DPOY rows plus baseline flag: top steals+blocks each season

CREATE VIEW dpoy_population AS
SELECT *,
       ROW_NUMBER() OVER (PARTITION BY season ORDER BY stl_per_game + blk_per_game DESC, player_id) = 1 AS is_stocks_leader
FROM model_population WHERE award = 'nba dpoy';
