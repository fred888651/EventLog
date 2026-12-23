# Post processing

Set-Location $homeDir
. .\Set-WindowTitle.ps1
"$($myInvocation.myCommand)" | Set-WindowTitle

[System.Collections.ArrayList]$WV = @() 

# Generate 2 CSV files, every midnight + every run (15 minutes)

		# Generate CSV every run (every 15 miutes)

		[string]$CsvFullName= Join-Path $CsvDir "welp15min.csv"

		Set-Location $homeDir

		. .\Write-CsvData.ps1
		
		# 15*60 = 15 minutes = 900 seconds 
		
		[string]$CsvFullName = Join-Path $CsvDir "welp15m.csv"
		Write-CSVdata -Seconds (15*60) -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		
		. .\Test-IsMidnight.ps1
		# . .\Test-IsEndOfWorkday.ps1
		# . .\Test-IsStartOfWorkday.ps1
		# . .\Test-IsLunch.ps1
		# . .\Test-IsWeekend.ps1

		
		# Read last 24 hours cliXML files, write append count for all event types to CSV

		if( Test-IsMidnight )
		{

			[string]$CsvFullName = Join-Path $CsvDir "welp24h.csv"
			
			# (24*4*15*60) = 24 h = 86400 seconds
			
			Write-CSVdata -Seconds (24*4*15*60) -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		}

		
		##############################################################################################################
		##############################################################################################################
		##############################################################################################################
		# CSV has enough data? 
		##############################################################################################################
		##############################################################################################################
		##############################################################################################################
		
		[boolean]$CsvHasEnoughData = $false
		[boolean]$CsvExist = (Test-Path $CsvFullName -pathtype Leaf)	
		[uint32]$MinCount = 3
		
		[string]$CsvFullName = Join-Path $CsvDir "welp15m.csv"
		[system.collections.arraylist]$a = @() 
		$a = Import-CSV -path $CsvFullName -delimiter $CsvDelimiter -Encoding UTF8 -EA silentlyContinue
		
		if( $CsvExist -AND ($a.count -ge $MinCount) )
		{
			
			$CsvHasEnoughData = $true
			Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV has enough data == $($CsvHasEnoughData) ."
			( 'a' ) | foreach-object -process { clear-variable $_ -EA silentlyContinue ; remove-variable $_ -EA silentlyContinue }
			
		}
		else
		{
				
			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV has enough data == $($CsvHasEnoughData) ."
			( 'a' ) | foreach-object -process { clear-variable $_ -EA silentlyContinue ; remove-variable $_ -EA silentlyContinue }
			
		}
		
		
		##############################################################################################################
		##############################################################################################################
		##############################################################################################################
		# Backup CSV
		##############################################################################################################
		##############################################################################################################
		##############################################################################################################
		
		if($BackupCSV -AND Test-IsMidnight -AND $CsvHasEnoughData){
		
			$DestinationPath = Join-Path $BackupDir "_Backup-CSV-$($start2).zip"
			$filter = "*.CSV"
			Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Backup $filter files to $($destinationPath) ."
			Get-ChildItem $CsvDir -file -filter $filter -WarningVariable WV | Compress-Archive -DestinationPath $DestinationPath -CompressionLevel Optimal -Force -confirm:$false -WarningVariable WV 
			$DestinationPath  = ""
			
			$filter = "*.ZIP"
			Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files from '$($backupdir)' older than '$($daysB)' [days] ."
			Get-ChildItem $BackupDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -lt (get-date).AddDays(-$daysB) } | Remove-Item -Force -confirm:$false -WarningVariable WV
			$filter = ""
			
		}
		
		
		
		# Top event id, count, providername --> CSV
		
		if( $CsvHasEnoughData )
		{

			Set-Location $homeDir
			. .\Get-Top.ps1
			
			# 15 minutes
			Get-Top -InputFolderFullName $dataDir -Seconds (15*60) -Delimiter $CSVDelimiter
		
		}
		
		
		if( Test-IsMidnight -AND $CsvHasEnoughData )
		{
			# 24 hours
			Get-Top -InputFolderFullName $dataDir -Seconds (24*60*60) -Delimiter $CSVDelimiter

		}

		
		
		# Graph every midnight (24 hours)
		if(Test-IsMidnight -AND $CsvHasEnoughData)
		{
			
			# 24*4 = 96 = last 24 hours
			# Event count System/App error/warning/info + security
			
			Set-Location $homeDir 
			. .\New-GraphLineCount24hSVG.ps1 
			New-GraphLineCount24hSVG -Last 96
		
			# Event count standard deviation System/App error/warning/info + security
			. .\New-GraphLineStdDev24hSVG.ps1 
			New-GraphLineStdDev24hSVG -Last 96
			
		}
		
		# Read CSV, last $seconds seconds, write median to CSV
		
		if($CsvHasEnoughData){
			
			Set-Location $homeDir
			. .\Write-Median.ps1
			Write-Median
			
		}

		# Read CSV, last $seconds seconds, write standard deviation (sample) to CSV
		
		if($CsvHasEnoughData){
		
			Set-Location $homeDir
			. .\Write-StandardDeviation.ps1
			Write-StandardDeviation
			
		}
		
		# Check security event log for high risk event ids 
		# Check last 15 minutes 
		# (Check 24 hours could take some time on high load servers...)
		
		if($CsvHasEnoughData)
		{

			Set-Location $homeDir
			. .\Get-SecurityRisk.ps1
			Get-SecurityRisk
			
		}
		
		
		# Write summary to windows event log (sic!)
		Write-EventLogMessage -LogName 'Application' -ProviderName "$scriptName" -Message ($summary | convertto-json -depth 3) -Id '0' -Level '4' 

		
