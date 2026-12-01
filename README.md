<#
.Synopsis

   Read windows event log every 15 minutes, forever
   Export CSV with event count, Top error, full cliXML files for all event types, summary in json format 
   
   To schedule, run schedule.ps1

   Intended use is deeper diagnostic for problematic client computers
   Or servers, where you wish to keep forensic data

   Runs in parallel

   Requires powerhell 7.x

   Requires administrative privileges for security event log to be queried

.DESCRIPTION

   Exports System + application error/warning/info + security to cliXML + CSV + JSON
   Automatic retention policy, archive old cliXML using zip compression (14 days) 
   Delete old compressed files (2 x 14 days)
   
.EXAMPLE
   Get-WinEventLogParallel

.EXAMPLE
   Get-WinEventLogParallel -computerNameStartWith "SH"

.EXAMPLE
   Get-WinEventLogParallel -Hours (14*24) -verbose -debug

.Author

Fredrik Hedlund 
2026-12-01 

#>
