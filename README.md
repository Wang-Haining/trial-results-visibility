# Trial Results Visibility

Analysis code and results for a study of when clinical trial results first become public on ClinicalTrials.gov, and of
how the choice between two registry dates changes the answer.

The registry releases some results before its quality control review is complete, with the review comments and a date of
their own (early release). The date labeled "Results First Posted" comes later, when the review is complete (formal
posting). First public availability is the earlier of the two.

- [`data/`](data/) holds the registry records of 29 December 2026 and the study sample made from them, with a
  description of every column.
- [`src/`](src/) holds the scripts. The first lines of each state its command, inputs and outputs.
- [`results/`](results/) holds the tables and the figure, listed by where they are used.

## Reproduction

Python 3.11 or later, with [uv](https://docs.astral.sh/uv/), and R 4.6. The scripts use only the standard library of
Python and base R. Run every command from the root of the repository. Together they take less than a minute.

```bash
uv run python src/build_trials.py      # data/trials.csv, the study sample
Rscript src/estimates.R                # counts, differences, intervals and bounds
Rscript src/sponsor_bootstrap.R        # intervals clustered by sponsor
Rscript src/figure.R                   # the figure
uv run python src/check.py             # counts everything again from the records, without the code above
```

Each script rewrites its files, so `git diff` shows at once whether a rerun changed anything. Only the PDF of the figure,
which records when it was made, differs on every run, and the figure depends on the fonts of the computer.

`src/fetch_records.py` and `src/fetch_sponsors.py` download the current records. The registry changes every day, so a new
download gives other numbers.

## Versions

Each version of the paper has its own tag, and the tag of a version is not moved. `v0.1.0` is the first version. All
versions use the same registry records, those of 29 December 2026.

## License

MIT, for the code and the tables in `results/`. The registry records keep the terms of ClinicalTrials.gov
([`data/`](data/)).

## Contact

Haining Wang (hw56@iu.edu)
