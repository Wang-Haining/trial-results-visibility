"""Number the lead sponsors, for intervals that allow for trials of one sponsor being alike.

    uv run python src/fetch_sponsors.py <output.csv>

Reads data/trials.csv and the sponsor names now in the registry. Writes one row per trial with a number in
place of the name. The study uses data/sponsors.csv, made on 29 December 2026."""

import csv
import sys

from registry import SUBMISSION_FIELDS, TRIALS, nct_id, studies


def main() -> None:
    names = {}
    for field in SUBMISSION_FIELDS.values():
        for study in studies(field, "2020-01-01", "2025-12-31", "NCTId,LeadSponsorName"):
            sponsor = study["protocolSection"]["sponsorCollaboratorsModule"]["leadSponsor"]
            names[nct_id(study)] = sponsor["name"]
    numbers: dict[str, int] = {}
    with open(TRIALS, newline="") as source, open(sys.argv[1], "w", newline="") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow(["nct_id", "sponsor"])
        for row in csv.DictReader(source):
            # a trial that has left the registry's list counts as a sponsor of its own
            name = names.get(row["nct_id"], row["nct_id"])
            writer.writerow([row["nct_id"], numbers.setdefault(name, len(numbers) + 1)])
    print(len(numbers), "sponsors")


if __name__ == "__main__":
    main()
