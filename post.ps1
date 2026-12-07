# Post processing

Set-Location $homeDir
. .\Set-WindowTitle.ps1
"$($myInvocation.myCommand)" | Set-WindowTitle

# Generate 2 CSV files, every midnight + every run (15 minutes)

		# Generate CSV every run (every 15 miutes)

		[string]$CsvFullName= Join-Path $CsvDir "welp15min.csv"

		Set-Location $homeDir

		. .\Write-CsvData.ps1
		
		# 15*60 = 15 minutes = 900 seconds 
		
		[string]$CsvFullName = Join-Path $CsvDir "welp15m.csv"
		Write-CSVdata -Seconds (15*60) -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		Set-Location $homeDir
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
		[uint32]$MinCount = '3'
		
		[string]$CsvFullName = Join-Path $CsvDir "welp15m.csv"
		[system.collections.arraylist]$a = @() 
		$a = Import-CSV -path $CsvFullName -delimiter $CsvDelimiter -Encoding UTF8 -EA silentlyContinue
		
		if( $a.count -ge $MinCount )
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
		
		
		# Top event id, count, providername --> CSV
		if( Test-IsMidnight -AND $CsvHasEnoughData )
		{

			Set-Location $homeDir
			. .\Get-Top.ps1

			Get-Top -InputFolderFullName $dataDir -Seconds (24*60*60) -CsvDelimiter $CSVDelimiter -Filter '*.cliXML'

		}

		
		# Graph every run (15 minutes)
		
		if($CsvHasEnoughData)
		{
		
			set-location $homeDir
			. .\New-EventPieChartSvg.ps1

			$CsvFileName = join-path $CsvDir "welp15m.CSV"
			$SvgPath     = join-path $graphDir "$($start2).SVG"
				
			New-EventPieChartSvg -CsvPath $CsvFileName -SvgPath $SvgPath -CsvDelimiter $CsvDelimiter 
		
		}
		
		
		# Graph every midnight (24 hours)
		if(Test-IsMidnight -AND $CsvHasEnoughData)
		{
			
			$csvFileName = join-path $CsvDir "welp24h.CSV"
			$SvgPath     = join-path $graphDir "$($start3).SVG"
			
			New-EventPieChartSvg -CsvPath $csvFileName -SvgPath $SvgPath -CsvDelimiter $CsvDelimiter
			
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
		
		# Read all latest cliXML files, write json file
		
			#Set-Location $homeDir
			#. .\Write-SummaryFile.ps1
			#Write-SummaryFile

		
###############################################################################
###############################################################################
###############################################################################
# Retention policy, compress/remove artefacts
###############################################################################
###############################################################################
###############################################################################

if(Test-IsMidnight)
{

#TESTOLLE
#[uint16]$days = 30
[uint16]$days = 7
[uint16]$daysC = 4*$days

#
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Compress cliXML older than $($days) [days] ."
$DestinationPath = Join-Path $zipDir "$($start2).zip"
Get-ChildItem $dataDir -file -filter '*.cliXML' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Compress-Archive -DestinationPath $DestinationPath -CompressionLevel Optimal -Force -confirm:$false 

#
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete uncompressed cliXML older than $($days) [days] ."
Get-ChildItem $dataDir -file -filter '*.cliXML' | where-object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false 

#  
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete compressed cliXML older than $($daysC) [days] ."
Get-ChildItem $zipDir -file -filter '*.zip' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -confirm:$false  

# 
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete transcript files older than $($days) [days] ."
Get-ChildItem $logDir -file -filter '*.txt' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -confirm:$false 

# 
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete summary/json files older than $($days) [days] ."
Get-ChildItem $summaryDir -file -filter 'summary*.json' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false 

# 
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete graph/svg files older than $($days) [days] ."
Get-ChildItem $graphDir -file -filter '*.svg' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$days) } | Remove-Item -Force -Confirm:$false 

# 
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete security risk/txt files older than $($daysC) [days] ."
Get-ChildItem $secDir -file -filter 'security*.txt' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -Confirm:$false 

#
Write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete security risk top/json files older than $($daysC) [days] ."
Get-ChildItem $secDir -file -filter 'security*.json' | Where-Object{$_.CreationTime -le (get-date).AddDays(-$daysC) } | Remove-Item -Force -Confirm:$false 


} # if( Test-IsMidnight )

		
Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand) Script executed in $($sw0.elapsedMilliseconds) [ms] with $($error.count) error/s ."
$sw0.stop()
stop-transcript 
