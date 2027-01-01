/******************************************************
PROJECT NAME:		Table Output
AUTHOR:				Katherine Garcia-Rosales
DATE CREATED:		27/08/2026
DATE LAST UPDATED:	01/01/2027
PURPOSE:			Generate the summary tables from the datasets
created in the 01_derive_datasets.sas program. The layouts follow the
style of a clinical study report.

TABLES GENERATED:
Table 14.1.1	: Subject disposition (all enrolled subjects)
Table 14.1.2	: Demographics (randomized subjects)
Table 14.3.1.1	: Overview of treatment-emergent adverse events
				  (randomized subjects)
Table 14.3.1.2	: Treatment-emergent adverse events by SOC and PT
				  (randomized subjects)

OUTPUT FILE FORMAT: .rtf files
******************************************************/


/*-------------------- Setup ------------------*/
/*Run 00_setup.sas and 01_derive_datasets.sas first, in the same session:
they define the output path, the DB library and the formats*/


/*------------- Global reporting format -------------*/
/*nodate/nonumber: the date and page number are written in the titles and
footnotes instead*/
options nodate nonumber orientation=landscape
		topmargin=1in bottommargin=1in leftmargin=1in rightmargin=1in;
ods escapechar="^";

/*Text style for titles and footnotes, and the font used in every table.
A fixed-width font keeps the numbers lined up*/
%let txt = ^S={fontstyle=roman fontweight=medium fontfamily='Courier New' fontsize=9pt};
%let cellfont = fontfamily='Courier New' fontsize=9pt;

/*Date and time of the run, printed in the last footnote*/
%let rundt = %sysfunc(date(), date9.) %sysfunc(time(), tod5.);


/*----------------------------------------------------
DENOMINATORS, used in the percentages and column headers
	n_enrolled	= total enrolled subjects
	n_g			= randomized subjects in DummyG
	n_h			= randomized subjects in DummyH
	n_t			= total randomized subjects
-----------------------------------------------------*/
proc sql noprint;
	select count(*), max(STUDYID)
		into :n_enrolled trimmed, :studyid trimmed
	from db.dispo_demo_dv;
	select coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), count(*)
		into :n_g trimmed, :n_h trimmed, :n_t trimmed
	from db.random_sub;
quit;
%put NOTE: n_enrolled=&n_enrolled n_g=&n_g n_h=&n_h n_t=&n_t studyid=&studyid;



/*====================================================
				SHARED MACROS
Each table is built one row at a time. Every row has the same
variables, so the macros below can be used by all four tables:
	label				= row label
	indent				= indent level of the label (0, 1 or 2)
	g_n, h_n, t_n		= n (%) or statistic: DummyG, DummyH, total
	g_e, h_e, t_e		= number of events
	pval				= p-value
====================================================*/

/*Defines the row variables and sets them to blank*/
%macro row_vars;
	length label $200 indent 8 g_n h_n t_n $60 g_e h_e t_e $8 pval $30;
	call missing(label, indent, g_n, h_n, t_n, g_e, h_e, t_e, pval);
%mend row_vars;

/*Writes n (%) as text. The part after n is always 7 characters, or nothing
when n is 0, so the numbers line up: "4 (66.7)", "1 ( 5.6)", "6  (100)", "0"*/
%macro npct(out=, n=, denom=);
	_pct = divide(&n, &denom) * 100;
	if &n = 0 then &out = "0";
	else if _pct >= 99.95 then &out = strip(put(&n, 8.)) || "  (100)";
	else &out = strip(put(&n, 8.)) || " (" || put(_pct, 4.1) || ")";
	drop _pct;
%mend npct;

/*Adds a row with a label only: a section heading, or a blank line when the
label is left empty*/
%macro add_label(ds=, label=, indent=0, pval=);
	data _row;
		%row_vars
		label = "&label";
		indent = &indent;
		pval = "&pval";
	run;
	proc append base=&ds data=_row force; run;
