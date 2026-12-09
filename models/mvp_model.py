import pandas as pd
from pathlib import Path
from sklearn.linear_model import LinearRegression
from sklearn.ensemble import RandomForestRegressor
from sklearn.preprocessing import StandardScaler

# Read Darsh's cleaned data.
folder = Path(__file__).resolve().parents[1]
data = pd.read_csv(folder / "data/processed/mvp_cleaned.csv")
data = data.sort_values(["season", "player_id"])

# Use the stats Darsh selected.
features = [
    "age", "g", "mp_per_game", "pts_per_game", "trb_per_game", "ast_per_game",
    "fg_percent", "x3p_percent", "ft_percent", "per", "ts_percent", "usg_percent",
    "ows", "ws", "ws_48", "obpm", "bpm", "vorp", "team_win_pct",
    "pts_per_36", "trb_per_36", "ast_per_36", "games_played_pct"
]

# Use the earlier seasons to train and the later seasons to test.
train = data[data["split"] == "train"].copy()
test = data[data["split"] == "test"].copy()
X_train = train[features]
X_test = test[features]
y_train = train["vote_share"]
assert data.duplicated(["season", "player_id"]).sum() == 0
assert data[features].isnull().sum().sum() == 0

# Scale the stats using only the training data.
scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)
X_test_scaled = scaler.transform(X_test)

# Create and train the two models, like in Lab 3.
linear_model = LinearRegression()
linear_model.fit(X_train_scaled, y_train)
forest_model = RandomForestRegressor(n_estimators=200, random_state=210)
forest_model.fit(X_train, y_train)

# Use one stat as a simple comparison. Fit it on training data for vote-share MAE.
baseline_model = LinearRegression(positive=True)
baseline_model.fit(train[["pts_per_game"]], y_train)

# Predict the training seasons so we can see how well the models fit them.
train["Linear Regression"] = linear_model.predict(X_train_scaled)
train["Random Forest"] = forest_model.predict(X_train)
train["PPG baseline"] = baseline_model.predict(train[["pts_per_game"]])

# Predict the separate test seasons for evaluation.py.
test["Linear Regression"] = linear_model.predict(X_test_scaled)
test["Random Forest"] = forest_model.predict(X_test)
test["PPG baseline"] = baseline_model.predict(test[["pts_per_game"]])

# Print training results only when we run this file directly.
if __name__ == "__main__":
    from evaluation import show_results
    show_results("MVP", train, "pts_per_game", "PPG baseline", training=True)
