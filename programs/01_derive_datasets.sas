/******************************************************
PROJECT NAME:		Data Cleaning and Configuration
AUTHOR:				Katherine Garcia-Rosales
DATE CREATED:		27/08/2026
DATE LAST UPDATED:	31/12/2026
PURPOSE:			This program imports SDTM source 
datasets, performs data cleaning, derives analysis 
variables, and creates analysis-ready datasets that 
will be used for tables.

OUTPUT DATASET:
- dispo_demo_dv		: Subjects disposition dataset
- random_sub		: Randomized subjects
- ae_random_sub_dv	: AE of randomized subjects 
- ae_random_excl	: AE by SOC and PT of randomized subjects
 
******************************************************/




/*Run 00_setup.sas first: it defines the RAW and DB libraries*/


/*--------------------- Data Import --------------------*/
/* Import macro
Purpose: 	importing all worksheets from the SDTM workbook 
			and create a clean independent dataset.
*/
%macro importdb (sheet=, dsname=);
	data work.&dsname.;
		set raw."&sheet."n;
	
		/*Standardizing text values by replacing multiple spaces
		with a single space, and removing leading and trailing spaces.*/
		array chars _character_;
		do  over chars;
			chars = strip(prxchange('s/\s+/ /', -1, chars));
		end;
run;
%mend importdb;
%importdb (sheet=AE, dsname=ae_db); 		/*Adverse events*/
%importdb (sheet=DM, dsname=demo_db); 		/*Demographics*/
%importdb (sheet=DS, dsname=ds_db); 		/*Disposition */
%importdb (sheet=SE, dsname=se_db); 		/*Subject Elements*/
%importdb (sheet=SU, dsname=su_db); 		/*Substance Use*/
%importdb (sheet=SUPPAE, dsname=supp_db); 	/*Supplemental Qualifiers for AE*/
%importdb (sheet=VS, dsname=vs_db); 		/*Vital Signs*/


/*--------------------------------------------------------- 
DATA JUDGMENT CALLS

Needed to make assumptions for two USUBJID (ending in 30 and 33)
as they had blank ARM values in the demo_db and no eligibility
category data in the ds_db.
Additionally, there were five (5) records with partial data for
AESTDTC and AESTDY is consequently missing for the same five records. 
TX_AE (derived variable) is classified only if the whole start month falls
within the subject's treatment period (from SE) or after it. This applies
to one record each. The other three are set to "Unconfirmed" rather than
guessing the status
---------------------------------------------------------*/



/*--------------------------------------------------------- 
		Creating Demographic and Disposition Dataset

ds_db provides subjects status information and demo_db provides
subject level demographic characteristics data

Left joining preserves all disposition records with matching
demographic data. Joining demographic and disposition datasets
by USUBJID.
----------------------------------------------------------*/
proc sql;
	create table dm_disp as 
	select *
	from ds_db as a
	left join demo_db as b
	on a.USUBJID = b.USUBJID;
quit;
/*QC: sorted copy for review. The dataset used below is not changed*/
proc sort data=dm_disp out=dm_disp_qc; by USUBJID DSSEQ; run;


/*--------------------------------------------------------- 
						Variable Derivation 
Creating variables that capture enrollment status, randomized
subject status, and reasons for discontinuation.
-----------------------------------------------------------*/
/*Formats for the derived variables*/
proc format;
	value enrolled
		1 = "1=Screening Failure"
		2 = "2=Randomized Subject";
	value random
		1 = "1=Completed"
		2 = "2=Discontinued"
		3 = "3=Ongoing";
	value discont
		1 = "1=adverse events"
		2 = "2=death"
		3 = "3=lack of efficacy"
		4 = "4=lost to follow-up"
		5 = "5=withdrawn by subj."
		6 = "6=physician decision"
		7 = "7=protocol deviation"
		8 = "8=non-compliance w drug"
		9 = "9=pregnancy"
		10 = "10=study terminated by sponsor" 
		11 = "11=other";
run;



