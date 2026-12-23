Set-ExecutionPolicy -ExecutionPolicy Bypass -Force -Confirm:$false
# TESTOLLE
Set-StrictMode -Version 3

	# Event log query
	[uint32]$sec    = 15*60
	[uint32]$offset = 1
	$start          = (Get-Date).AddSeconds(-$sec)
	$end            = (Get-Date).AddSeconds(-$offset)
		
	# long FileName
    $start2 = $start.tostring("yyyy-MM-dd_HHmm")
	$end2   = $end.tostring("yyyy-MM-dd_HHmm")
	
	# short filename
	$start3 = $start.tostring("yyyy-MM-dd")
	$end3   = $end.tostring("yyyy-MM-dd")
	

#############################################################################################################
#############################################################################################################
#############################################################################################################

$homeDir = "FileSystem::$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel"

Set-Location $homeDir
. .\Get-DateTimeFQDN.ps1
. .\Set-Path.ps1
. .\Get-WinEventLogParallel.ps1

$scriptName = Get-WinEventLogParallel -ReturnInvocation:$true

#############################################################################################################
#############################################################################################################
#############################################################################################################



# Create folder, if not exist
		
		$path = Set-Path
		
		$homeDir 	= $path.homeDir.FolderFullName 
		$logDir     = $path.logDir.FolderFullName
		$dataDir    = $path.dataDir.FolderFullName 
		$CsvDir     = $path.CsvDir.FolderFullName
		$GraphDir   = $path.GraphDir.FolderFullName
		$zipDir     = $path.ZipDir.FolderFullName
		$SummaryDir = $path.SummaryDir.FolderFullName 
		$SecDir 	= $path.SecDir.FolderFullName 
		$BackupDir 	= $path.BackupDir.FolderFullName 
		
			@(
				
				$logDir,
				$dataDir,
				$CsvDir,
				$GraphDir,
				$zipDir,
				$SummaryDir,
				$SecDir,
				$BackupDir
			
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
		$logDirTranscript = $logDir.replace("FileSystem::","")
		Start-Transcript -OutputDirectory $logDirTranscript
		
		. .\Get-FQDN.ps1 
		. .\Get-IP.ps1
		$fqdn = Get-FQDN
		
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Running as user '$($env:USERNAME)' FQDN: $fqdn IP: $($(Get-IP))"
		
		& quser.exe | ConvertTo-Json | Write-Verbose 
		
		# Cmd-Let Get-WinEvent only available in windows OS.
		if( !($IsWindows) )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cmd-Let Get-WinEvent only available in Microsoft Windows. Sorry. Bye."
			Stop-Transcript
			RETURN

		}

		$verbosePreference = "CONTINUE"
		$debugPreference = "CONTINUE"
		
		$sw0 = [System.Diagnostics.Stopwatch]::StartNew()
		
		Set-Location $homeDir
		. .\Set-WindowTitle.ps1
		"$($myInvocation.myCommand)" | Set-WindowTitle
		
		. .\Set-PSScriptBlockLogging.ps1
		Set-PSScriptBlockLogging -Enable:$true 

		

Set-Location $homeDir
. .\Test-IsAdministrator.ps1
. .\Test-DiskSpaceLow.ps1
. .\Test-CpuLoadIsHigh.ps1
. .\Test-DiskSpaceLow.ps1
. .\Get-UptimeSeconds.ps1

		# Require admin
		If( !(Test-IsAdministrator) )
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Administrative privileges required ."
			RETURN

		}

		# Require powershell 7.x
		if( $PSVersionTable.PSVersion.major -lt '7')
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Powershell version 7.x required (async) ."
			
			stop-transcript
			Exit 
			
		}
		
		# Write a warning if high cpu Load
		if(Test-CpuLoadIsHigh)
		{

			write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) High Cpu Load ."

		}
		
		# Write a warning if low free diskspace (on OS drive)
		if(Test-DiskSpaceLow)
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Disk free space low ."

		}
		
		[double]$MinUptimeSeconds = 15*60 
		If( (Get-UptimeSeconds) -lt $MinUptimeSeconds ){
			
			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime < '$($MinUptimeSeconds)' [seconds] ."
			
		}
		
		
Set-Location $homeDir
. .\Test-OnPremDomainJoined.ps1 
. .\Test-EntraJoined.ps1 
. .\Test-IntuneEnrolled.ps1 
. .\Test-WorkplaceJoined.ps1 
. .\Write-EventLogMessage.ps1 

Test-OnPremDomainJoined 
Test-EntraJoined
Test-WorkplaceJoined 
Test-IntuneEnrolled 


##########################################################################
##########################################################################
##########################################################################
# Backup CSV + delete old zipped CSV 
##########################################################################
##########################################################################
##########################################################################

# How many days to keep datafiles "artefacts"
[uint16]$days            = 3

[uint16]$RetentionFactor = 4

# how many days to keep compressed/archived files
[uint16]$daysC           = ($RetentionFactor * $days) 

# Backup CSV? 
[boolean]$BackupCSV = $true

# Remove backup CSV files after $daysB days
[uint16]$daysB = 7


#
#$filter = "*.CSV"
#Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Backup files $files older than $days [days] ."
#$destinationPath = join-path $BackupDir "BackupCSV-$($start2).zip"
#get-childitem -path $CsvDir -filter $filter | where-object {$_.creationTime -le (get-date).addDays(-$days) } | Compress-Archive -DestinationPath $destinationPath -CompressionLevel Optimal -Force -confirm:$false

#
#$filter = "*.zip"
#Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Delete compressed files $files older than $days [daysC] ."
#get-childitem -path $BackupDir -filter $filter | where-object {$_.creationTime -le (get-date).addDays(-$daysC) } | Remove-Item -force -confirm:$false


##########################################################################
##########################################################################
##########################################################################
# Start main script
##########################################################################
##########################################################################
##########################################################################

. .\Init-SummaryObject.ps1 
[system.collections.hashtable]$Summary = Init-SummaryObject 

[string]$CsvDelimiter = ','

Get-WinEventLogParallel -verbose -debug

##########################################################################
##########################################################################
##########################################################################
# END: Start main script
##########################################################################
##########################################################################
##########################################################################



##########################################################################
##########################################################################
##########################################################################
# Post processing, statistics etc
##########################################################################
##########################################################################
##########################################################################

# NB! dot source to access parent scope for variables '. .\post.ps1' 
# .\post.ps1 --> script can --> ***NOT*** <-- read parent scope (ie from THIS script)
. .\post.ps1

##########################################################################
##########################################################################
##########################################################################
# END: Post processing, statistics etc
##########################################################################
##########################################################################
##########################################################################