%mend add_label;

/*Pads one value so that its first number lines up down the column.
WIDTH is the longest text that can follow the first number*/
%macro pad(var=, width=);
	if not missing(&var) then do;
		_p = notdigit(trim(&var));
		if _p = 0 then _k = &width;
		else _k = &width - (length(&var) - _p + 1);
		if _k > 0 then &var = trim(&var) || "^{nbspace " || strip(put(_k, 8.)) || "}";
	end;
	drop _p _k;
%mend pad;

/*Final step before printing: indents the labels and lines up the numbers*/
%macro finish(ds=, width=7);
	data &ds;
		set &ds;
		if indent > 0 then
			label = "^{nbspace " || strip(put(indent * 3, 8.)) || "}" || trim(label);
		%pad(var=g_n, width=&width)
		%pad(var=h_n, width=&width)
		%pad(var=t_n, width=&width)
	run;
%mend finish;

/*Titles: study and page number, then table number, title and population*/
%macro titles(num=, title=, pop=);
	title1 j=l "&txt.Study &studyid" j=r "&txt.Page ^{thispage} of ^{lastpage}";
	title2 " ";
	title3 j=c "&txt.Table &num";
	title4 j=c "&txt.&title";
	title5 j=c "&txt.&pop";
	title6 " ";
%mend titles;

/*Prints a table with one n (%) column per arm (events=0), or with an extra
column for the number of events (events=1). PVALUE=1 adds a p-value column and
leaves n (%) out of the headers, because that table mixes statistics*/
%macro print_table(ds=, file=, events=0, pvalue=0, total_n=&n_t);
	ods rtf file="&output./&file" style=journal;

	proc report data=&ds nowd split="~"
		style(report)={cellpadding=2pt}
		style(header)={fontstyle=roman fontweight=medium just=center &cellfont}
		style(column)={&cellfont};

		%if &events = 1 %then %do;
			column label
				("DummyG~(N=&n_g)" g_n g_e)
				("DummyH~(N=&n_h)" h_n h_e)
				("Total~(N=&total_n)" t_n t_e);
			define label / display " " style(column)={just=left cellwidth=3.8in asis=on};
			define g_n / display "n (%)" style(header)={just=right} style(column)={just=right cellwidth=1.2in asis=on};
			define h_n / display "n (%)" style(header)={just=right} style(column)={just=right cellwidth=1.2in asis=on};
			define t_n / display "n (%)" style(header)={just=right} style(column)={just=right cellwidth=1.2in asis=on};
			define g_e / display "E" style(header)={just=right} style(column)={just=right cellwidth=0.45in};
			define h_e / display "E" style(header)={just=right} style(column)={just=right cellwidth=0.45in};
			define t_e / display "E" style(header)={just=right} style(column)={just=right cellwidth=0.45in};
		%end;
		%else %do;
			column label g_n h_n t_n %if &pvalue = 1 %then pval;;
			define label / display " " style(column)={just=left cellwidth=3.2in asis=on};
			define g_n / display %if &pvalue = 1 %then "DummyG~(N=&n_g)"; %else "DummyG~(N=&n_g)~n (%)";
				style(header)={just=right} style(column)={just=right cellwidth=1.5in asis=on};
			define h_n / display %if &pvalue = 1 %then "DummyH~(N=&n_h)"; %else "DummyH~(N=&n_h)~n (%)";
				style(header)={just=right} style(column)={just=right cellwidth=1.5in asis=on};
			define t_n / display %if &pvalue = 1 %then "Total~(N=&total_n)"; %else "Total~(N=&total_n)~n (%)";
				style(header)={just=right} style(column)={just=right cellwidth=1.5in asis=on};
			%if &pvalue = 1 %then %do;
				define pval / display "p-value" style(header)={just=right} style(column)={just=right cellwidth=1in};
			%end;
		%end;
	run;

	ods rtf close;
	title;
	footnote;
