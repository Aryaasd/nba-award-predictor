DROP TABLE IF EXISTS model_predictions;

CREATE TABLE model_predictions (
    award TEXT NOT NULL,
    season INTEGER NOT NULL,
    player_id TEXT NOT NULL REFERENCES players(player_id),
    model TEXT NOT NULL,
    predicted_share DOUBLE PRECISION NOT NULL CHECK (predicted_share BETWEEN 0 AND 1),
    PRIMARY KEY (award, season, player_id, model)
);