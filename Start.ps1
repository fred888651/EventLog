$homeDir = "$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel"
Set-Location $homeDir 
. .\Get-DateTimeFQDN.ps1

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

        

. .\Test-IsAdministrator.ps1
. .\Test-DiskSpaceLow.ps1 
. .\Test-CpuLoadIsHigh.ps1
. .\Test-DiskSpaceLow.ps1 
		
		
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

# Post processing, statistics etc
set-location $homeDir
.\post.ps1 