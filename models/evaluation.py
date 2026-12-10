import pandas as pd
# Save charts without opening a window.
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from pathlib import Path


# Both award files use this function to print the same kind of results.
def show_results(award, data, baseline_stat, baseline_name, training=False):
    metrics = []
    top_ten = []
    comparisons = []
    seasons = sorted(data["season"].unique())
    models = ["Linear Regression", "Random Forest", baseline_name]

    for model in models:
        players = data.copy()
        players["predicted_share"] = players[model].clip(0, 1)
        players["score"] = players[model]
        if model == baseline_name:
            players["score"] = players[baseline_stat]

        # MAE is the total prediction error divided by the number of players.
        players["absolute_error"] = (players["vote_share"] - players["predicted_share"]).abs()
        mae = players["absolute_error"].mean()
        voters = players[players["vote_share"] > 0]
        voter_mae = voters["absolute_error"].mean()
        assert len(voters) > 0 and (voters["vote_share"] > 0).all()
        top_ten_errors = []

        correct_winners = 0
        winners_in_top_three = 0
        correct_players = 0
        for season in seasons:
            season_players = players[players["season"] == season]
            actual = season_players.sort_values("actual_rank").head(3)
            # Player ID settles ties, matching the database rule.
            ranked = season_players.sort_values(["score", "player_id"], ascending=[False, True])
            predicted = ranked.head(3)
            winner = actual["player_id"].iloc[0]

            if predicted["player_id"].iloc[0] == winner:
                correct_winners += 1
            if winner in predicted["player_id"].values:
                winners_in_top_three += 1
            overlap = 0
            for player in predicted["player_id"]:
                if player in actual["player_id"].values:
                    overlap += 1
            correct_players += overlap

            comparisons.append({
                "award": award, "season": season, "model": model,
                "predicted_top_three": " | ".join(predicted["player"]),
                "actual_top_three": " | ".join(actual["player"]),
                "correct_players": overlap
            })

            # Use the same ten rows for the prediction report and MAE.
            ranked = ranked.head(10)
            assert len(ranked) == 10
            top_ten_errors.extend(ranked["absolute_error"])
            for i in range(len(ranked)):
                top_ten.append({
                    "award": award, "season": season, "model": model, "rank": i + 1,
                    "player": ranked["player"].iloc[i],
                    "predicted_share": ranked["predicted_share"].iloc[i],
                    "actual_share": ranked["vote_share"].iloc[i]
                })

        top_ten_mae = sum(top_ten_errors) / len(top_ten_errors)

        metrics.append({
            "award": award, "model": model, "mae": mae,
            "mae_vote_getters": voter_mae, "mae_top_10": top_ten_mae,
            "winner_accuracy_pct": correct_winners / len(seasons) * 100,
            "winner_in_top_three_pct": winners_in_top_three / len(seasons) * 100,
            "top_three_overlap_pct": correct_players / (len(seasons) * 3) * 100
        })

    if training:
        print("\n" + award + " - training results for 2016-2020")
        print("The models have already seen these seasons. Run evaluation.py to test new seasons.")
    else:
        print("\n" + award + " - test predictions for 2021-2025")
    for season in seasons:
        print()
        actual_printed = False
        for row in comparisons:
            if row["season"] == season:
                if not actual_printed:
                    print(str(season) + " actual:", row["actual_top_three"])
                    actual_printed = True
                print("  " + row["model"] + ":", row["predicted_top_three"],
                      "(" + str(row["correct_players"]) + "/3)")

    print("\n" + award + " summary:")
    for row in metrics:
        print("  " + row["model"] + ": MAE", round(row["mae"], 4),
              "| vote-getter MAE", round(row["mae_vote_getters"], 4),
              "| top-10 MAE", round(row["mae_top_10"], 4),
              "| winner", str(round(row["winner_accuracy_pct"])) + "%",
              "| winner in top three", str(round(row["winner_in_top_three_pct"])) + "%",
              "| top-three overlap", str(round(row["top_three_overlap_pct"])) + "%")
    return metrics, top_ten, comparisons


