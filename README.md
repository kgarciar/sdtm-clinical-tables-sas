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

| Table | View | Download |
|---|---|---|
| 1. Disposition of subjects | [PDF](output/table1_disposition.pdf) | [RTF](output/table1_disposition.rtf) |
| 2. Demographics | [PDF](output/table2_demo.pdf) | [RTF](output/table2_demo.rtf) |
| 3. Overview of adverse events | [PDF](output/table3_adverse_event.pdf) | [RTF](output/table3_adverse_event.rtf) |
| 4. Adverse events by SOC and PT | [PDF](output/table4_adverse_event_SOC.pdf) | [RTF](output/table4_adverse_event_SOC.rtf) |

- **Subjects:** 33 enrolled and 18 randomized, 6 to DummyG and 12 to DummyH. Of these, 11 completed the study, 5 were ongoing and 2 discontinued.
- **Adverse events:** 13 of the 18 randomized subjects (72.2%) had 30 treatment-emergent events. None were serious. The one serious event in the study started during follow-up.

The [analysis notes](docs/analysis_notes.md) discuss the results, explain how treatment-emergent events were defined, and compare the counts with the flag in the source data.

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
| `docs/analysis_notes.md` | Results, decisions and limitations |

## Running the programs

You need SAS 9.4 M5 or later.

1. Download or clone this repository.
2. Set `root` in `programs/00_setup.sas` to the repository folder.
3. Run the three programs in order, in the same SAS session. This overwrites the datasets in `data/derived` and the RTF tables in `output`. The PDF copies are not updated.

## About the version in this repository

The RTF tables and derived datasets were produced by the programs in this repository. Compared with my original submission, I:

- Limited treatment-emergent events to those that started during the treatment period, and counted one event whose partial start date falls within it, which changed the total from 45 to 30 (see the [analysis notes](docs/analysis_notes.md))
- Added rows to Table 3 for serious events after the treatment period and for events with unconfirmed timing
- Added a row to Table 1 for all subjects who discontinued
- Moved the file paths and libraries into a setup program
- Corrected a missing library reference, a cut-off label in Table 4, typos and footnotes
