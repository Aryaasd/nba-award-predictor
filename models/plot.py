import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path

# Set up file paths
ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "processed"
OUTPUT = ROOT / "reports" / "eda_results"

OUTPUT.mkdir(parents=True, exist_ok=True)


# Load cleaned datasets
def load_data():
    mvp = pd.read_csv(DATA / "mvp_cleaned.csv")
    dpoy = pd.read_csv(DATA / "dpoy_cleaned.csv")
    return mvp, dpoy


# Plot 1: Team win percentage vs. individual vote share
def plot_team_win_scatterplot(mvp, dpoy):
    fig, axes = plt.subplots(1, 2, figsize=(12, 5))

    for ax, df, award in zip(axes, [mvp, dpoy], ["MVP", "DPOY"]):
        correlation = df["team_win_pct"].corr(df["vote_share"])

        ax.scatter(
            df["team_win_pct"],
            df["vote_share"],
            alpha=0.4,
            s=15
        )

        ax.set_title(f"{award}: Team Success vs. Vote Share")
        ax.set_xlabel("Team Win Percentage (0-1)")
        ax.set_ylabel("Vote Share")

        print(f"{award} correlation: {correlation:.3f}")

    plt.tight_layout()
    plt.savefig(OUTPUT / "team_win_scatterplot.png", dpi=300)
    plt.close()


# Plot 2: Average vote share by team win percentage
def plot_team_win_vs_vote_share(mvp, dpoy):
    bins = [0, 0.4, 0.5, 0.6, 0.7, 1.01]
    labels = ["<40%", "40-50%", "50-60%", "60-70%", "70%+"]

    results = {}

    for df, award in [(mvp, "MVP"), (dpoy, "DPOY")]:
        win_groups = pd.cut(
            df["team_win_pct"],
            bins=bins,
            labels=labels,
            right=False
        )

        results[award] = df.groupby(
            win_groups, observed=False
        )["vote_share"].mean() * 100

    averages = pd.DataFrame(results)

    ax = averages.plot(
        kind="bar",
        figsize=(10, 6),
        color=["steelblue", "darkorange"],
        width=0.75
    )

    ax.set_title("Average Award Vote Share by Team Win Percentage")
    ax.set_xlabel("Team Win Percentage")
    ax.set_ylabel("Average Vote Share (%)")
    ax.tick_params(axis="x", rotation=0)
    ax.legend(title="Award")

    for container in ax.containers:
        ax.bar_label(container, fmt="%.2f%%", padding=3)

    ax.margins(y=0.15)

    plt.tight_layout()
    plt.savefig(OUTPUT / "team_win_vs_vote_share.png", dpi=300)
    plt.close()

    print(averages.round(3))


# Run both plotting functions
def main():
    mvp, dpoy = load_data()

    plot_team_win_scatterplot(mvp, dpoy)
    plot_team_win_vs_vote_share(mvp, dpoy)

    print("EDA plots saved successfully.")


if __name__ == "__main__":
    main()