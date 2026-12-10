-- same formula as darsh's notebook
DROP VIEW IF EXISTS mvp_features, dpoy_features;

-- mvp features
CREATE VIEW mvp_features AS
SELECT p.*,
       p.pts_per_game::float8 * 36 / p.mp_per_game::float8 AS pts_per_36,
       p.trb_per_game::float8 * 36 / p.mp_per_game::float8 AS trb_per_36,
       p.ast_per_game::float8 * 36 / p.mp_per_game::float8 AS ast_per_36,
       p.stl_per_game::float8 * 36 / p.mp_per_game::float8 AS stl_per_36,
       p.blk_per_game::float8 * 36 / p.mp_per_game::float8 AS blk_per_36,
       p.stl_per_game::float8 + p.blk_per_game::float8 AS stocks_per_game,
       p.g::float8 / p.team_games AS games_played_pct
FROM mvp_population p;

-- dopy features
CREATE VIEW dpoy_features AS
SELECT p.*,
       p.pts_per_game::float8 * 36 / p.mp_per_game::float8 AS pts_per_36,
       p.trb_per_game::float8 * 36 / p.mp_per_game::float8 AS trb_per_36,
       p.ast_per_game::float8 * 36 / p.mp_per_game::float8 AS ast_per_36,
       p.stl_per_game::float8 * 36 / p.mp_per_game::float8 AS stl_per_36,
       p.blk_per_game::float8 * 36 / p.mp_per_game::float8 AS blk_per_36,
       p.stl_per_game::float8 + p.blk_per_game::float8 AS stocks_per_game,
       p.g::float8 / p.team_games AS games_played_pct
FROM dpoy_population p;