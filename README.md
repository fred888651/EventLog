# Read Windows event log, scheduled to run every 15 minutes, forever 

# System Error/Warning/Information 
# Application Error/Warning/Information 
# Security

# Event Data 
# Store event data for all types in full cliXML format, in separate files, full format, null events also exported

# Graph
# Generate pie chart graph for all 7 event types, SVG format

# Historical event-count charts
# Dot-source New-EventSummarySvg.ps1, then pass one or more snapshots in the
# nested hashtable format used by Write-SummaryFile.ps1. Multiple snapshots
# create historical lines; one snapshot shows the current counts as points.
# New-EventSummarySvg -InputData @($snapshot1, $snapshot2) -SvgPath .\Graph\events.svg

# CSV
# Write CSV file, with simple event count for for all 7 event types 
# One CSV file every 15 minutes 
# One CSV file every midnight, with sum for last 24 hours

# Retention policy:
# Compress data files older than d days (cliXML) 
# Remove cliXML files that is archived "zipped"
# Remove compressed data files older than 2 x d days (zip) 

# Requirements:
# Requires powershell 7.x , runs in parallel / asynchronous mode 
# Requires adminstrator privileges, required to read security event log 
# Desinged to run fast and lightweight, good for problematic client machines, as well as servers, where deeper diagnostic data/forensic data needed  

# How to get started

# Copy all files to C:\SCRIPTS\Get-WinEventLogParallel 

# Run (as admin)  from powershell 

# .\schedule.ps1 


# "Uninstall"

# Run (as admin) from powershell 

# .\unschedule.ps1
 

# Tested with powershell 7.6.10 on Windows 10 , Windows Server 2025 Datacenter

# Use at your own risk, with great strength, comes great responsibility

# 2026 11 29 Fredrik Hedlund 
