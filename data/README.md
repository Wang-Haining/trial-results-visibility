# Data

All data are public records of [ClinicalTrials.gov](https://clinicaltrials.gov), National Library of Medicine. They
describe trials and hold no data on participants.

| File | Content | Made by |
|---|---|---|
| `records_2026-12-29.json.gz` | The records as the registry's API returned them (data timestamp 2026-12-29T10:00:05, API version 2.0.5): every study with a first submission of results from 2020 through 2026, of which 38,514 are formally posted and 9,718 await formal posting. SHA-256 `9cec49391092e8b118880d82455b047a9c587fd71ce457d67b878d4f429079b6` | `src/fetch_records.py` |
| `trials.csv` | The study sample, one row per trial: 26,274 interventional trials that started on or after 18 January 2017 and first submitted results from 2020 through 2025 | `src/build_trials.py` |
| `sponsors.csv` | A number for the lead sponsor of each trial in the sample, read on 29 December 2026. The numbers only mark trials of the same sponsor. A new run orders them differently, which changes the random draws of `src/sponsor_bootstrap.R` | `src/fetch_sponsors.py` |

The records use the [terms and conditions](https://clinicaltrials.gov/about-site/terms-conditions) of ClinicalTrials.gov.
`trials.csv` is a selection from them, with dates turned into days.

## Columns of `trials.csv`

Days are counted from the first submission of results. An empty cell means that the registry gives no such date.

| Column | Meaning | Registry field |
|---|---|---|
| `nct_id` | Registry number | `nctId` |
| `fda_flag` | `yes` if the trial studies an FDA-regulated drug or device, `missing` if neither field is filled in, otherwise `no` | `isFdaRegulatedDrug`, `isFdaRegulatedDevice` |
| `status` | `posted`, or `pending` for a trial that awaits formal posting | |
| `first_submitted` | Day of the first submission of results | `resultsFirstSubmitDate`, for pending trials `estimatedResultsFirstSubmitDate` |
| `days_formal` | Days to formal posting | `resultsFirstPostDateStruct.date` |
| `days_early` | Days to early release | `submissionTracking.firstMcpInfo.postDateStruct.date` |
| `marked` | 1 if at least one submission of a pending trial is marked as released with review comments | `submissionInfos[].mcpReleaseN` is present |
| `days_returned` | Days until the earliest marked submission was returned to the sponsor | `submissionInfos[].resetDate` |
| `canceled` | 1 if the sponsor canceled at least one submission of a pending trial | `submissionInfos[].unreleaseDate` is present |
| `days_followed` | Days from first submission to 29 December 2026 | |

## What the registry does not tell

1. **Early release has a date only after formal posting.** None of the 9,718 records that await formal posting, 3,250 of
   them in the sample, has `firstMcpInfo`. For 868 of the 3,250, a submission is marked as released with comments. The
   day it was returned stands in for the day of release in the first pair of bounds, and in no estimate.
2. **The list of submissions exists only for pending trials.** Marks and cancellations are therefore unknown for trials
   that are formally posted. A canceled submission does not change `first_submitted`: of the 155 pending trials with
   one, 13 also have a marked submission.
3. **One trial, NCT02683889, has a formal posting date before its first submission.** The analysis counts it as public
   from day 0. The time from early release to formal posting uses its dates as recorded.
4. **A start date given only as a month** is read as the first of that month. Trials that started in January 2017, with no
   day given, are left out, because they cannot be placed before or after 18 January.
