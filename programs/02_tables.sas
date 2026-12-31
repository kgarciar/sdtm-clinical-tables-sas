/******************************************************
PROJECT NAME:		Table Output
AUTHOR:				Katherine Garcia-Rosales
DATE CREATED:		27/08/2026
DATE LAST UPDATED:	01/01/2027
PURPOSE:			Generate analysis ready tables using
the datasets created in the 01_derive_datasets.sas program.
This program creates subject disposition, demographic, and adverse
event summary tables.	
 
TABLES GENERATED:
Table 1 :Disposition of subject
Table 2 :Demographics of all randomized subjects
Table 3 :Adverse events among randomized subjects
Table 4 :Treatment emergent adverse events by SOC and PT 
		 among randomized subjects

OUTPUT FILE FORMAT: .rtf files
******************************************************/



/*-------------------- Setup ------------------*/
/*Run 00_setup.sas and 01_derive_datasets.sas first, in the same session:
they define the output path, the DB library and the formats*/


/*------------- Global reporting format -------------*/
*nodate: suppress the execution date in the output
nonumber: suppress page number
orientation: portrait layout for output files*;
options nodate nonumber orientation=portrait;
ods escapechar="^";



/*------------------- Table 1 OUTPUT -----------------
				Disposition of subject
-----------------------------------------------------*/
/*----------------------------------------------------
DENOMINATORS:
Calculate denominators used in percentage calculations.

These values become macro variables so they can be
referenced throughout the table generation process.
	n_enrolled = total enrolled subjects
	n_dummyg = randomized subjects in DummyG
	n_dummyh = randomized subjects in DummyH
	n_randtot = total randomized subjects
-----------------------------------------------------*/
proc sql noprint;
	select count(*) 						into :n_enrolled trimmed 	from db.dispo_demo_dv;
	select coalesce(sum(trtcd="DummyG"),0) 	into :n_dummyg 				from db.dispo_demo_dv;
	select coalesce(sum(trtcd="DummyH"),0) 	into :n_dummyh 				from db.dispo_demo_dv;
	select sum(PATIENT_ENROLLED_STATUS=2) 	into :n_randtot 			from db.dispo_demo_dv;
quit;

*debug statement to get a count of these variables;
%put NOTE: n_enrolled=&n_enrolled n_dummyg=&n_dummyg n_dummyh=&n_dummyh n_randtot=&n_randtot;


/*----------------------------------------------------
T1 MACRO: ROW BUILDER
Creating one reporting row at a time.

Every row in the final table represents a different
subset of subjects. Instead of writing repetitive SQL and DATA steps,
the macro allows us to create rows dynamically by specifying
	label 		= row label
	where 		= subject selection criteria
	basis=rand 	= denominator type; %s calculated using randomized
					subjects as denominator.
	headerfl 	= formatting flag
The resulting rows will be appended together to create
the final table
-----------------------------------------------------*/	
%macro add_row(label=, where=, basis=rand, headerfl=0);
	proc sql noprint;
		select coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), count(*)
			into :ng trimmed, :nh trimmed, :nt trimmed
		from db.dispo_demo_dv 
		where %unquote(&where);
	quit;

	data _row;
		length label $50 dummyg dummyh total $20;
		label = "&label";
		headerfl = &headerfl;

		%if &basis = rand %then %do;
			dummyg = catx(" ", &ng, cats("(",strip(put(divide(&ng,&n_dummyg)*100,6.1)),")"));
			dummyh = catx(" ", &nh, cats("(",strip(put(divide(&nh,&n_dummyh)*100,6.1)),")"));
			total = catx(" ", &nt, cats("(",strip(put(divide(&nt,&n_randtot)*100,6.1)),")"));
		%end;
		%else %do;
			dummyg = "";
			dummyh = "";
			total = catx(" ", &nt, cats("(",strip(put(divide(&nt,&n_enrolled)*100,6.1)),")"));
		%end;
	run;

	proc append base=t1_rows data=_row force; run;
%mend add_row;
proc datasets lib=work nolist; delete t1_rows; quit;


