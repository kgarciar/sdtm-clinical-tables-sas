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

**Disposition** (Table 1: [PDF](output/table1_disposition.pdf), [RTF](output/table1_disposition.rtf); without the discontinuation reasons that had no subjects)

| | DummyG N (%) | DummyH N (%) | Total N (%) |
|---|---|---|---|
| Patients enrolled | | | 33 (100.0) |
| Screening failures | | | 15 (45.5) |
| Randomized subjects | 6 (100.0) | 12 (100.0) | 18 (100.0) |
| Completed study | 3 (50.0) | 8 (66.7) | 11 (61.1) |
| Ongoing | 2 (33.3) | 3 (25.0) | 5 (27.8) |
| Discontinued study | 1 (16.7) | 1 (8.3) | 2 (11.1) |
| Discontinued: lost to follow-up | 1 (16.7) | 0 (0.0) | 1 (5.6) |
| Discontinued: withdrawal by subject | 0 (0.0) | 1 (8.3) | 1 (5.6) |

<details>
<summary>Show the full Table 1 as produced by SAS</summary>

![Table 1: disposition of all enrolled subjects](docs/images/table1_disposition.png)

</details>

**Demographics** (Table 2: [PDF](output/table2_demo.pdf), [RTF](output/table2_demo.rtf); selected rows)

| | DummyG | DummyH | Total | p-value |
|---|---|---|---|---|
| Age, mean (SD) | 44.8 (12.19) | 43.7 (11.20) | 44.1 (11.19) | 0.8420 (t-test) |
| Male, N (%) | 5 (83.3) | 9 (75.0) | 14 (77.8) | 1.0000 (Fisher's exact) |

<details>
<summary>Show the full Table 2 as produced by SAS</summary>

![Table 2: demographics of all randomized subjects](docs/images/table2_demo.png)

</details>

**Adverse events** (Table 3: [PDF](output/table3_adverse_event.pdf), [RTF](output/table3_adverse_event.rtf); selected rows)

| | DummyG (N=6)<br>subjects (%) events | DummyH (N=12)<br>subjects (%) events | Total (N=18)<br>subjects (%) events |
|---|---|---|---|
| Any AE | 4 (66.7) 13 | 11 (91.7) 42 | 15 (83.3) 55 |
| Treatment-emergent AE | 4 (66.7) 8 | 9 (75.0) 22 | 13 (72.2) 30 |
| Serious AE | 0 (0.0) 0 | 0 (0.0) 0 | 0 (0.0) 0 |
| AE leading to death | 0 (0.0) 0 | 0 (0.0) 0 | 0 (0.0) 0 |
| AE leading to withdrawal of study drug | 1 (16.7) 1 | 0 (0.0) 0 | 1 (5.6) 1 |
| Serious AE after treatment period | 0 (0.0) 0 | 1 (8.3) 1 | 1 (5.6) 1 |
| AE with unconfirmed timing | 1 (16.7) 1 | 2 (16.7) 2 | 3 (16.7) 3 |

The serious, death and withdrawal rows count treatment-emergent events only. The one serious event in the study started during follow-up, so it has its own row. The last row counts events with a partial start date that does not show whether they were treatment-emergent.

<details>
<summary>Show the full Table 3 as produced by SAS</summary>

![Table 3: overview of adverse events](docs/images/table3_adverse_event.png)

</details>

**Adverse events by SOC and PT** (Table 4: [PDF](output/table4_adverse_event_SOC.pdf), [RTF](output/table4_adverse_event_SOC.rtf))

This table breaks down the 30 treatment-emergent events.

![Table 4: treatment-emergent adverse events by system organ class and preferred term](docs/images/table4_adverse_event_SOC.png)

The [analysis notes](docs/analysis_notes.md) discuss these results, explain how treatment-emergent events were defined, and show how the counts compare with the flag in the source data.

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
| `output/` | The RTF tables, with PDF copies made from them in Word |
| `docs/images/` | Images of the tables for this page |
| `docs/analysis_notes.md` | Results, decisions and limitations |

## Running the programs

You need SAS 9.4 M5 or later.

1. Download or clone this repository.
2. Set `root` in `programs/00_setup.sas` to the repository folder.
3. Run the three programs in order, in the same SAS session. This overwrites the datasets in `data/derived` and the RTF tables in `output`. The PDF copies and images are not updated.

## About the version in this repository

The RTF tables and derived datasets were produced by the programs in this repository. Compared with my original submission, I:

- Limited treatment-emergent events to those that started during the treatment period, and counted one event whose partial start date falls within it, which changed the total from 45 to 30 (see the [analysis notes](docs/analysis_notes.md))
- Added rows to Table 3 for serious events after the treatment period and for events with unconfirmed timing
- Added a row to Table 1 for all subjects who discontinued
- Moved the file paths and libraries into a setup program
- Corrected a missing library reference, a cut-off label in Table 4, typos and footnotes
