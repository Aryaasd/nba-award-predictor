-- Query 1: each model's top 3 picks per season vs actual finishes
WITH ranked AS (
    SELECT mp.award, mp.season, mp.model, mp.player_id, mp.predicted_share,
           RANK() OVER (PARTITION BY mp.award, mp.season, mp.model
                        ORDER BY mp.predicted_share DESC, mp.player_id) AS predicted_rank
    FROM model_predictions mp
)
SELECT r.award, r.season, r.model, r.predicted_rank, pop.player,
       ROUND(r.predicted_share::numeric, 3) AS predicted_share,
       pop.vote_share AS actual_share, pop.actual_rank
FROM ranked r
JOIN model_population pop
  ON pop.award = r.award AND pop.season = r.season AND pop.player_id = r.player_id
WHERE r.predicted_rank <= 3
ORDER BY r.award, r.season, r.model, r.predicted_rank;

-- Query 2: scores of each model in SQL 
WITH ranked AS (
    SELECT mp.award, mp.season, mp.model, mp.player_id,
           RANK() OVER (PARTITION BY mp.award, mp.season, mp.model
                        ORDER BY mp.predicted_share DESC, mp.player_id) AS predicted_rank
    FROM model_predictions mp
),
joined AS (
    SELECT r.*, pop.actual_rank
    FROM ranked r
    JOIN model_population pop
      ON pop.award = r.award AND pop.season = r.season AND pop.player_id = r.player_id
)
SELECT award, model,
       ROUND(100.0 * COUNT(*) FILTER (WHERE predicted_rank = 1 AND actual_rank = 1)
             / COUNT(DISTINCT season), 1) AS winner_accuracy_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE predicted_rank <= 3 AND actual_rank = 1)
             / COUNT(DISTINCT season), 1) AS winner_in_top_three_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE predicted_rank <= 3 AND actual_rank <= 3)
             / (3 * COUNT(DISTINCT season)), 1) AS top_three_overlap_pct
FROM joined
GROUP BY award, model
ORDER BY award, winner_accuracy_pct DESC, top_three_overlap_pct DESC;

-- Query 3: Random Forest's 10 biggest errors
SELECT mp.award, mp.season, mp.model, pop.player,
       ROUND(mp.predicted_share::numeric, 3) AS predicted_share,
       pop.vote_share AS actual_share,
       ROUND((mp.predicted_share - pop.vote_share)::numeric, 3) AS error
FROM model_predictions mp
JOIN model_population pop
  ON pop.award = mp.award AND pop.season = mp.season AND pop.player_id = mp.player_id
WHERE mp.model = 'Random Forest'
ORDER BY ABS(mp.predicted_share - pop.vote_share) DESC
LIMIT 10;

-- Query 4: percentile rank of each winner within season
WITH percentiles AS (
    SELECT award, season, player, is_winner,
           PERCENT_RANK() OVER (PARTITION BY award, season ORDER BY pts_per_game) AS pts_pct,
           PERCENT_RANK() OVER (PARTITION BY award, season ORDER BY vorp) AS vorp_pct,
           PERCENT_RANK() OVER (PARTITION BY award, season ORDER BY dws) AS dws_pct,
           PERCENT_RANK() OVER (PARTITION BY award, season ORDER BY stl_per_game + blk_per_game) AS stocks_pct,
           PERCENT_RANK() OVER (PARTITION BY award, season ORDER BY team_win_pct) AS team_win_pct_rank
    FROM model_population
)
SELECT award, season, player,
       ROUND(100 * pts_pct::numeric) AS pts, ROUND(100 * vorp_pct::numeric) AS vorp,
       ROUND(100 * dws_pct::numeric) AS dws, ROUND(100 * stocks_pct::numeric) AS stocks,
       ROUND(100 * team_win_pct_rank::numeric) AS team_win
FROM percentiles
WHERE is_winner
ORDER BY award, season;