/*----------------------------------------------------
Building rows in the order they will print
Important: The order the macros are called determines the order
rows appear in the final report. 
	basis=enr	= %s calculated using all enrolled subjects
					as denominator.
	headerfl
				1 = Category header row
				0 = Data row
------------------------------------------------------*/
%add_row(label=Patients Enrolled, 			where=%str(1=1), basis=enr);
%add_row(label=Screening Failures, 			where=%str(PATIENT_ENROLLED_STATUS=1), basis=enr);
%add_row(label=Randomized Subjects, 		where=%str(PATIENT_ENROLLED_STATUS=2), basis=rand);
%add_row(label=Completed Study, 			where=%str(RANDOMIZED_STATUS=1), basis=rand);
%add_row(label=%str(	Ongoing), 			where=%str(RANDOMIZED_STATUS=3), basis=rand);
%add_row(label=Discontinued Study, 		where=%str(RANDOMIZED_STATUS=2), basis=rand);
%add_row(label=Reason for Discontinuation, 	where=%str(0), basis=rand, headerfl=1);

%add_row(label=%str(	Adverse Event), 		where=%str(DISCONT_REASON=1), basis=rand);
%add_row(label=%str(	Death), 				where=%str(DISCONT_REASON=2), basis=rand);
%add_row(label=%str(	Lack of Efficacy), 		where=%str(DISCONT_REASON=3), basis=rand);
%add_row(label=%str(	Lost to Follow-up), 	where=%str(DISCONT_REASON=4), basis=rand);
%add_row(label=%str(	Withdrawal by subject), where=%str(DISCONT_REASON=5), basis=rand);
%add_row(label=%str(	Physician Decision), 	where=%str(DISCONT_REASON=6), basis=rand);
%add_row(label=%str(	Protocol Deviation), 	where=%str(DISCONT_REASON=7), basis=rand);
%add_row(label=%str(	Non-compliance with Study Drug), where=%str(DISCONT_REASON=8), basis=rand);
%add_row(label=%str(	Pregnancy), 			where=%str(DISCONT_REASON=9), basis=rand);
%add_row(label=%str(	Study Terminated by Sponsor), where=%str(DISCONT_REASON=10), basis=rand);
%add_row(label=%str(	Other), 				where=%str(DISCONT_REASON=11), basis=rand);

data t1_rows;
	set t1_rows;
	if headerfl = 1 then do;
		dummyg="";
		dummyh="";
		total="";
	end;
run;

/*----------------------------------------------------
Title/footnotes/rtf output
----------------------------------------------------*/
title1 j=l "^S={fontstyle=roman fontweight=medium}Disposition of subject";
title2 j=l "^S={fontstyle=roman fontweight=medium}Table 1 - Disposition of Subjects - all enrolled subjects";
footnote1 j=l height=8pt "^S={fontstyle=roman fontweight=medium}Percentages for Screening Failures uses total enrolled as denominator.";
footnote2 j=l height=8pt "^S={fontstyle=roman fontweight=medium}Percentages for Randomized Subjects and below use each arm's own randomized N for that treatment arm.";

ods rtf file="&output./table1_disposition.rtf" style=journal bodytitle;

/*----------------------------------------------------
PROC REPORT

Reads the custom row dataset and renders the final
RTF table.
All summary calculations have already been performed,
therefore PROC REPORT serves purely as a formatting
and display layer.
----------------------------------------------------*/
proc report data=t1_rows nowd split="~"
	style(header)={fontstyle=roman fontweight=medium};
	column label dummyg dummyh total headerfl;
	define label 	/display "" 			style(column)={just=left cellwidth=3in asis=on};
	define dummyg 	/display "DummyG~N (%)" style(column)={just=center cellwidth=1.4in};
	define dummyh 	/display "DummyH~N (%)" style(column)={just=center cellwidth=1.4in};
	define total 	/display "Total~N (%)" 	style(column)={just=center cellwidth=1.4in};
	define headerfl / noprint;

	compute label;
		if headerfl = 1 then call define(_col_,  "style",  "style={fontweight=light}");
	endcomp;
run;

ods rtf close;
title;
footnote;








