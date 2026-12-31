# Analysis notes

These notes discuss the results and explain the main decisions behind them. In a full clinical study, the definitions would be set in advance in the statistical analysis plan (SAP), and the programming decisions would be recorded in the Analysis Data Reviewer's Guide (ADRG). This assignment came with neither a protocol nor an SAP, so the decisions are recorded here.

## Results

**Disposition:** Of 33 enrolled subjects, 15 were screening failures and 18 were randomized. By the data cut, 11 had completed the study, 5 were ongoing, and 2 had discontinued.

**Demographics:** The two treatment arms were similar in mean age (44.8 and 43.7 years) and proportion of men (83.3% and 75.0%). With n=6 and n=12 subjects, the tests have little power, so a high p-value does not show that the arms were equivalent.

**Adverse events.** 14 of the 18 randomized subjects (77.8%) had at least one treatment-emergent adverse event (TEAE): 4 of 6 on DummyG and 10 of 12 on DummyH. The most common was nasopharyngitis (6 subjects). One event was serious, and one led to withdrawal of the study drug. None led to death.

The arms are too small to conclude that the event rates differ. One subject is 16.7% of DummyG but only 8.3% of DummyH.

## Treatment-emergent adverse events

### Definition

The ICH E9 guideline defines a treatment-emergent event as one that "emerges during treatment having been absent pre-treatment," or that worsens compared with the subject's state before treatment [1].

### How it was applied

`TX_AE` is a derived variable. It is not in the source data; I created it in `programs/01_derive_datasets.sas` to classify each adverse event by its start date relative to the date of first dose:

| `TX_AE` (derived) | Rule | Events | Counted as TEAE? |
|---|---|---|---|
| 1 = Treatment-emergent | Started on or after the date of first dose | 45 | Yes |
| 0 = Before treatment | Started before the date of first dose | 5 | No |
| 2 = Unconfirmed | Start day missing because the start date is partial | 5 | No |
| **All adverse events** | | **55** | |

This rule is a simplified version of the ICH E9 definition. It uses start dates only, so it does not identify events that began before treatment and then worsened. It also counts events that started during follow-up, after the last dose.

### Reasons for the decisions

**No cut-off after the last dose.** Many studies stop counting events as treatment-emergent at a set time after the last dose. That period depends on the drug and is defined in the protocol or SAP. Neither was available, so no cut-off was assumed, and events during follow-up are counted.

**Partial dates left as unconfirmed.** Five events have a start date with only a year, or a year and month. Their status was not guessed. They are included in the "Total" row of Table 3 but not in the TEAE rows or Table 4.

### Comparison with the flag in the source data

The source data has its own treatment-emergent flag (`AETRTEM` in SUPPAE). The tables do not use it. Comparing the two afterward gives:

| Derived here | Flag = Y | Flag = N | Total |
|---|---|---|---|
| Treatment-emergent | 29 | 16 | 45 |
| Before treatment | 0 | 5 | 5 |
| Unconfirmed | 3 | 2 | 5 |
| **Total** | **32** | **23** | **55** |

### Why 16 events differ

**The study period (`EPOCH`) supports not counting these 16 events as treatment-emergent.** All 16 started during follow-up, after the treatment period had ended. `TX_AE` counts them because its rule has no end point. The source flag does not count them.

`EPOCH` in AE records the study period in which each event started. The flag agrees with it for all 55 events: every event recorded in the treatment period is flagged Y, and every other event is flagged N.

| `EPOCH` | Flag = Y | Flag = N |
|---|---|---|
| Screening | 0 | 5 |
| Treatment | 32 | 0 |
| **Follow-up** | **0** | **16** |
| Blank | 0 | 2 |

The treatment period continues after the last dose. For most subjects with a recorded end date, it ended 25 to 32 days later. The 16 events started 39 to 206 days after the last dose, in 9 subjects.

The data cannot show whether the flag was derived from the study period or from a fixed number of days. A cut-off anywhere from 28 to 38 days after the last dose would also match every event with a complete start date.

The flag's approach is also closer to the "during treatment" wording in ICH E9. This comparison was made after the tables were produced, so they still include the 16 events. The effect of using the flag instead is shown below.

**A possible error in the flag.** One event, a rash, has the partial start date January 2019. The subject was dosed from 29 November 2018 to 24 January 2019, so the event started within the treatment period whatever the exact day. The flag is N, possibly because `EPOCH` is blank. Under the flag's own apparent rule, it would be expected to be Y, giving 33 events instead of 32.

### Effect on the results

Subjects (%) and number of events under each definition:

| Definition | DummyG (N=6) | DummyH (N=12) | Total (N=18) |
|---|---|---|---|
| **Used in the tables** | 4 (66.7) 11 | 10 (83.3) 34 | 14 (77.8) 45 |
| Source data flag | 4 (66.7) 9 | 8 (66.7) 23 | 12 (66.7) 32 |
| Used in the tables, plus all partial dates | 4 (66.7) 13 | 11 (91.7) 37 | 15 (83.3) 50 |

The choice matters in two ways:

- With the source data flag, the proportion of subjects with a TEAE is the same in both arms.
- The one serious event started during follow-up, so the flag does not count it as treatment-emergent.

The event that led to withdrawal of study drug is counted under every definition.

## Other decisions

**Two subjects with no treatment arm.** Two subjects have a blank arm in DM and no eligibility record in DS. They were never randomized or treated, so they are counted as screening failures. That is why Table 1 shows 15 screening failures while DM labels 13.

**Discontinuation means leaving the study.** Table 1 uses the trial completion records in DS, not those for stopping study drug. A subject can stop the drug because of an adverse event and remain in the study. This is why Table 3 shows one event leading to drug withdrawal while Table 1 shows no discontinuations due to adverse events.

**Ongoing subjects.** Randomized subjects with a start date but no end date of participation are treated as ongoing.

**Statistical tests.** Fisher's exact test was used for categorical variables because the cell counts are small. No test was run for ethnicity, because all randomized subjects are in the same category.

## Limitations and next steps

- Two of the five unconfirmed events have a start month that is clearly after the first dose. Under the rule above they could be counted as treatment-emergent, giving 47 events in 15 subjects. The other three started in the same month or year as the first dose, so their order cannot be determined.
- Many SAPs count an event with a partial date as treatment-emergent unless the available date shows that it started before treatment. A full study would set this rule in advance.
- In a full study, I would confirm the follow-up cut-off with the study team, and show the alternative definition as a sensitivity analysis.

## Reference

[1] International Conference on Harmonisation. *ICH Harmonised Tripartite Guideline E9: Statistical Principles for Clinical Trials*. Step 4 version, 5 February 1998. Glossary, "Treatment Emergent", p. 35. https://database.ich.org/sites/default/files/E9_Guideline.pdf
