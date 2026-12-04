Set-ExecutionPolicy -ExecutionPolicy Bypass -Force -Confirm:$false

	# Event log query
	[uint32]$sec    = 15*60
	[uint32]$offset = 1
	$start          = (Get-Date).AddSeconds(-$sec)
	$end            = (Get-Date).AddSeconds(-$offset)
		
	# cliXML FileName
    $start2 = $start.tostring("yyyy-MM-dd_HHmm")

	# CSV filename
	$start3 = $start.tostring("yyyy-MM-dd")

$homeDir = "$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel"
Set-Location $homeDir
. .\Get-DateTimeFQDN.ps1

# Create folder, if not exist
		
		$logDir     = join-path $homeDir "Log"
		$dataDir    = join-path $homeDir "cliXML"
		$CsvDir     = join-path $homeDir "CSV"
		$GraphDir   = join-path $homeDir "Graph"
		$zipDir     = join-path $dataDir "Archive"
		$SummaryDir = join-path $homeDir "Summary"
		

			@(
				
				$logDir,
				$dataDir,
				$CsvDir,
				$GraphDir,
				$zipDir,
				$SummaryDir
				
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

		
		# Start log file
		# WORKAROUND: Remove FileSystem:: from $logDir (powershell 7.6.10) so start-transcript do not throw error
		$logDir2 = $logDir.replace("FileSystem::","")
		Start-Transcript -OutputDirectory $logDir2
		
		$verbosePreference = "CONTINUE"
		$debugPreference = "CONTINUE"
		
		$sw0 = [System.Diagnostics.Stopwatch]::StartNew()
		
		Set-Location $homeDir
		. .\Set-WindowTitle.ps1
		"$($myInvocation.myCommand)" | Set-WindowTitle
		
		Set-Location $homeDir
		. .\Set-PSScriptBlockLogging.ps1
		Set-PSScriptBlockLogging -Enable:$true 

		# Cmd-Let Get-WinEvent only available in windows OS.
		if( !($IsWindows) )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cmd-Let Get-WinEvent only available in Microsoft Windows. Sorry. Bye."
			Stop-Transcript
			RETURN

		}

Set-Location $homeDir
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

if( (get-scheduledtask -TaskName 'Get-WinEventLogParallel' -EA SilentlyContinue).state -eq 'Running' )
{
	
	Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) This task already running ."
	# stop-transcript ; exit 
	
}


##########################################################################
##########################################################################
##########################################################################
# Start main script
##########################################################################
##########################################################################
##########################################################################

[string]$CsvDelimiter = ','

. .\Get-WinEventLogParallel.ps1
Get-WinEventLogParallel -verbose -debug

##########################################################################
##########################################################################
##########################################################################
# Start main script
##########################################################################
##########################################################################
##########################################################################

# Post processing, statistics etc
set-location $homeDir

# dot source to access parent scope for variables
# . .\. .\post.ps1 
. .\post.ps1