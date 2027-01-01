# Analysis notes

These notes discuss the results and explain the main decisions behind them. In a full clinical study, the definitions would be set in advance in the statistical analysis plan (SAP), and the programming decisions would be recorded in the Analysis Data Reviewer's Guide (ADRG). This assignment came with neither a protocol nor an SAP, so the decisions are recorded here.

## Results

**Disposition:** Of 33 enrolled subjects, 15 were screening failures and 18 were randomized. By the data cut, 11 had completed the study, 5 were ongoing, and 2 had discontinued.

**Demographics:** The two treatment arms were similar in mean age (44.8 and 43.7 years) and proportion of men (83.3% and 75.0%). With n=6 and n=12 subjects, the tests have little power, so a high p-value does not show that the arms were equivalent.

**Adverse events:** 13 of the 18 randomized subjects (72.2%) had at least one treatment-emergent adverse event (TEAE): 4 of 6 on DummyG and 9 of 12 on DummyH. The most common were headache, nasopharyngitis and ulcerative colitis (3 subjects each). Four events were recorded as related to the study drug, all on DummyG (3 of 6 subjects). Five events were grade 2, and none were higher. One event led to withdrawal of the study drug. None were serious and none led to death. One serious event started during follow-up, after the treatment period, and is reported in its own row of Table 14.3.1.1.

The arms are too small to conclude that the event rates differ, including for related events. One subject is 16.7% of DummyG but only 8.3% of DummyH.

## Treatment-emergent adverse events

### Definition

The ICH E9 guideline defines a treatment-emergent event as one that "emerges during treatment having been absent pre-treatment," or that worsens compared with the subject's state before treatment [1].

### How it was applied

`TX_AE` is a derived variable. It is not in the source data; I created it in `programs/01_derive_datasets.sas`. It classifies each adverse event by its start date relative to the first dose, and by the study period in which it started (`EPOCH` in AE):

| `TX_AE` (derived) | Rule | Events | Counted as TEAE? |
|---|---|---|---|
| 1 = Treatment-emergent | Started on or after the date of first dose, during the treatment period | 30 | Yes |
| 0 = Before treatment | Started before the date of first dose | 5 | No |
| 2 = Unconfirmed | Start date is partial and does not show when the event started relative to treatment | 3 | No |
| 3 = After treatment period | Started during follow-up | 17 | No |
| **All adverse events** | | **55** | |

This rule is a simplified version of the ICH E9 definition. It does not identify events that began before treatment and then worsened.

### Reasons for the decisions

**Follow-up events are not counted.** No protocol or SAP was available to set a cut-off, so I used the end of the treatment period. Of the 55 events, 17 started during follow-up. The 16 with a complete start date began 39 to 206 days after the last dose, in 9 subjects. Leaving them out is closer to the "during treatment" wording in ICH E9.

The treatment period continues after the last dose. For most subjects with a recorded end date, it ended 25 to 32 days later, so events in the first weeks after the last dose are still counted.

**Partial dates classified only when the month is enough.** Five events have a start date with only a year, or a year and month. An event is counted as treatment-emergent if its whole start month falls within the subject's treatment period, taken from the Subject Elements (SE) domain. This applies to one event, a rash that started in January 2019: the treatment period ran from 29 November 2018 to 23 February 2019, so the exact day does not matter. The subject had no other TEAE, so counting it also adds one subject to DummyH.

The same rule works in the other direction. One event, a knee cartilage removal, started in March 2019, after that subject's treatment period ended on 1 December 2018. It is classified as after the treatment period.

The other three were left as unconfirmed rather than guessed. They are included in the "Any AE" row of Table 14.3.1.1 and shown in their own row, but not in the TEAE rows or Table 14.3.1.2.

**The serious event stays visible.** The only serious event started 193 days after the last dose, so it is not treatment-emergent. Table 14.3.1.1 reports it in a separate row, so that it is not missed.

### Comparison with the flag in the source data

The source data has its own flag, `AETRTEM` in SUPPAE, labelled "Treatment Emergent Flag". It came with the data; I did not create it. Every adverse event has one of two values:

- **Y (yes):** the source data classifies the event as treatment-emergent.
- **N (no):** the source data does not classify it as treatment-emergent, for example because it started before treatment or during follow-up.

The source data marks the flag as "Derived", meaning it was calculated rather than recorded on the case report form, but does not give the rule. The flag describes timing only. It does not say whether the drug caused the event.

The table compares my variable with the flag:

| `TX_AE` | Flag = Y | Flag = N | Total |
|---|---|---|---|
| Treatment-emergent | 29 | 1 | 30 |
| Before treatment | 0 | 5 | 5 |
| Unconfirmed | 3 | 0 | 3 |
| After treatment period | 0 | 17 | 17 |
| **Total** | **32** | **23** | **55** |

The two agree on every event with a complete start date and differ only on partial dates: the flag counts three events that I left as unconfirmed, and does not count the rash. This is a consistency check, not independent validation: my rule uses `EPOCH`, and the flag matches `EPOCH` for all 55 events (Y in the treatment period, N otherwise). The data cannot show how the flag was derived, since a cut-off of 28 to 38 days after the last dose would fit the fully dated events equally well.

**A possible error in the flag.** The rash started within the treatment period whatever the exact day, but the flag is N, possibly because `EPOCH` is blank. Under the flag's own apparent rule, it would be expected to be Y, giving 33 events instead of 32.

### Effect on the results

Subjects with at least one TEAE, and total number of TEAEs, under each definition:

| Definition | DummyG (N=6)<br>subjects (%) events | DummyH (N=12)<br>subjects (%) events | Total (N=18)<br>subjects (%) events |
|---|---|---|---|
| **Used in the tables** | 4 (66.7) 8 | 9 (75.0) 22 | 13 (72.2) 30 |
| Source data flag | 4 (66.7) 9 | 8 (66.7) 23 | 12 (66.7) 32 |

The definitions differ by one subject on DummyH, the one with the rash. The event that led to withdrawal of study drug is counted under both.

## Other decisions

**Two subjects with no treatment arm.** Two subjects have a blank arm in DM and no eligibility record in DS. They were never randomized or treated, so they are counted as screening failures. That is why Table 14.1.1 shows 15 screening failures while DM labels 13.

**Discontinuation means leaving the study.** Table 14.1.1 uses the trial completion records in DS, not those for stopping study drug. A subject can stop the drug because of an adverse event and remain in the study. This is why Table 14.3.1.1 shows one event leading to drug withdrawal while Table 14.1.1 shows no discontinuations due to adverse events.

**Ongoing subjects.** Randomized subjects with a start date but no end date of participation are treated as ongoing.

**Statistical tests.** Fisher's exact test was used for categorical variables because the cell counts are small. No test was run for ethnicity, because all randomized subjects are in the same category.

## Limitations and next steps

- The three unconfirmed events are recorded in the treatment period but started in the same month or year as the first dose, so the dates alone cannot confirm the order.
- Many SAPs count an event with a partial date as treatment-emergent unless the available date shows that it started before treatment. A full study would set this rule in advance.
- In a full study, I would confirm the end of the treatment-emergent period with the study team before producing any tables.

## Reference

[1] International Conference on Harmonisation. *ICH Harmonised Tripartite Guideline E9: Statistical Principles for Clinical Trials*. Step 4 version, 5 February 1998. Glossary, "Treatment Emergent", p. 35. https://database.ich.org/sites/default/files/E9_Guideline.pdf