/*Determine subject enrollment status:
PATIENT ENROLLED STATUS - applies to ALL enrolled subjects
1 = Screening failure: DS eligibility disposition event exist, or ARMCD
						status is blank/screened failed with no matching
						DS records (this is a data gap to discuss). Subject
						did not progress into randomized treatment
2 = Randomized subjects: DS eligibility milestone is randomized. Subject 
						successfully passed screening and was randomized into 
						treatment
*/
data dispo_demo_enroll;
	set dm_disp;
	if DSCAT = "DISPOSITION EVENT" and DSSCAT = "ELIGIBILITY" then PATIENT_ENROLLED_STATUS = 1;
	else if DSDECOD = "RANDOMIZED" and DSCAT = "PROTOCOL MILESTONE" and DSSCAT = "ELIGIBILITY" then PATIENT_ENROLLED_STATUS = 2;
	else if missing(ARMCD) | ARMCD ="SCRNFAIL" then PATIENT_ENROLLED_STATUS = 1; /*DATA GAP: DS does not have matching disposition
	for these records and DM shows as blank or screen failures*/
	else PATIENT_ENROLLED_STATUS = .;
	format PATIENT_ENROLLED_STATUS enrolled. ;


/*Determine status among randomized subjects only:
RANDOMIZED SUBJECT STATUS - only meaningful for PATIENT_ENROLLED_STATUS = 2
1 = Completed: 		Completed study
2 = Discontinued: 	Discontinued study 
3 = Ongoing:		Ongoing participation in study (inferred when treatment has RFSTDTC
					data and no end date of participation (RFENDTC))
*/
	if DSDECOD = "COMPLETED" and DSCAT = "DISPOSITION EVENT" and DSSCAT = "TRIAL COMPLETION" then RANDOMIZED_STATUS = 1;
	else if DSCAT = "DISPOSITION EVENT" and DSSCAT = "TRIAL COMPLETION" then RANDOMIZED_STATUS = 2;
	else if ARMCD in ("DummyG", "DummyH") and not missing(RFSTDTC) and missing(RFENDTC) then RANDOMIZED_STATUS = 3;
	else RANDOMIZED_STATUS = .;
	format RANDOMIZED_STATUS random.;

/*CDISC disposition status:
REASONS FOR DISCONTINUED - only derived for RANDOMIZED_STATUS = 2
Categories below are based on CDISC terminology
*/
	if RANDOMIZED_STATUS = 2 then do;
		select(DSDECOD);
			when ("ADVERSE EVENT") 					DISCONT_REASON=1;
			when ("DEATH") 							DISCONT_REASON=2;
			when ("LACK OF EFFICACY") 				DISCONT_REASON=3;
			when ("LOST TO FOLLOW-UP") 				DISCONT_REASON=4;
			when ("WITHDRAWAL BY SUBJECT") 			DISCONT_REASON=5;
			when ("PHYSICIAN DECISION") 			DISCONT_REASON=6;
			when ("PROTOCOL DEVIATION")				DISCONT_REASON=7;
			when ("NON-COMPLIANCE WITH STUDY DRUG")	DISCONT_REASON=8;
			when ("PREGNANCY")						DISCONT_REASON=9;
			when ("STUDY TERMINATED BY SPONSOR")	DISCONT_REASON=10;
			when ("OTHER")							DISCONT_REASON=11;
			otherwise DISCONT_REASON=11;
		end;
	end;		
	format DISCONT_REASON discont.; 
run;
/*QC: Checking derived variables*/
proc freq data=dispo_demo_enroll; table USUBJID*PATIENT_ENROLLED_STATUS*RANDOMIZED_STATUS*DISCONT_REASON/missing list; run;
proc freq data=dispo_demo_enroll; table USUBJID*PATIENT_ENROLLED_STATUS*RANDOMIZED_STATUS/missing list; run;
proc freq data=dispo_demo_enroll; table USUBJID*DSCAT*DSSCAT*PATIENT_ENROLLED_STATUS/missing list; run;
proc freq data=dispo_demo_enroll; table USUBJID*PATIENT_ENROLLED_STATUS/missing list; run;