/*------------------- Table 2 OUTPUT -----------------
			Demographics - all randomized subjects
Table 2 - Demographics / Baseline Characteristics for all randomized subjects
(PATIENT_ENROLLED_STATUS = 2) univariate descriptive demographic characteristics
including p-values at the end of each characteristic. 

Includes:
	- Continuous variables (Age)
	- Categorical variables (Sex, Race, Ethnicity)
	- Statistical comparison p-values

P-value: for continuous variables, t-test will be applied with an alpha threshold of 0.05; 
for categorical variables, Fisher's exact test will be applied because the cell counts are small.
-----------------------------------------------------*/
proc sql noprint;
	select coalesce(sum(trtcd="DummyG"),0), 
		   coalesce(sum(trtcd="DummyH"),0), 
		   count(*) 
		into :n_dummyg trimmed, :n_dummyh trimmed, :n_randtot trimmed
	from db.random_sub;
quit;

proc datasets lib=work nolist; delete t2_rows; quit;


/*------------ add2_row Macro---------------
add2_row: one row = one WHERE statement condition. 
Count-based rows, n(%) by arm, denominator = each arm's own N. 
This is not an event count, this only works because random_sub
has no duplicate USUBJID. 
Using the subset data, random_sub, instead of dispo_demo_dv*/	
%macro add2_row(label=, where=, headerfl=0);
	proc sql noprint;
		select coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), count(*)
			into :ng trimmed, :nh trimmed, :nt trimmed
		from db.random_sub
		where %unquote(&where);
	quit;

	data _row;
		length label $50 dummyg dummyh total $20;
		label = "&label";
		headerfl = &headerfl;
		dummyg = catx(" ", &ng, cats("(",strip(put(divide(&ng,&n_dummyg)*100,6.1)),")"));
		dummyh = catx(" ", &nh, cats("(",strip(put(divide(&nh,&n_dummyh)*100,6.1)),")"));
		total = catx(" ", &nt, cats("(",strip(put(divide(&nt,&n_randtot)*100,6.1)),")"));
	run;

	proc append base=t2_rows data=_row force; run;
%mend add2_row;

proc datasets lib=work nolist; delete t2_rows; quit;

/*----------------------------------------------------
Continuous Variable Row Builder

Creates summary statistic rows. The statistic to calculate
is passed as a macro parameter, allowing reuse for any
numeric variable.
----------------------------------------------------*/
%macro add_num_row(label=, stat=, var=, fmt=8.1);
	proc sql noprint;
	*Dynamically execute requested statistic. Ex: mean(AGE);
		select put(&stat(&var),&fmt.) into :vg trimmed from db.random_sub where trtcd="DummyG";
		select put(&stat(&var),&fmt.) into :vh trimmed from db.random_sub where trtcd="DummyH";
		select put(&stat(&var),&fmt.) into :vt trimmed from db.random_sub;
	quit;
	data _row;
		length label $50 dummyg dummyh total $20;
		label = "&label"; dummyg = "&vg"; dummyh = "&vh"; total = "&vt"; headerfl = 0;
	run;
	proc append base=t2_rows data=_row force; run;
%mend add_num_row;

/*----------------------------------------------------
Statistical Testing: 
Continuous Variables: Two-sample t-test
Categorical Variables: Fisher's Exact Test. Due to small sample
						size therefore Fisher's test is 
						preferred to chi-square due to sparse 
						cell counts.
----------------------------------------------------*/
%macro add_pval_row(label=, pval=);
	data _row;
		length label $50 dummyg dummyh total $20;
		label = "&label"; dummyg = ""; dummyh = ""; total = "&pval"; headerfl = 0;
	run;
	proc append base=t2_rows data=_row force; run;
%mend add_pval_row;

*adding blank rows;
%macro add_blank_row;
	data _row;
		length label $50 dummyg dummyh total $20;
		label = " "; dummyg = ""; dummyh = ""; total = ""; headerfl = 0;
	run;
	proc append base=t2_rows data=_row force; run;
%mend add_blank_row;

