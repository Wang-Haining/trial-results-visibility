"""Shared access to ClinicalTrials.gov: queries to its API, and the fields of a results submission."""

import json
import urllib.parse
import urllib.request
from collections.abc import Iterator
from datetime import date
from pathlib import Path

API = "https://clinicaltrials.gov/api/v2/"
ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
RECORDS = DATA / "records_2026-12-29.json.gz"
SPONSORS = DATA / "sponsors.csv"
TRIALS = DATA / "trials.csv"

# A formally posted record gives the date of its first submission of results. A record that awaits formal
# posting gives an estimated date instead, so the two kinds of records are found by different fields.
SUBMISSION_FIELDS = {"posted": "ResultsFirstSubmitDate", "pending": "EstimatedResultsFirstSubmitDate"}


def get(path: str, **query: str | int) -> dict:
    """One answer of the API, as parsed JSON."""
    url = API + path + ("?" + urllib.parse.urlencode(query) if query else "")
    with urllib.request.urlopen(url, timeout=90) as reply:
        return json.load(reply)


def studies(field: str, first: str, last: str, fields: str) -> Iterator[dict]:
    """Every study whose date in `field` falls between two days, over all pages of the answer."""
    query: dict[str, str | int] = {
        "filter.advanced": f"AREA[{field}]RANGE[{first},{last}]",
        "pageSize": 1000,
        "fields": fields,
    }
    while True:
        page = get("studies", **query)
        yield from page["studies"]
        if "nextPageToken" not in page:
            return
        query["pageToken"] = page["nextPageToken"]


def parse_day(text: str | None) -> date | None:
    """A registry date. A date given only as a month is read as the first of that month."""
    if not text:
        return None
    return date.fromisoformat(text if len(text) == 10 else f"{text}-01")


def nct_id(study: dict) -> str:
    return study["protocolSection"]["identificationModule"]["nctId"]


def tracking(study: dict) -> dict:
    """The registry's record of results submissions: the date of early release, or the list of submissions."""
    return study.get("derivedSection", {}).get("miscInfoModule", {}).get("submissionTracking", {})
