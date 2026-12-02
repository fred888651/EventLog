$homeDir = "$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel"
Set-Location $homeDir 

. .\Get-DateTimeFQDN.ps1
. .\Test-IsAdministrator.ps1
. .\Test-DiskSpaceLow.ps1 
. .\Test-CpuLoadIsHigh.ps1
. .\Test-DiskSpaceLow.ps1 

# Create folder, if not exist

		$dataDir    = join-path $homeDir "cliXML"
		$CsvDir     = join-path $homeDir "CSV"
		$GraphDir   = join-path $homeDir "Graph"
		$zipDir     = join-path $dataDir "Archive"
		$SummaryDir = join-path $homeDir "Summary"
		$logDir     = join-path $homeDir "Log"

			@(

				$dataDir,
				$CsvDir,
				$GraphDir,
				$zipDir,
				$SummaryDir,
				$logDir

			) | foreach-object -process{

				if( !(Test-Path $_ -IsValid) )
				{

					Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Path is not valid '$($_)' ."
					RETURN

				}

				if( !(Test-Path $_ -PathType Container) )
				{

					New-Item $_ -ItemType Container | Out-Null
					Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) New folder created '$($_)' ."

				}

			} #Foreach

        
		# Require admin
		If( !(Test-IsAdministrator) )
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Administrative privileges required ."
			RETURN

		}

		# Require powershell 7.x
		if( $PSVersionTable.PSVersion.major -lt '7')
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Powershell version 7.x required ."
			RETURN

		}
		
		if(Test-CpuLoadIsHigh)
		{

			write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) High Cpu Load ."

		}
		
		if(Test-DiskSpaceLow)
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Disk free space low ."

		}


$verbosePreference = "CONTINUE"
$debugPreference = "CONTINUE"

. .\Get-WinEventLogParallel.ps1
Get-WinEventLogParallel -verbose -debug

# Generate 2 CSV files, every midnight + every run (15 minutes)

		# Generate CSV every run (every 15 miutes)

		[string]$CSVDelimiter = ","

		[string]$CsvFullName= Join-Path $CsvDir 

		Set-Location $homeDir

		. .\Write-CsvData.ps1

		Write-CSVdata -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		Set-Location $homeDir
		. .\Test-IsMidnight.ps1
		# . .\Test-IsEndOfWorkday.ps1
		# . .\Test-IsStartOfWorkday.ps1
		# . .\Test-IsLunch.ps1
		# . .\Test-IsWeekend.ps1

		# Read last 24 hours cliXML files, write append count for all event types to CSV

		if( Test-IsMidnight )
		{

			[string]$CsvFullName = Join-Path $CsvDir + "welp24h.csv"
			Write-CSVdata -Seconds 86400 -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		}

		
		# Top event id, count, providername --> CSV 
		if( Test-IsMidnight )
		{

			Set-Location $homeDir
			. .\Get-Top.ps1
			Get-Top -InputFolderFullName $dataDir -Seconds (24*60*60) -CsvDelimiter $CSVDelimiter -Filter '*.cliXML' 

		}

		# Manage old .cliXML files, every midnight


		if( Test-IsMidnight	)
		{

			Set-Location $homeDir 
			
			# cliXML --> zip
			. .\Compress-Data.ps1
				
			# cliXML 
			. .\Delete-OldData.ps1

			# zip
			. .\Delete-OldArchive.ps1

			[uint16]$oldHours = 14*24
			
			#Compress-Data -Hours $oldHours 
			
			#Delete-OldData -Hours $oldHours 
			
			# $factor x $oldhours 
			#Delete-OldArchive -Hours $oldHours -Factor 2
			
		}


		# Create SVG graph (pie chart - event log distribution)
		If( Test-IsMidnight ){

			set-location $homeDir
			. .\New-EventPieChartSvg.ps1
			New-EventPieChartSvg

		}


		# Remove log files older than $logHours hours

		Try{

			[uint32]$LogHours = 3*7*24 # 3 weeks, expressed in hours
			$oldLogFiles = get-childitem $logDir -File -filter "*.txt" -EA STOP | where-object{ $_.creationTime -lt (get-date).AddHours(-$LogHours) }

			write-debug "Old log file/s to be removed:"
			$oldLogFiles | Foreach-Object -Process{ write-debug "$_.fullname" }

			$oldLogFiles | Remove-Item -Force -Confirm:$false -EA STOP

			write-verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Old log files successfully removed ."

		}
		Catch{

			Write-Error "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Old log files delete failed ."
			write-error $_

		}
		finally{

			If( !($null -eq $oldLogFiles) ){

				$oldLogFiles.clear()

			}

		}
		