/*-----------Building rows in the order they will print*/
/*Age*/
%add2_row(label=%str(Age [years]), 	where=%str(0), headerfl=1);
%add_num_row(label=%str(	n), 		stat=n,  var=AGE, fmt=8.0);
%add_num_row(label=%str(	Missing), 	stat=nmiss, var=AGE, fmt=8.0);
%add_num_row(label=%str(	Mean), 		stat=mean, var=AGE, fmt=8.1);
%add_num_row(label=%str(	SD), 		stat=std, var=AGE, fmt=8.2);
%add_num_row(label=%str(	Min), 		stat=min, var=AGE, fmt=8.0);
%add_num_row(label=%str(	Median), 	stat=median, var=AGE, fmt=8.1);
%add_num_row(label=%str(	Max), 		stat=max, var=AGE, fmt=8.0);

ods output ttests=age_ttest;
proc ttest data=db.random_sub;
	class trtcd;
	var AGE;
run;
ods output close;

proc sql noprint;
	select put(probt, pvalue6.4) into :age_pval trimmed
	from age_ttest where method="Pooled";
quit;

%add_pval_row(label=%nrstr(p-value^{super 1}), pval=&age_pval);
%add_blank_row;

/*Gender*/
%add2_row(label=%str(Gender N [%]), where=%str(0), headerfl=1);
%add2_row(label=%str(	Male), 		where=%str(SEX="M"));
%add2_row(label=%str(	Female),	where=%str(SEX="F"));

ods output fishersexact=sex_fisher;
proc freq data=db.random_sub;
	tables trtcd*SEX / fisher;
run;
ods output close;

/*uncomment to verify again Fisher's exact output
proc print data=sex_fisher; run;*/

proc sql noprint;
	select put(nvalue1, pvalue6.4) into :sex_pval trimmed
	from sex_fisher
	where name1 in ("XPR2_P", "_XPR2_P_") or label1 contains "Two-sided";
quit;
%add_pval_row(label=%nrstr(p-value^{super 2}), pval=&sex_pval);
%add_blank_row;

/*Race
Race categories reflect RACE values in the data (verified using PROC FREQ).
This does not use a generic list of race values*/
%add2_row(label=%str(Race N [%]), 	where=%str(0), headerfl=1);
%add2_row(label=%str(	White), where=%str(RACE="WHITE"));
%add2_row(label=%str(	Asian), where=%str(RACE="ASIAN"));
%add2_row(label=%str(	Multiple), where=%str(RACE="MULTIPLE"));

ods output fishersexact=race_fisher;
proc freq data=db.random_sub;
	tables trtcd*RACE / fisher;
run;
ods output close;

/*uncomment to verify again Fisher's exact output
proc print data=race_fisher; run;*/

proc sql noprint;
	select put(nvalue1, pvalue6.4) into :race_pval trimmed
	from race_fisher
	where name1 in ("XPR2_P", "_XPR2_P_") or label1 contains "Two-sided";
quit;

%add_pval_row(label=%nrstr(p-value^{super 2}), pval=&race_pval);
%add_blank_row;

/*Ethnicity:
Fisher's Exact Test cannot be computed when all subjects belong
to a single category. EX: 100% Hispanic
When no variability exists, report "NR" rather than attempting statistical testing.*/
%add2_row(label=%str(Ethnicity N [%]), 			where=%str(0), headerfl=1);
%add2_row(label=%str(	Hispanic or Latino), 	where=%str(ETHNIC="HISPANIC OR LATINO"));
%add2_row(label=%str(	Not Hispanic or Latino),where=%str(ETHNIC="NOT HISPANIC OR LATINO"));

*first checking whether Fisher's can be calculated.;
proc sql noprint;
	select sum(upcase(ETHNIC)="HISPANIC OR LATINO"),
		   sum(upcase(ETHNIC)="NOT HISPANIC OR LATINO") 
		   into :n_hispanic trimmed, :n_nonhisp trimmed
		from db.random_sub;
quit;

%if &n_hispanic = 0 or &n_nonhisp = 0 %then %do;
	%let ethnic_pval = NR; /*not computable-no variation in one category*/
%end;
%else %do;

	ods output fishersexact=ethnic_fisher;
	proc freq data=db.random_sub;
		tables trtcd*ETHNIC / fisher;
	run;
	ods output close; 

	/*uncomment to verify again Fisher's exact output
	proc print data=ethnic_fisher; run;*/
	proc sql noprint;
		select put(nvalue1, pvalue6.4)
			into :ethnic_pval trimmed
		from ethnic_fisher
		where name1 in ("XPR2_P", "_XPR2_P_") or label1 contains "Two-sided";
	quit;
