"""Download every record with a first submission of results in 2020 to 2026.

    uv run python src/fetch_records.py

Writes data/records_<day>.json.gz, where <day> is the registry's own data timestamp. The study uses the file
of 29 December 2026, which is in data/. The registry changes every day, so a new download is a different data
set. The script stops if the file of that day exists."""

import gzip
import json
import sys
from concurrent.futures import ThreadPoolExecutor

from registry import DATA, SUBMISSION_FIELDS, get, studies

FIELDS = ",".join(
    [
        "NCTId",
        "StudyType",
        "Phase",
        "StartDate",
        "PrimaryCompletionDate",
        "ResultsFirstSubmitDate",
        "ResultsFirstSubmitQCDate",
        "ResultsFirstPostDate",
        "ResultsFirstPostDateType",
        "SubmissionTracking",  # with all fields below it, among them firstMcpInfo.postDateStruct.date
        "IsFDARegulatedDrug",
        "IsFDARegulatedDevice",
        "LeadSponsorClass",
        "HasResults",
    ]
)
YEARS = range(2020, 2027)


def pull(job: tuple[str, int]) -> list[dict]:
    kind, year = job
    return list(studies(SUBMISSION_FIELDS[kind], f"{year}-01-01", f"{year}-12-31", FIELDS))


def main() -> None:
    version = get("version")
    path = DATA / f"records_{version['dataTimestamp'][:10]}.json.gz"
    if path.exists():
        sys.exit(f"{path.name} exists and is left as it is")
    jobs = [(kind, year) for kind in SUBMISSION_FIELDS for year in YEARS]
    with ThreadPoolExecutor(3) as pool:
        pages = dict(zip(jobs, pool.map(pull, jobs), strict=True))
    records = {kind: [s for year in YEARS for s in pages[kind, year]] for kind in SUBMISSION_FIELDS}
    with gzip.open(path, "wt") as file:
        json.dump({"version": version, **records}, file)
    print(path.name, {kind: len(rows) for kind, rows in records.items()})


if __name__ == "__main__":
    main()