%mend print_table;

/*Start with no row datasets, so that rerunning does not duplicate rows*/
proc datasets lib=work nolist nowarn;
	delete t1_rows t2_rows t3_rows t4_rows;
quit;



/*------------------- Table 14.1.1 -------------------
			Subject disposition
All enrolled subjects. Dataset: dispo_demo_dv
-----------------------------------------------------*/
/*add1_row: counts the subjects that meet the WHERE condition.
	basis=enr	= % of enrolled subjects, shown in the total column only
	basis=rand	= % of randomized subjects in each column
	skipzero=1	= leave the row out when no subject meets the condition*/
%macro add1_row(label=, where=, basis=rand, indent=0, skipzero=0);
	proc sql noprint;
		select coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), count(*)
			into :ng trimmed, :nh trimmed, :nt trimmed
		from db.dispo_demo_dv
		where %unquote(&where);
	quit;

	%if &skipzero = 1 and &nt = 0 %then %return;

	data _row;
		%row_vars
		label = "&label";
		indent = &indent;
		%if &basis = rand %then %do;
			%npct(out=g_n, n=&ng, denom=&n_g)
			%npct(out=h_n, n=&nh, denom=&n_h)
			%npct(out=t_n, n=&nt, denom=&n_t)
		%end;
		%else %do;
			%npct(out=t_n, n=&nt, denom=&n_enrolled)
		%end;
	run;
	proc append base=t1_rows data=_row force; run;
%mend add1_row;

/*The order of the macro calls is the order of the rows in the table*/
%add1_row(label=Enrolled, 				where=%str(1=1), basis=enr);
%add1_row(label=Screening failure, 		where=%str(PATIENT_ENROLLED_STATUS=1), basis=enr);
%add_label(ds=t1_rows);
%add1_row(label=Randomized, 			where=%str(PATIENT_ENROLLED_STATUS=2));
%add1_row(label=Completed study, 		where=%str(RANDOMIZED_STATUS=1), indent=1);
%add1_row(label=Ongoing, 				where=%str(RANDOMIZED_STATUS=3), indent=1);
%add1_row(label=Discontinued study, 	where=%str(RANDOMIZED_STATUS=2), indent=1);
/*Reasons for discontinuation: only the reasons that occurred are shown*/
%add1_row(label=Adverse event, 					where=%str(DISCONT_REASON=1), indent=2, skipzero=1);
%add1_row(label=Death, 							where=%str(DISCONT_REASON=2), indent=2, skipzero=1);
%add1_row(label=Lack of efficacy, 				where=%str(DISCONT_REASON=3), indent=2, skipzero=1);
%add1_row(label=Lost to follow-up, 				where=%str(DISCONT_REASON=4), indent=2, skipzero=1);
%add1_row(label=Withdrawal by subject, 			where=%str(DISCONT_REASON=5), indent=2, skipzero=1);
%add1_row(label=Physician decision, 			where=%str(DISCONT_REASON=6), indent=2, skipzero=1);
%add1_row(label=Protocol deviation, 			where=%str(DISCONT_REASON=7), indent=2, skipzero=1);
%add1_row(label=Non-compliance with study drug, where=%str(DISCONT_REASON=8), indent=2, skipzero=1);
%add1_row(label=Pregnancy, 						where=%str(DISCONT_REASON=9), indent=2, skipzero=1);
%add1_row(label=Study terminated by sponsor, 	where=%str(DISCONT_REASON=10), indent=2, skipzero=1);
%add1_row(label=Other, 							where=%str(DISCONT_REASON=11), indent=2, skipzero=1);

%finish(ds=t1_rows);