###############################################################################
###############################################################################
###############################################################################
# Retention policy, compress/remove artefacts
###############################################################################
###############################################################################
###############################################################################

if(Test-IsMidnight)
{

# $days + $daysC + $RetentionFactor set in start.ps1
# how many days to keep data files "artefacts"

#
$DestinationPath = Join-Path $zipDir "$($start2).zip"
$filter = "*.cliXML"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Compress $filter files older than $($days) [days] ."
Get-ChildItem $dataDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Compress-Archive -DestinationPath $DestinationPath -CompressionLevel Optimal -Force -confirm:$false -WarningVariable WV 
$DestinationPath  = ""

#
$filter = "*.cliXML"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Remove compressed $filter files older than $($days) [days] ."
Get-ChildItem $dataDir -file -filter $filter -WarningVariable WV | where-object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false -WarningVariable WV

#  
$filter = "*.zip"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Remove compressed $filter files older than $($daysC) [days] ."
Get-ChildItem $zipDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -confirm:$false -WarningVariable WV 

# 
$filter = "*.txt"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files older than $($days) [days] ."
Get-ChildItem $logDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -confirm:$false -WarningVariable WV 

#
$DestinationPath = Join-Path $zipDir "Error_$($start2).zip"
$filter = "Error*.cliXML"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Compress $filter files older than $($days) [days] ."
Get-ChildItem $dataDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Compress-Archive -DestinationPath $DestinationPath -CompressionLevel Optimal -Force -confirm:$false -WarningVariable WV 
$DestinationPath  = ""

#
$filter = "Error*.zip"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Remove compressed $filter files older than $($daysC) [days] ."
Get-ChildItem $zipDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -confirm:$false -WarningVariable WV 

# 
$filter = "Error*.cliXML"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files older than $($days) [days] ."
Get-ChildItem $zipDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -confirm:$false -WarningVariable WV 

# 
$filter = "Summary*.json"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Compress $filter files older than $($days) [days] ."
$DestinationPath = Join-Path $zipDir "Summary_$($start2).zip"
Get-ChildItem $dataDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Compress-Archive -DestinationPath $DestinationPath -CompressionLevel Optimal -Force -confirm:$false -WarningVariable WV 
$DestinationPath  = ""

#
$filter = "Summary*.json"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete compressed $filter files older than $($days) [days] ."
Get-ChildItem $summaryDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false -WarningVariable WV

#
$filter = "Summary*.zip"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete compressed $filter files older than $($daysC) [days] ."
Get-ChildItem $ZipDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -Confirm:$false -WarningVariable WV 

# 
$filter = "*.SVG"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files older than $($days) [days] ."
Get-ChildItem $graphDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false -WarningVariable WV

# 
$filter = "security*risk*.json"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files older than $($days) [days] ."
Get-ChildItem $secDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false -WarningVariable WV 

#
$filter = "security*risk*.json"
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete $filter files older than $($days) [days] ."
Get-ChildItem $secDir -file -filter $filter -WarningVariable WV | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false -WarningVariable WV

} # if( Test-IsMidnight )

# $error variable to JSON file
if($Error.count -ge 1){

	Set-Location $homeDir
	
	. .\Export-ErrorCliXML.ps1 
	
	$Errors = @($Error)
	$Errors | Export-ErrorCliXML
	$Errors.clear() 

}	

Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand) Script executed in $($sw0.elapsedMilliseconds) [ms] with $($error.count) error/s ."

if($WV.count -ge 1){
			
	Write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Finished with '$($WV.count)' warning/s :"
	$WV | convertTo-JSON | foreach-object -process{ write-debug $_ }
		
}

$sw0.stop()
stop-transcript