if __name__ == "__main__":
    # Importing each award file runs its training and prediction steps.
    import mvp_model
    import dpoy_model

    mvp_metrics, mvp_top_ten, mvp_top_three = show_results(
        "MVP", mvp_model.test, "pts_per_game", "PPG baseline")
    dpoy_metrics, dpoy_top_ten, dpoy_top_three = show_results(
        "DPOY", dpoy_model.test, "stocks_per_game", "Steals + blocks baseline")

    # Save the test results for both awards.
    folder = Path(__file__).resolve().parents[1] / "reports/model_results"
    folder.mkdir(parents=True, exist_ok=True)
    metrics = pd.DataFrame(mvp_metrics + dpoy_metrics)
    pd.DataFrame(mvp_top_ten + dpoy_top_ten).round(4).to_csv(folder / "top_10.csv", index=False)
    pd.DataFrame(mvp_top_three + dpoy_top_three).to_csv(folder / "top_three.csv", index=False)
    metrics.round(4).to_csv(folder / "metrics.csv", index=False)




    # Save every test prediction into PostgreSQL
    from database import save_predictions
    predictions = []
    awards = [("nba mvp", mvp_model, "PPG baseline"),
              ("nba dpoy", dpoy_model, "Steals + blocks baseline")]
    for award, award_model, baseline_name in awards:
        for model in ["Linear Regression", "Random Forest", baseline_name]:
            part = award_model.test[["season", "player_id"]].copy()
            part["award"] = award
            part["model"] = model
            part["predicted_share"] = award_model.test[model].clip(0, 1)
            predictions.append(part)
    save_predictions(pd.concat(predictions))
    print("Saved predictions to the model_predictions table")



    # Make a bar chart for each award, like the chart in Lab 3.
    for award in ["MVP", "DPOY"]:
        summary = metrics[metrics["award"] == award]
        chart = pd.DataFrame({
            "Picked the winner": summary["winner_accuracy_pct"].tolist(),
            "Matched the top three": summary["top_three_overlap_pct"].tolist()
        }, index=summary["model"].tolist())
        ax = chart.plot(kind="bar", figsize=(9, 5), rot=0, color=["steelblue", "darkorange"])
        for bars in ax.containers:
            labels = []
            for bar in bars:
                labels.append(str(round(bar.get_height())) + "%")
            ax.bar_label(bars, labels=labels, padding=3)
        plt.title(award + ": results for 2021-2025")
        plt.ylabel("Correct predictions")
        plt.ylim(0, 116)
        plt.yticks([0, 20, 40, 60, 80, 100], ["0%", "20%", "40%", "60%", "80%", "100%"])
        plt.legend(loc="upper center", ncol=2, frameon=False)
        plt.figtext(.5, .02, "Top three: 2 correct players out of 3 counts as 67%.", ha="center")
        plt.tight_layout(rect=[0, .05, 1, 1])
        plt.savefig(folder / (award.lower() + "_comparison.png"), dpi=160)
        plt.close()

    # Plot the ten highest importance scores from each fitted forest.
    for award, award_model in [("MVP", mvp_model), ("DPOY", dpoy_model)]:
        importance = pd.DataFrame({
            "feature": award_model.features,
            "score": award_model.forest_model.feature_importances_
        })
        top = importance.sort_values(["score", "feature"], ascending=[False, True]).head(10)

        fig, ax = plt.subplots(figsize=(8, 5))
        ax.barh(top["feature"], top["score"], color="steelblue")
        ax.invert_yaxis()
        ax.set_title(award + " - Random Forest top 10 features")
        ax.set_xlabel("Feature importance")
        fig.tight_layout()
        fig.savefig(folder / (award.lower() + "_feature_importance.png"), dpi=160)
        plt.close(fig)

    print("\nSaved results and charts in reports/model_results/")