%titles(num=14.1.1, title=Subject Disposition, pop=All Enrolled Subjects);
footnote1 j=l "&txt.n = number of subjects.";
footnote2 j=l "&txt.Enrolled and screening failure: percentages are based on all enrolled subjects (&n_enrolled).";
footnote3 j=l "&txt.All other rows: percentages are based on randomized subjects (&n_g, &n_h and &n_t).";
footnote4 j=l "&txt.Only the reasons for discontinuation that occurred are shown.";
footnote5 j=l "&txt.Source: dispo_demo_dv   Program: 02_tables.sas   Run: &rundt";
%print_table(ds=t1_rows, file=table1_disposition.rtf, total_n=&n_enrolled);



/*------------------- Table 14.1.2 -------------------
			Demographics
Randomized subjects. Dataset: random_sub (one record per subject)

P-values: two-sample t-test for age. Fisher's exact test for the
categorical variables, because the cell counts are small.
-----------------------------------------------------*/
/*add2_row: number of subjects that meet the WHERE condition*/
%macro add2_row(label=, where=, indent=1);
	proc sql noprint;
		select coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0), count(*)
			into :ng trimmed, :nh trimmed, :nt trimmed
		from db.random_sub
		where %unquote(&where);
	quit;

	data _row;
		%row_vars
		label = "&label";
		indent = &indent;
		%npct(out=g_n, n=&ng, denom=&n_g)
		%npct(out=h_n, n=&nh, denom=&n_h)
		%npct(out=t_n, n=&nt, denom=&n_t)
	run;
	proc append base=t2_rows data=_row force; run;
%mend add2_row;

/*add_num_row: summary statistics for a numeric variable.
	stat = N, MEANSD, MEDIAN or MINMAX*/
%macro add_num_row(label=, stat=, var=);
	%local expr;
	%if &stat = N %then %let expr = put(n(&var), 8.);
	%else %if &stat = MEANSD %then
		%let expr = catx(" ", put(mean(&var), 8.1), cats("(", put(std(&var), 8.2), ")"));
	%else %if &stat = MEDIAN %then %let expr = put(median(&var), 8.1);
	%else %if &stat = MINMAX %then
		%let expr = catx(", ", put(min(&var), 8.), put(max(&var), 8.));

	proc sql noprint;
		select &expr into :vg trimmed from db.random_sub where trtcd="DummyG";
		select &expr into :vh trimmed from db.random_sub where trtcd="DummyH";
		select &expr into :vt trimmed from db.random_sub;
	quit;

	data _row;
		%row_vars
		label = "&label";
		indent = 1;
		g_n = strip("&vg");
		h_n = strip("&vh");
		t_n = strip("&vt");
	run;
	proc append base=t2_rows data=_row force; run;
%mend add_num_row;

/*fisher: p-value from Fisher's exact test, saved in the macro variable OUT.
The test cannot be run when all subjects are in one category, so NR is
reported in that case*/
%macro fisher(var=, out=);
	%global &out;
	%local ncat;
	%let &out = NR;
	proc sql noprint;
		select count(distinct &var) into :ncat trimmed from db.random_sub;
	quit;

	%if &ncat > 1 %then %do;
		ods output fishersexact=_fisher;
		proc freq data=db.random_sub;
			tables trtcd*&var / fisher;
		run;
		ods output close;

		proc sql noprint;
			select put(nvalue1, pvalue6.4) into :&out trimmed
			from _fisher
			where name1 in ("XPR2_P", "_XPR2_P_") or label1 contains "Two-sided";
		quit;
		%let &out = &&&out..^{super b};
	%end;
%mend fisher;

/*T-test for age*/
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

%fisher(var=SEX, out=sex_pval);
%fisher(var=RACE, out=race_pval);
%fisher(var=ETHNIC, out=ethnic_pval);

