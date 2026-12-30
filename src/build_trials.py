"""Build the study sample: one row per trial, with every date as days since the first submission of results.

    uv run python src/build_trials.py

Reads data/records_2026-12-29.json.gz. Writes data/trials.csv, whose columns are described in data/README.md,
and results/sample.csv, the number of records left after each step."""

import csv
import gzip
import json
from collections import Counter
from datetime import date

from registry import RECORDS, ROOT, TRIALS, nct_id, parse_day, tracking

RULE_IN_FORCE = date(2017, 1, 18)  # the first day of the current federal rules on reporting results
STEPS = [
    "First results submission from 2020 through 2026",
    "Interventional trial",
    "First results submission from 2020 through 2025",
    "Start date on or after January 18, 2017",
]


def fda_flag(protocol: dict) -> str:
    """Yes if the trial studies an FDA-regulated drug or device, missing if neither field is filled in."""
    oversight = protocol.get("oversightModule", {})
    answers = [oversight.get("isFdaRegulatedDrug"), oversight.get("isFdaRegulatedDevice")]
    if any(answers):
        return "yes"
    return "missing" if answers == [None, None] else "no"


def started_under_rule(protocol: dict) -> bool:
    """Whether the trial started on or after January 18, 2017. January 2017 without a day does not tell."""
    start = protocol["statusModule"].get("startDateStruct", {}).get("date")
    return start not in (None, "2017-01") and parse_day(start) >= RULE_IN_FORCE


def describe(study: dict, status: str, snapshot: date) -> dict:
    """One row of the table or, for a record outside the sample, the step at which it leaves."""
    protocol = study["protocolSection"]
    dates, submissions = protocol["statusModule"], tracking(study)
    first = parse_day(
        dates.get("resultsFirstSubmitDate") or submissions.get("estimatedResultsFirstSubmitDate")
    )
    kept = [
        True,
        protocol.get("designModule", {}).get("studyType") == "INTERVENTIONAL",
        2020 <= first.year <= 2025,
        started_under_rule(protocol),
    ]
    if not all(kept):
        return {"left_at": kept.index(False)}

    def days(value: date | None) -> int | str:
        return "" if value is None else (value - first).days

    early = submissions.get("firstMcpInfo", {}).get("postDateStruct", {}).get("date")
    rounds = submissions.get("submissionInfos", [])
    # a round carries mcpReleaseN if it was released with quality control comments; rounds are in date order
    marked = [r for r in rounds if "mcpReleaseN" in r]
    return {
        "nct_id": nct_id(study),
        "fda_flag": fda_flag(protocol),
        "status": status,
        "first_submitted": first.isoformat(),
        "days_formal": days(parse_day(dates.get("resultsFirstPostDateStruct", {}).get("date"))),
        "days_early": days(parse_day(early)),
        "marked": int(bool(marked)),
        "days_returned": days(parse_day(marked[0]["resetDate"])) if marked else "",
        "canceled": int(any("unreleaseDate" in r for r in rounds)),
        "days_followed": (snapshot - first).days,
    }


def main() -> None:
    with gzip.open(RECORDS, "rt") as file:
        records = json.load(file)
    snapshot = parse_day(records["version"]["dataTimestamp"][:10])
    rows = [
        describe(study, status, snapshot) for status in ("posted", "pending") for study in records[status]
    ]
    left = Counter(row["left_at"] for row in rows if "left_at" in row)
    sample = [row for row in rows if "left_at" not in row]

    with open(TRIALS, "w", newline="") as file:
        writer = csv.DictWriter(file, sample[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(sample)
    with open(ROOT / "results" / "sample.csv", "w", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["step", "records"])
        for i, step in enumerate(STEPS):
            writer.writerow([step, len(rows) - sum(left[j] for j in range(i + 1))])
    print(len(sample), "trials")


if __name__ == "__main__":
    main()
