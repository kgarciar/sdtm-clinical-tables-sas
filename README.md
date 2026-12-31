# Clinical trial tables from SDTM data in SAS

This project takes clinical trial data in SDTM format, derives analysis datasets in SAS, and produces four summary tables as RTF files. I completed it as a technical assignment for a statistical programming role.

**Author:** Katherine Garcia-Rosales

## The task

The assignment supplied an Excel workbook with seven SDTM domains (AE, DM, DS, SE, SU, SUPPAE, VS) and a sheet of variable labels. It asked for:

1. The SDTM data read into SAS
2. The derived datasets needed for the analysis
3. Four tables, delivered as RTF:
   - Disposition of subjects
   - Demographics
   - Overview of adverse events
   - Adverse events by system organ class (SOC) and preferred term (PT)

Layouts were given for the first three tables. The fourth was left open, so I designed it. No protocol or statistical analysis plan was provided.

The data is fictional and does not describe real patients.

## Results

The study had 33 enrolled subjects. Of these, 18 were randomized: 6 to DummyG and 12 to DummyH.

**Disposition** ([Table 1](output/table1_disposition.rtf))

| | DummyG N (%) | DummyH N (%) | Total N (%) |
|---|---|---|---|
| Patients enrolled | | | 33 (100.0) |
| Screening failures | | | 15 (45.5) |
| Randomized subjects | 6 (100.0) | 12 (100.0) | 18 (100.0) |
| Completed study | 3 (50.0) | 8 (66.7) | 11 (61.1) |
| Ongoing | 2 (33.3) | 3 (25.0) | 5 (27.8) |
| Discontinued: lost to follow-up | 1 (16.7) | 0 (0.0) | 1 (5.6) |
| Discontinued: withdrawal by subject | 0 (0.0) | 1 (8.3) | 1 (5.6) |

**Demographics** ([Table 2](output/table2_demo.rtf), selected rows)

| | DummyG | DummyH | Total | p-value |
|---|---|---|---|---|
| Age, mean (SD) | 44.8 (12.19) | 43.7 (11.20) | 44.1 (11.19) | 0.8420 (t-test) |
| Male, N (%) | 5 (83.3) | 9 (75.0) | 14 (77.8) | 1.0000 (Fisher's exact) |

**Adverse events** ([Table 3](output/table3_adverse_event.rtf)), shown as subjects (%) and number of events

| | DummyG N (%) E | DummyH N (%) E | Total N (%) E |
|---|---|---|---|
| Any AE | 4 (66.7) 13 | 11 (91.7) 42 | 15 (83.3) 55 |
| Treatment-emergent AE | 4 (66.7) 11 | 10 (83.3) 34 | 14 (77.8) 45 |
| Serious AE | 0 (0.0) 0 | 1 (8.3) 1 | 1 (5.6) 1 |
| AE leading to death | 0 (0.0) 0 | 0 (0.0) 0 | 0 (0.0) 0 |
| AE leading to withdrawal of study drug | 1 (16.7) 1 | 0 (0.0) 0 | 1 (5.6) 1 |

The serious, death and withdrawal rows count treatment-emergent events only.

[Table 4](output/table4_adverse_event_SOC.rtf) breaks the 45 treatment-emergent events down by SOC and PT.

The [analysis notes](docs/analysis_notes.md) discuss these results, explain how treatment-emergent events were defined, and show how the counts change under other definitions.

## SAS skills shown

- Reading Excel sheets with the `XLSX` engine, and cleaning text with arrays and `PRXCHANGE`
- Joining domains and counting distinct subjects with `PROC SQL`
- Reducing several records to one per subject with `BY` groups and `RETAIN`
- Building table rows with parameterized macros
- Testing with `PROC TTEST` and `PROC FREQ`, and capturing results through ODS OUTPUT
- Producing RTF tables with `PROC REPORT` and ODS RTF

## Repository contents

| Path | Contents |
|---|---|
| `programs/00_setup.sas` | Project path, libraries and options |
| `programs/01_derive_datasets.sas` | Imports the SDTM data and creates the derived datasets |
| `programs/02_tables.sas` | Creates the four tables |
| `data/raw/` | The SDTM workbook |
| `data/derived/` | The four derived datasets (`.sas7bdat`) |
| `output/` | The RTF tables |
| `docs/analysis_notes.md` | Results, decisions and limitations |

## Running the programs

You need SAS 9.4 M5 or later.

1. Download or clone this repository.
2. Set `root` in `programs/00_setup.sas` to the repository folder.
3. Run the three programs in order, in the same SAS session. This overwrites the files in `data/derived` and `output`.

## About the version in this repository

**Work in progress on this branch:** the treatment-emergent rule now excludes events that started after the treatment period. The tables, derived datasets, results and notes still reflect the earlier rule until the programs are rerun.

The RTF tables and derived datasets are the original output. Since producing them, I have changed the programs in these ways and have not yet rerun them:

- Moved the file paths and libraries into a setup program
- Corrected a missing library reference (`random_sub` is now `db.random_sub`)
- Lengthened the Table 4 label so that a long SOC name is no longer cut off
- Corrected typos and reworded three footnotes

The changes in this list are not expected to affect any counts or statistics. The original tables still show the shortened SOC name and the earlier footnotes.
