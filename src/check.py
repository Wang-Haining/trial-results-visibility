"""Count everything again from the registry records, without the analysis code, and compare with results/.

    uv run python src/check.py

The script shares nothing with build_trials.py or the R scripts except the file of records. It checks the
checksum of that file, the counts of every group at day 90, the bounds of the paired difference, and the days
from early release to formal posting. It exits with status 1 if anything differs."""

import csv
import gzip
import hashlib
import json
import statistics
import sys
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHA256 = "9cec49391092e8b118880d82455b047a9c587fd71ce457d67b878d4f429079b6"
WINDOW = timedelta(days=90)


def day(text: str | None) -> date | None:
    return date.fromisoformat((text + "-01")[:10]) if text else None


def table(name: str) -> list[dict]:
    with open(ROOT / "results" / name, newline="") as file:
        return list(csv.DictReader(file))


raw = (ROOT / "data" / "records_2026-12-29.json.gz").read_bytes()
records = json.loads(gzip.decompress(raw))
trials = []
for study in records["posted"] + records["pending"]:
    protocol = study["protocolSection"]
    status = protocol["statusModule"]
    tracking = study.get("derivedSection", {}).get("miscInfoModule", {}).get("submissionTracking", {})
    first = day(status.get("resultsFirstSubmitDate") or tracking["estimatedResultsFirstSubmitDate"])
    start = status.get("startDateStruct", {}).get("date")
    if (
        protocol.get("designModule", {}).get("studyType") != "INTERVENTIONAL"
        or not date(2020, 1, 1) <= first <= date(2025, 12, 31)
        or start in (None, "2017-01")
        or day(start) < date(2017, 1, 18)
    ):
        continue
    oversight = protocol.get("oversightModule", {})
    flags = {oversight.get("isFdaRegulatedDrug"), oversight.get("isFdaRegulatedDevice")}
    formal = day(status.get("resultsFirstPostDateStruct", {}).get("date"))
    early = day(tracking.get("firstMcpInfo", {}).get("postDateStruct", {}).get("date"))
    returned = [day(r["resetDate"]) for r in tracking.get("submissionInfos", []) if "mcpReleaseN" in r]
    trials.append(
        {
            "flag": "Yes" if True in flags else "Missing" if flags == {None} else "No",
            "formal": formal is not None and formal <= first + WINDOW,
            "early": early is not None and early <= first + WINDOW,
            "pending": formal is None,
            "dated": early is not None,
            "marked": bool(returned),
            "returned": bool(returned) and min(returned) <= first + WINDOW,
            "wait": (formal - early).days if formal and early else None,
        }
    )

failures = []


def compare(name: str, found: float, printed: str) -> None:
    if abs(found - float(printed)) > 1e-9:
        failures.append(f"{name}: {found} counted again, {printed} in results/")


if hashlib.sha256(raw).hexdigest() != SHA256:
    failures.append("the file of records is not the one used in the study")
if any(t["pending"] and t["dated"] for t in trials):
    failures.append("a trial awaiting formal posting has a dated early release")

groups = {
    "All trials": {"Yes", "No", "Missing"},
    "Yes": {"Yes"},
    "No or missing": {"No", "Missing"},
    "No": {"No"},
    "Missing": {"Missing"},
}
for row in table("by_group.csv"):
    if row["day"] != "90":
        continue
    name = row["fda_flag"]
    group = [t for t in trials if t["flag"] in groups[name]]
    early_only = sum(t["early"] and not t["formal"] for t in group)
    if_marked = early_only + sum(t["pending"] and t["returned"] for t in group)
    if_pending = early_only + sum(t["pending"] for t in group)
    compare(f"{name}, trials", len(group), row["trials"])
    compare(f"{name}, formally posted", sum(t["formal"] for t in group), row["formal"])
    compare(f"{name}, early release only", early_only, row["early_only"])
    compare(f"{name}, public", sum(t["formal"] or t["early"] for t in group), row["public"])
    compare(
        f"{name}, marked without a date",
        sum(t["pending"] and t["marked"] for t in group),
        row["marked_undated"],
    )
    compare(f"{name}, paired difference", 100 * early_only / len(group), row["paired_difference"])
    compare(f"{name}, bound if marked", 100 * if_marked / len(group), row["paired_if_marked"])
    compare(f"{name}, bound if pending", 100 * if_pending / len(group), row["paired_if_pending"])

waits = [t["wait"] for t in trials if t["wait"] is not None]
rows = table("early_to_formal.csv")
for row, values in zip(rows, (waits, [w for w in waits if w > 0]), strict=True):
    compare(f"{row['set']}, trials", len(values), row["trials"])
    quartiles = statistics.quantiles(values, n=4, method="inclusive")
    for name, value in zip(("q1", "median", "q3"), quartiles, strict=True):
        compare(f"{row['set']}, {name}", value, row[name])

print(*failures or ["all counts agree"], sep="\n")
sys.exit(bool(failures))
