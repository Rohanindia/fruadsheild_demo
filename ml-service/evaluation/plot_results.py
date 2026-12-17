"""
Draw evaluation/results.png from evaluation/comparison.json.

    cd ml-service
    python -m evaluation.plot_results
"""
import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.ticker import MaxNLocator  # noqa: E402

HERE = Path(__file__).resolve().parent
BAR = "#257de0"
TEXT = "#191919"
MUTED = "#666666"
GRID = "#e6e6e6"
DEPLOYED = "Random Forest"
OFF_SCALE = "Isolation Forest"


def main():
    report = json.loads((HERE / "comparison.json").read_text())
    rows = [r for r in report["results"] if r["model"] != OFF_SCALE]
    off = next((r for r in report["results"] if r["model"] == OFF_SCALE), None)
    rows.sort(key=lambda r: r["confusion_matrix"]["fn"], reverse=True)   # best at the top
    names = [r["model"] + ("  (deployed)" if r["model"] == DEPLOYED else "") for r in rows]

    fig, axes = plt.subplots(1, 2, figsize=(10, 3.2), dpi=150, sharey=True)
    panels = [
        ("fn", f"Frauds missed (of {report['test_fraud_rows']:,})"),
        ("fp", f"False alarms (of {report['test_rows'] - report['test_fraud_rows']:,} legitimate)"),
    ]
    for ax, (key, title) in zip(axes, panels):
        values = [r["confusion_matrix"][key] for r in rows]
        y = range(len(rows))
        ax.barh(y, values, height=0.45, color=BAR)
        top = max(values + [1])
        for yi, v in zip(y, values):
            ax.text(v + top * 0.02, yi, f"{v:,}", va="center", ha="left", fontsize=9, color=TEXT)
        ax.set_xlim(0, top * 1.25)
        ax.xaxis.set_major_locator(MaxNLocator(integer=True))
        ax.set_title(title, loc="left", fontsize=10, color=TEXT)
        ax.grid(axis="x", color=GRID, linewidth=0.8)
        ax.set_axisbelow(True)
        for side in ("top", "right", "left"):
            ax.spines[side].set_visible(False)
        ax.spines["bottom"].set_color(GRID)
        ax.tick_params(colors=MUTED, labelsize=9, length=0)
    axes[0].set_yticks(range(len(rows)))
    axes[0].set_yticklabels(names, color=TEXT)
    axes[0].invert_yaxis()

    fig.suptitle("Fraud detection on the PaySim test set (lower is better)",
                 x=0.01, ha="left", fontsize=12, color=TEXT)
    if off:
        cm = off["confusion_matrix"]
        fig.text(0.01, 0.01,
                 f"{OFF_SCALE} is left off the scale: it missed {cm['fn']:,} frauds and raised "
                 f"{cm['fp']:,} false alarms.",
                 fontsize=8.5, color=MUTED)
    fig.tight_layout(rect=(0, 0.05, 1, 0.97))
    fig.savefig(HERE / "results.png")
    print("wrote", HERE / "results.png")


if __name__ == "__main__":
    main()
