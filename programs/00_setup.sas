/******************************************************
PROJECT NAME:		Project Setup
AUTHOR:				Katherine Garcia-Rosales
PURPOSE:			Defines the project location, libraries and
global options used by the other programs.

HOW TO RUN:
1. Set ROOT below to the folder that contains this project.
2. Run 00_setup.sas, 01_derive_datasets.sas and 02_tables.sas
   in that order, in the same SAS session.

EXPECTED FOLDERS UNDER ROOT:
- data/raw		: SDTM_data.xlsx
- data/derived	: derived datasets are written here
- output		: RTF tables are written here
******************************************************/

/*!!!Update this path before running!!!*/
%let root = /path/to/sdtm-clinical-tables-sas;

%let output = &root./output;

/*Derived datasets*/
libname db "&root./data/derived";

/*Assigning excel workbook as a SAS library
Each worksheet in the Excel file becomes a separate dataset
Read only protects against accidental changes*/
libname raw xlsx "&root./data/raw/SDTM_data.xlsx" access=readonly;

options validvarname=v7;