/*--------------------------------------------------------- 
				Retaining one record per subject

Creating a dataset that contains one record per USUBJID with 
the enrollment status. This will be used for Table 14.1.1.
-----------------------------------------------------------*/
*sorting by USUBJID first;
proc sort data=dispo_demo_enroll; by USUBJID; run;

/*QC: subject should not have more than one enrollment status or randomized status
If any rows are returned, further investigation is needed. */
proc sql;
	select USUBJID from dispo_demo_enroll
	group by USUBJID
	having count(distinct PATIENT_ENROLLED_STATUS) > 1
		or count(distinct RANDOMIZED_STATUS) > 1;
quit;
*result no row - good news!;

/*Retaining derived values while going through each disposition record
belonging to the same USUBJID. 
Temporarily store the most relevant values and output a single
summarized record for each USUBJID.
/* Once the final record for a subject is reached, a single consolidated
subject level is retained*/
data db.dispo_demo_dv (drop=_enroll _rand _reason _trtcd);
	set dispo_demo_enroll;
	by USUBJID;
	length _trtcd $10;
	retain _enroll _rand _reason _trtcd;

	if first.USUBJID then do;
		_enroll = .;
		_rand = . ;
		_reason = .;
		_trtcd = "";
	end;

	if not missing(PATIENT_ENROLLED_STATUS) 				then _enroll = PATIENT_ENROLLED_STATUS;
	if not missing(RANDOMIZED_STATUS) 						then _rand = RANDOMIZED_STATUS;
	if not missing(DISCONT_REASON) 							then _reason = DISCONT_REASON;
	if RANDOMIZED_STATUS = 2 or PATIENT_ENROLLED_STATUS = 2 then _trtcd = ARMCD;

	if last.USUBJID then do;
		PATIENT_ENROLLED_STATUS = _enroll;
		RANDOMIZED_STATUS = _rand;
		DISCONT_REASON = _reason;
		trtcd = _trtcd;
		output;
	end;
	*drop _enroll _rand _reason _trtcd;
	format PATIENT_ENROLLED_STATUS enrolled. RANDOMIZED_STATUS random. DISCONT_REASON discont.;
run;




/*--------------------------------------------------------- 
				Randomized Subjects Dataset

Creating a dataset that includes only the randomized
subjects. This will be used for Table 14.1.2.
----------------------------------------------------------*/
data db.random_sub;
	set db.dispo_demo_dv;
	where PATIENT_ENROLLED_STATUS = 2;
run;




/*--------------------------------------------------------- 
	 Randomized Subjects and Adverse Event Dataset

Joining adverse event data for subjects who have been randomized. 
This will be used for Table 14.3.1.1.

RFXSTDTC and AESTDTC are character datetime variables. In the proc sql,
they are converted to numeric SAS dates (is8601da. / is8601dt. informats).
AESTDY is also stored as text, so it is converted to a number (AESTDY_NUM).
TXPER_END is the end of the treatment period from SE, which has one
TREATMENT record per randomized subject.
----------------------------------------------------------*/
proc sql;
	create table ae_random_sub as 
	select a.*, input(a.AESTDTC, is8601da.) as AESTDTC_NUM format=date9.,
			input(a.AESTDY, best12.) as AESTDY_NUM,
			b.trtcd, datepart(input(b.RFXSTDTC, is8601dt.)) as RFXSTDTC_NUM format=date9.,
			b.PATIENT_ENROLLED_STATUS, b.RANDOMIZED_STATUS, b.DISCONT_REASON,
			input(substr(c.SEENDTC, 1, 10), yymmdd10.) as TXPER_END format=date9.
	from ae_db as a
	left join db.random_sub as b
	on a.USUBJID = b.USUBJID
	left join se_db (where=(EPOCH = "TREATMENT")) as c
	on a.USUBJID = c.USUBJID;