/*Rows, in the order they will print*/
%add_label(ds=t2_rows, label=Age (years), pval=&age_pval.^{super a});
%add_num_row(label=n, 					stat=N, var=AGE);
%add_num_row(label=Mean (SD), 			stat=MEANSD, var=AGE);
%add_num_row(label=Median, 				stat=MEDIAN, var=AGE);
%add_num_row(label=%str(Min, Max), 		stat=MINMAX, var=AGE);
%add_label(ds=t2_rows);
%add_label(ds=t2_rows, label=Sex, pval=&sex_pval);
%add2_row(label=Male, 					where=%str(SEX="M"));
%add2_row(label=Female, 				where=%str(SEX="F"));
%add_label(ds=t2_rows);
/*Race categories reflect the values in the data*/
%add_label(ds=t2_rows, label=Race, pval=&race_pval);
%add2_row(label=White, 					where=%str(RACE="WHITE"));
%add2_row(label=Asian, 					where=%str(RACE="ASIAN"));
%add2_row(label=Multiple, 				where=%str(RACE="MULTIPLE"));
%add_label(ds=t2_rows);
%add_label(ds=t2_rows, label=Ethnicity, pval=&ethnic_pval);
%add2_row(label=Hispanic or Latino, 	where=%str(ETHNIC="HISPANIC OR LATINO"));
%add2_row(label=Not Hispanic or Latino, where=%str(ETHNIC="NOT HISPANIC OR LATINO"));

/*Width 10 fits the longest text after the first number: ".8 (12.19)"*/
%finish(ds=t2_rows, width=10);

%titles(num=14.1.2, title=Demographics, pop=Randomized Subjects);
footnote1 j=l "&txt.SD = standard deviation; NR = not reported, because all subjects are in a single category.";
footnote2 j=l "&txt.Sex, race and ethnicity are shown as number of subjects and percentage of N.";
footnote3 j=l "&txt.a Two-sample t-test (pooled variances).  b Fisher's exact test.";
footnote4 j=l "&txt.Source: random_sub   Program: 02_tables.sas   Run: &rundt";
%print_table(ds=t2_rows, file=table2_demo.rtf, pvalue=1);



/*------------------ Table 14.3.1.1 ------------------
			Overview of adverse events
Randomized subjects. Dataset: ae_random_sub_dv (one record per event)
-----------------------------------------------------*/
/*add3_row: for the events that meet the WHERE condition
	n = number of subjects. A subject counts once, however many events they had
	E = number of events*/
%macro add3_row(label=, where=, indent=0);
	proc sql noprint;
		select count(distinct case when trtcd="DummyG" then USUBJID end),
			   count(distinct case when trtcd="DummyH" then USUBJID end),
			   count(distinct USUBJID),
			   coalesce(sum(trtcd="DummyG"),0), coalesce(sum(trtcd="DummyH"),0),
			   count(*)
			into :ng trimmed, :nh trimmed, :nt trimmed, :eg trimmed, :eh trimmed, :et trimmed
		from db.ae_random_sub_dv
		where %unquote(&where);
	quit;

	data _row;
		%row_vars
		label = "&label";
		indent = &indent;
		%npct(out=g_n, n=&ng, denom=&n_g)
		%npct(out=h_n, n=&nh, denom=&n_h)
		%npct(out=t_n, n=&nt, denom=&n_t)
		g_e = "&eg";
		h_e = "&eh";
		t_e = "&et";
	run;
	proc append base=t3_rows data=_row force; run;
%mend add3_row;

%add3_row(label=Any AE, 						where=%str(not missing(AETERM)));
%add_label(ds=t3_rows);
%add3_row(label=Any TEAE, 						where=%str(TX_AE=1));
%add3_row(label=Related to study drug, 			where=%str(TX_AE=1 and AEREL="Y"), indent=1);
%add3_row(label=Grade 2 or higher, 				where=%str(TX_AE=1 and input(AETOXGR, 8.) >= 2), indent=1);
%add3_row(label=Serious, 						where=%str(TX_AE=1 and AESER="Y"), indent=1);
%add3_row(label=Leading to drug withdrawal, 	where=%str(TX_AE=1 and AEACN="DRUG WITHDRAWN"), indent=1);
%add3_row(label=Leading to death, 				where=%str(TX_AE=1 and AESDTH="Y"), indent=1);
%add_label(ds=t3_rows);
/*Shown so that these events stay visible although they are not TEAEs*/
%add_label(ds=t3_rows, label=Not counted as TEAEs);
%add3_row(label=%str(Serious, after treatment period), 	where=%str(TX_AE=3 and AESER="Y"), indent=1);
%add3_row(label=Unconfirmed timing, 			where=%str(TX_AE=2), indent=1);

