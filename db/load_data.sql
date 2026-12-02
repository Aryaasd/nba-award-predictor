\copy player_per_game FROM 'data/raw/Player Per Game.csv' WITH (FORMAT csv, HEADER true, NULL 'NA')
\copy player_advanced FROM 'data/raw/Advanced.csv' WITH (FORMAT csv, HEADER true, NULL 'NA')
\copy award_votes FROM 'data/raw/Player Award Shares.csv' WITH (FORMAT csv, HEADER true, NULL 'NA')
\copy team_seasons FROM 'data/raw/Team Summaries.csv' WITH (FORMAT csv, HEADER true, NULL 'NA')

DELETE FROM award_votes WHERE player_id IS NULL;
ALTER TABLE award_votes ADD PRIMARY KEY (season, award, player_id);

DELETE FROM team_seasons WHERE team IS NULL;
ALTER TABLE team_seasons ADD PRIMARY KEY (season, team);

CREATE TABLE players AS
SELECT player_id, MIN(player) AS player FROM player_per_game GROUP BY player_id;
ALTER TABLE players ADD PRIMARY KEY (player_id);

CREATE TABLE teams AS
SELECT DISTINCT ON (team) team, team_name FROM team_seasons ORDER BY team, season DESC;
ALTER TABLE teams ADD PRIMARY KEY (team);

ALTER TABLE player_per_game ADD FOREIGN KEY (player_id) REFERENCES players(player_id);
ALTER TABLE player_advanced ADD FOREIGN KEY (player_id) REFERENCES players(player_id);
ALTER TABLE award_votes     ADD FOREIGN KEY (player_id) REFERENCES players(player_id);
ALTER TABLE team_seasons    ADD FOREIGN KEY (team) REFERENCES teams(team);