%end;

%add_pval_row(label=%nrstr(p-value^{super 2}), pval=&ethnic_pval);
%add_blank_row;

/*Header*/
data t2_rows; set t2_rows;
	if headerfl = 1 then do; dummyg = ""; dummyh = ""; total = ""; end;
run;



/*-----------Title/footnotes/rtf output*/
title1 j=l "^S={fontstyle=roman fontweight=medium}Demographics";
title2 j=l "^S={fontstyle=roman fontweight=medium}Table 2 - Demographics - all randomized subjects";
footnote1 j=l height=8pt "^S={fontstyle=roman fontweight=medium}1 p-value was calculated from t-test.";
footnote2 j=l height=8pt "^S={fontstyle=roman fontweight=medium}2 p-value was calculated from Fisher's exact test for homogeneity.";
footnote3 j=l height=8pt "^S={fontstyle=roman fontweight=medium}NR = Not reported; all subjects fall in a single category.";

ods rtf file="&output./table2_demo.rtf" style=journal bodytitle;
proc report data=t2_rows nowd split="~"
	style(header)={fontstyle=roman fontweight=medium};
	column label dummyg dummyh total headerfl;
	define label 	/display "" 			style(column)={just=left cellwidth=3in asis=on};
	define dummyg 	/display "DummyG~N (%)" style(column)={just=center cellwidth=1.4in};
	define dummyh 	/display "DummyH~N (%)" style(column)={just=center cellwidth=1.4in};
	define total 	/display "Total~N (%)" 	style(column)={just=center cellwidth=1.4in};
	define headerfl / noprint;

	compute label;
		if headerfl = 1 then call define(_col_,  "style",  "style={fontweight=light}");
	endcomp;
run;

ods rtf close;
title;
footnote;






/*------------------- Table 3 ------------------
Adverse Event 
Table 3 - Overview of adverse events -  all randomized subjects
This table will include number of patients and number of events 
(one patient could have multiple events).

SAMPLE: randomized sample (PATIENT_ENROLLED_STATUS = 2)
Dataset name: ae_random_sub_dv
------------------------------------------------*/

options nodate nonumber orientation=portrait;
ods escapechar="^";

proc sql noprint;
	select coalesce(sum(trtcd="DummyG"),0), 
		   coalesce(sum(trtcd="DummyH"),0), 
		   count(*) 
		into :n_dummyg trimmed, :n_dummyh trimmed, :n_randtot trimmed
	from db.random_sub;
quit;

proc datasets lib=work nolist; delete t3_rows; quit;


/*----------------------------------------------------
AE Row Builder
Patient Counts (N): Count unique USUBJID values
Event Counts (E): Count total AE records
----------------------------------------------------*/
%macro add3_row(label=, where=, headerfl=0);
	proc sql noprint;
	*Count unique patients-A subject can only contribute once to N regardless
of how many events they experienced;
		select count(distinct case when trtcd="DummyG" then USUBJID end),
			   count(distinct case when trtcd="DummyH" then USUBJID end),
			   count(distinct USUBJID),
			   coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), 
			  /*Count total event records*/
			   count(*)
			   into :ng trimmed, :nh trimmed, :nt trimmed, :eg trimmed, :eh trimmed, :et trimmed
		from db.ae_random_sub_dv
		where %unquote(&where);
	quit;

	data _row;
		length label $100 dummyg dummyh total $40;
		label = "&label";
		headerfl = &headerfl;
		dummyg = catx(" ", &ng, cats("(",strip(put(divide(&ng,&n_dummyg)*100,6.1)),")"), &eg);
		dummyh = catx(" ", &nh, cats("(",strip(put(divide(&nh,&n_dummyh)*100,6.1)),")"), &eh);
		total = catx(" ", &nt, cats("(",strip(put(divide(&nt,&n_randtot)*100,6.1)),")"), &et);
	run;
	proc append base=t3_rows data=_row force; run;