quit;

/*QC: character dates against the converted dates*/
proc freq data=ae_random_sub; table AESTDTC*AESTDTC_NUM/list missing; run;
proc freq data=ae_random_sub; table RFXSTDTC_NUM/list missing; run;
proc freq data=ae_random_sub; table RFXSTDTC_NUM*AESTDTC_NUM/list missing; run;




/*--------------------------------------------------------- 
			Variable Derivation (using ae_random_sub)

Creating variables that capture treatment emergent AE status
-----------------------------------------------------------*/
/*Formats for the derived variables*/
proc format;
	value treatment_ae
		0 = "0=AE Before TX"
		1 = "1=TX Emergent AE"
		2 = "2=Unconfirmed"
		3 = "3=AE After TX Period";
run;

data db.ae_random_sub_dv;
	set ae_random_sub;
	
/*Treatment emergent AE:
0 = Event occurred before treatment - this is not considered as treatment emergent
1 = Event started on or after the first dose, during the treatment period (EPOCH).
	If only the year and month are known, the whole month must fall within the
	treatment period (first dose to TXPER_END)
2 = Unable to determine status (start date is partial and the month rules do not apply)
3 = Event started after the treatment period ended (EPOCH is follow-up) - this is
	not considered as treatment emergent. If only the year and month are known,
	the whole month must fall after the treatment period
TX_AE is derived here. It is separate from the source data flag (AETRTEM in SUPPAE),
which is not used in this program*/
	/*First and last possible start dates when only year and month are known (YYYY-MM)*/
	if length(AESTDTC) = 7 then do;
		AEST_FIRST = input(cats(AESTDTC, "-01"), yymmdd10.);
		AEST_LAST = intnx("month", AEST_FIRST, 0, "end");
	end;
	format AEST_FIRST AEST_LAST date9.;

	if missing(AESTDY_NUM) then do;
		if n(AEST_FIRST, RFXSTDTC_NUM, TXPER_END) = 3
			and AEST_FIRST >= RFXSTDTC_NUM and AEST_LAST < TXPER_END then TX_AE = 1;
		else if n(AEST_FIRST, TXPER_END) = 2 and AEST_FIRST >= TXPER_END then TX_AE = 3;
		else TX_AE = 2;
	end;
	else if AESTDTC_NUM >= RFXSTDTC_NUM and AESTDY_NUM >= 1 and EPOCH = "TREATMENT" then TX_AE = 1;
	else if AESTDTC_NUM >= RFXSTDTC_NUM and AESTDY_NUM >= 1 and EPOCH = "FOLLOW-UP" then TX_AE = 3;
	else if AESTDTC_NUM < RFXSTDTC_NUM and AESTDY_NUM < 0 then TX_AE = 0;
	/*No rule applies: leave missing and write a warning to the log*/
	else do;
		TX_AE = .;
		put "WARN" "ING: TX_AE not classified: " USUBJID= AESEQ= EPOCH= AESTDTC= AESTDY=;
	end;

	format TX_AE treatment_ae. ;
run;
/*QC: every event should have a TX_AE value. TX_AE = 1 should only appear with
EPOCH = TREATMENT, and TX_AE = 3 with EPOCH = FOLLOW-UP, except for one event
each with a partial start date and a blank EPOCH*/
proc freq data=db.ae_random_sub_dv; table TX_AE*EPOCH/list missing; run;

/*QC: TX_AE against the dates it is based on*/
proc freq data=db.ae_random_sub_dv; table TX_AE*RFXSTDTC_NUM*AESTDTC_NUM*AESTDY/list missing; run;

 




/*--------------------------------------------------------- 
	Subset Randomized Subjects with Adverse Events

Keeping only treatment-emergent adverse events by system organ class (AESOC)
This will be used for Table 14.3.1.2.
----------------------------------------------------------*/
proc sort data=db.ae_random_sub_dv(where=(TX_AE = 1))
		out=db.ae_random_excl;
	by AESOC;
run;
/*n=30*/
