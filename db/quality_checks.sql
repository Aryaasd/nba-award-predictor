-- 1. each player-season appears once
SELECT season, player_id, COUNT(*) FROM player_season GROUP BY 1,2 HAVING COUNT(*) > 1;
-- 2. players per season in the population
SELECT season, split, COUNT(*) AS qualified FROM qualified_players GROUP BY 1,2 ORDER BY 1;
-- 3. vote-getters dropped by the qualification filter
SELECT v.award, v.season, v.player, v.share
FROM award_votes v
WHERE v.award IN ('nba mvp','nba dpoy') AND v.season BETWEEN 2016 AND 2025
  AND NOT EXISTS (SELECT 1 FROM qualified_players q WHERE q.season = v.season AND q.player_id = v.player_id)
ORDER BY v.share DESC;
-- 4. players with no team context (missing join)
SELECT COUNT(*) FROM player_season ps
WHERE NOT EXISTS (SELECT 1 FROM player_team_context c WHERE c.season = ps.season AND c.player_id = ps.player_id);
-- 5. baseline leaders
SELECT season, player, pts_per_game FROM mvp_population WHERE is_ppg_leader ORDER BY season;