%mend add3_row;

/*-----------Building rows in the order they will print
AESDTH is expected to show 0 across all the columns. This was verified using PROC FREQ*/
%add3_row(label=Total, 			where=%str(not missing(AETERM)));
%add3_row(label=Treatment emergent AE,					 where=%str(TX_AE=1));
%add3_row(label=Serious AE, 							 where=%str(TX_AE=1 and AESER = "Y"));
%add3_row(label=Non-Serious AE, 						 where=%str(TX_AE=1 and AESER = "N"));
%add3_row(label=AEs leading to death, 					 where=%str(TX_AE=1 and AESDTH = "Y"));
%add3_row(label=AEs leading to withdrawal of study drug, where=%str(TX_AE=1 and AEACN = "DRUG WITHDRAWN"));
/*Not treatment emergent: shown so that serious AEs starting in follow-up are still reported*/
%add3_row(label=Serious AE after treatment period, 		 where=%str(TX_AE=3 and AESER = "Y"));
/*Partial start dates: shown so that events left out of the treatment emergent count are visible*/
%add3_row(label=AE with unconfirmed timing, 			 where=%str(TX_AE=2));


/*-----------Title/footnotes/rtf output*/
title1 j=l "^S={fontstyle=roman fontweight=medium}Adverse Events";
title2 j=l "^S={fontstyle=roman fontweight=medium}Table 3 - Overview of adverse events - all randomized subjects";
footnote1 j=l height=8pt "^S={fontstyle=roman fontweight=medium}N: number of patients.";
footnote2 j=l height=8pt "^S={fontstyle=roman fontweight=medium}E: number of events.";
footnote3 j=l height=8pt "^S={fontstyle=roman fontweight=medium}AE: adverse event.";
footnote4 j=l height=8pt "^S={fontstyle=roman fontweight=medium}Treatment emergent AE: started on or after the first dose and during the treatment period.";
footnote5 j=l height=8pt "^S={fontstyle=roman fontweight=medium}All rows except Total, Serious AE after treatment period and AE with unconfirmed timing count treatment emergent AEs only.";
footnote6 j=l height=8pt "^S={fontstyle=roman fontweight=medium}AE with unconfirmed timing: start date is partial and does not show whether the event was treatment emergent.";

ods rtf file="&output./table3_adverse_event.rtf" style=journal bodytitle;
proc report data=t3_rows nowd split="~"
	style(header)={fontstyle=roman fontweight=medium};
	column label dummyg dummyh total headerfl;
	define label 	/display "" 			  style(column)={just=left cellwidth=3in asis=on};
	define dummyg 	/display "DummyG~N (%) E" style(column)={just=center cellwidth=1.4in};
	define dummyh 	/display "DummyH~N (%) E" style(column)={just=center cellwidth=1.4in};
	define total 	/display "Total~N (%) E"  style(column)={just=center cellwidth=1.4in};
	define headerfl / noprint;

	compute label;
    if headerfl=1 then
        call define(_col_,'style','style={fontweight=bold}');
endcomp;
run;

ods rtf close;
title;
footnote;






/*------------------- Table 4 ------------------
Table 4 - Treatment emergent adverse events by SOC and PT - all randomized subjects

Treatment-Emergent Adverse Events:
Level 0 - Overall Summary
Level 1 - System Organ Class (SOC)
Level 2 - Preferred Term (PT)

SAMPLE: ALL randomized sample (PATIENT_ENROLLED_STATUS = 2) who have adverse events
(TX_AE = 1).
Dataset name: ae_random_excl
------------------------------------------------*/