%finish(ds=t3_rows);

%titles(num=14.3.1.1, title=Overview of Treatment-Emergent Adverse Events, pop=Randomized Subjects);
footnote1 j=l "&txt.n = number of subjects; E = number of events. Percentages are based on N.";
footnote2 j=l "&txt.AE = adverse event. TEAE = treatment-emergent AE: started on or after the first dose, during the treatment period.";
footnote3 j=l "&txt.Unconfirmed timing: the start date is partial and does not show whether the AE was treatment-emergent.";
footnote4 j=l "&txt.Source: ae_random_sub_dv   Program: 02_tables.sas   Run: &rundt";
%print_table(ds=t3_rows, file=table3_adverse_event.rtf, events=1);



/*------------------ Table 14.3.1.2 ------------------
			Treatment-emergent adverse events by SOC and PT
Randomized subjects. Dataset: ae_random_excl (TX_AE = 1 only)

Level 0 - Overall
Level 1 - System Organ Class (SOC)
Level 2 - Preferred Term (PT)
-----------------------------------------------------*/
/*ae_sum: one macro creates the counts for all three levels*/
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
		%if &level = 2 %then %do;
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
			AESOC = "";
			AEDECOD = "";
		%end;
		%else %if &level = 1 %then %do;
			AEDECOD = "";
		%end;
		level = &level;
	run;
%mend ae_sum;
%ae_sum(outds=t4_overall, 		level=0);
%ae_sum(outds=t4_soc_summary, 	level=1);
%ae_sum(outds=t4_pt_summary, 	level=2);

/*Stack the three levels*/
data t4_all;
	set t4_overall t4_soc_summary t4_pt_summary;
run;

/*Sort by the number of subjects, most common first: SOCs by their total, then
PTs within each SOC. Ties are alphabetical. The overall row has no SOC, so it
is given a high value to stay on top*/
proc sql;
	create table t4_sorted as
	select a.*, coalesce(b.nt, 9999) as soc_n
	from t4_all as a
	left join t4_soc_summary as b
	on a.AESOC = b.AESOC
	order by soc_n desc, a.AESOC, a.level, a.nt desc, a.AEDECOD;
quit;

data t4_rows;
	%row_vars
	set t4_sorted;

	if level = 0 then label = "Any TEAE";
	else if level = 1 then label = AESOC;
	else label = AEDECOD;
	indent = (level = 2);

	%npct(out=g_n, n=ng, denom=&n_g)
	%npct(out=h_n, n=nh, denom=&n_h)
	%npct(out=t_n, n=nt, denom=&n_t)
	g_e = strip(put(eg, 8.));
	h_e = strip(put(eh, 8.));
	t_e = strip(put(et, 8.));
	keep label indent g_n h_n t_n g_e h_e t_e pval;
run;

%finish(ds=t4_rows);

%titles(num=14.3.1.2, title=Treatment-Emergent Adverse Events by System Organ Class and Preferred Term, pop=Randomized Subjects);
footnote1 j=l "&txt.n = number of subjects; E = number of events. Percentages are based on N.";
footnote2 j=l "&txt.TEAE = adverse event that started on or after the first dose, during the treatment period.";
footnote3 j=l "&txt.Sorted by the total number of subjects. A subject is counted once in each row.";
footnote4 j=l "&txt.Source: ae_random_excl   Program: 02_tables.sas   Run: &rundt";
%print_table(ds=t4_rows, file=table4_adverse_event_SOC.rtf, events=1);