/*----------------------------------------------------
Generic AE Summarization Macro
	level 0 - overall
	level 1 - SOC only
	level 2 - SOC + PT
Using a LEVEL parameter allows a single macro to
generate all aggregation levels needed for the final table.
------------------------------------------------*/	
%macro ae_sum(outds=, level=);
	proc sql;
		create table &outds as
		select 
			%if &level >= 1 %then %do; AESOC, %end;
			%if &level = 2 %then %do; AEDECOD, %end;
			count(distinct case when trtcd="DummyG" then USUBJID end) as ng,
			count(distinct case when trtcd="DummyH" then USUBJID end) as nh,
			count(distinct USUBJID) as nt,
			coalesce(sum(trtcd="DummyG"),0) as eg, 
			coalesce(sum(trtcd="DummyH"),0) as eh, 
			count(*) as et
		from db.ae_random_excl
		%if &level=2 %then %do;
			/*Lowest reporting level*/
			group by AESOC, AEDECOD
		%end;
		%else %if &level = 1 %then %do;
			group by AESOC
		%end;
		; /*ends the CREATE TABLE statement at every level*/
	quit;

	data &outds;
		length AESOC $200 AEDECOD $200;
		set &outds;
		%if &level = 0 %then %do; 
			AESOC=""; 
			AEDECOD=""; 
		%end;
		%else %if &level = 1 %then %do;
			AEDECOD=""; 
		%end;
		level = &level;
	run;
%mend ae_sum;
%ae_sum(outds=t4_overall, 		level=0);
%ae_sum(outds=t4_soc_summary, 	level=1);
%ae_sum(outds=t4_pt_summary,	level=2);
/*QC*/
/*proc contents data=t4_soc_summary varnum; run;
proc contents data=t4_pt_summary varnum; run;*/


/*------stack all three outputs created in the previous step,
then sort each by SOC (AESOC) - level 1 (SOC) sort before level 2 (PT) .*/
data t4_all;
	set t4_overall t4_soc_summary t4_pt_summary;
run;

proc sort data=t4_all;
	by  AESOC level AEDECOD;
run;

data t4_rows;
	set t4_all;
	length label $200 dummyg dummyh total $30;

	if level = 0 then do;
		label = "Number of subjects with at least one treatment emergent AE";
		headerfl = 1;
	end;
	else if level = 1 then do;
		label = strip(AESOC);
		headerfl = 1;
	end;
	else do;
		label =  "		" || strip(AEDECOD);
		headerfl = 0;
	end;

	dummyg = catx(" ", ng, cats("(",strip(put(divide(ng,&n_dummyg)*100,6.1)),")"), eg);
	dummyh = catx(" ", nh, cats("(",strip(put(divide(nh,&n_dummyh)*100,6.1)),")"), eh);
	total = catx(" ", nt, cats("(",strip(put(divide(nt,&n_randtot)*100,6.1)),")"), et);
	keep label dummyg dummyh total headerfl;
run;
/*QC: Should = 30 - matches T3 treatment emergent AE event count*/
/*proc print data=t4_rows; run;
proc sql;
	select sum(et) as total_E from t4_all where level=1;
quit;*/


/*-----------Title/footnotes/rtf output*/
title1 j=l "^S={fontstyle=roman fontweight=medium}Adverse Events";
title2 j=l "^S={fontstyle=roman fontweight=medium}Table 4 - Treatment emergent adverse events by SOC and PT - all randomized subjects";
footnote1 j=l height=8pt "^S={fontstyle=roman fontweight=medium}N: number of patients.";
footnote2 j=l height=8pt "^S={fontstyle=roman fontweight=medium}E: number of events.";
footnote3 j=l height=8pt "^S={fontstyle=roman fontweight=medium}AE: adverse events.";
footnote4 j=l height=8pt "^S={fontstyle=roman fontweight=medium}Treatment emergent AE: started on or after the first dose and during the treatment period.";

ods rtf file="&output./table4_adverse_event_SOC.rtf" style=journal bodytitle;
proc report data=t4_rows nowd split="~"
	style(header)={fontstyle=roman fontweight=medium};
	column label dummyg dummyh total headerfl;
	define label 	/display "" 			  style(column)={just=left cellwidth=3in asis=on};
	define dummyg 	/display "DummyG~N (%) E" style(column)={just=center cellwidth=1.4in};
	define dummyh 	/display "DummyH~N (%) E" style(column)={just=center cellwidth=1.4in};
	define total 	/display "Total~N (%) E"  style(column)={just=center cellwidth=1.4in};
	define headerfl / noprint;

	compute label;
    if headerfl=1 then call define(_col_,'style','style={fontweight=bold}');
endcomp;
run;

ods rtf close;
title;
footnote;
