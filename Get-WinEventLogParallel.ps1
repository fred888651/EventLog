<#
.Synopsis

   Read windows event log every 15 minutes
   Export to separate files for system/application/security and error/warning/info
   To schedule, run schedule.ps1

   Intended use is deeper diagnostic for problematic client computers
   Or servers, where you wish to keep forensic data

   Runs in parallel

   Requires powerhell 7.x

   Requires administrative privileges for security event log to be queried

.DESCRIPTION

   Exports System + application error/warning/info + security to cliXML files, date in filename
   Compress cliXML files after 14 days using tar
   Delete tar files after 14 days

.EXAMPLE
   Get-WinEventLogParallel

.EXAMPLE
   Get-WinEventLogParallel -computerNameStartWith "SH"

.EXAMPLE
   Get-WinEventLogParallel -Hours (14*24) -verbose -debug

#>
Function Get-WinEventLogParallel
{
    [CmdletBinding()]

    PARAM
    (
        # Home folder for script, and artefacts like .cliXML files etc
        [Parameter(Mandatory=$false)]
        [string]$homeDir = "FileSystem::$env:SYSTEMDRIVE\SCRIPTS\$($myInvocation.myCommand.name)" ,

        # Require computername to BEGIN with
        [Parameter(Mandatory=$false)]
        [string]$computerNameStartWith = "",

		# How many hours to keep cliXML files, before compressing them
        [Parameter(Mandatory=$false)]
        [uint32]$Hours = (14*24),

		# Number of CPU cores to use
        [Parameter(Mandatory=$false)]
		[uint16]$ThrottleLimit = ( [System.Environment]::ProcessorCount -2 )

    )

    Begin
    {

		$error.clear()

		# Event log query
		[uint32]$sec    = 15*60
		[uint32]$offset = 1
		$start          = (Get-Date).AddSeconds(-$sec)
		$end            = (Get-Date).AddSeconds(-$offset)

		Set-Location $homeDir
		. .\Get-DateTimeFQDN.ps1

		$logDir   = join-path $homeDir "Log"
		
			@(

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

		# Start log file
		# WORKAROUND: Remove FileSystem:: from $logDir (powershell 7.6.10) so start-transcript do not throw error
		$logDir = $logDir.replace("FileSystem::","")
		Start-Transcript -OutputDirectory $logDir
		
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script start ."
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cpu cores: '$($throttleLimit)' ."
		

		if( $ThrottleLimit -lt 1 )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) At least 2 cpu cores needed. Minimum 6 recommended. Sorry. Bye."
			Stop-Transcript 
			RETURN 
			
		}

		Set-Location $homeDir
		. .\Get-UptimeSeconds.ps1
		. .\Test-DiskSpaceLow.ps1 
		. .\Test-CpuLoadIsHigh.ps1
		
		[double]$MinUptimeSeconds = (15*60*60)
		
		if( (Get-UptimeSeconds) -lt $MinUptimeSeconds )
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime < '$($MinUptimeSeconds)' [seconds] ."

		}
		else 
		{
			
			Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime >= '$($MinUptimeSeconds)' [seconds] ."
			
		}
		
		if(Test-DiskSpaceLow)
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Disk free space low ."

		}
		
		if(Test-CpuLoadIsHigh)
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) High Cpu Load ."

		}

		# Create folder, if not exist

		$dataDir    = join-path $homeDir "cliXML"
		$CsvDir     = join-path $homeDir "CSV"
		$GraphDir   = join-path $homeDir "Graph"
		$zipDir     = join-path $dataDir "Archive"
		$SummaryDir = join-path $homeDir "Summary"

			@(

				$dataDir,
				$zipDir,
				$logDir,
				$GraphDir,
				$CsvDir,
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

    }
    Process
    {

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
	
	$fqdn = [system.net.dns]::GetHostByName($env:COMPUTERNAME).hostname

	$ip = [system.net.dns]::GetHostByName($env:COMPUTERNAME).addresslist.IpAddressToString | convertto-json
	Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($ip) ."
	
	@( 
	
		'System',
		'Application',
		'Security' 
		
	) | ForEach-Object -Process{ 
	
			Get-WinEvent -ListLog $_ -EA SilentlyContinue | Foreach-Object -Process{ 
	
				write-verbose "$($_.LogMode) $($_.MaximumSizeInBytes) $($_.recordCount) $($_.logname)" 
	
			} # Foreach
	} # Foreach
	
	

	# cliXML FileName
    $start2 = $start.tostring("yyyy-MM-dd_HHmm")

	# CSV filename
	$start3 = $start.tostring("yyyy-MM-dd")
	
	# Build event log queries
    $query                        = @{}

    $query.systemerror            = @{ LogName = 'System' ; Level = '2'  ; StartTime = $start ; EndTime = $end }
    $query.systemwarning          = @{ LogName = 'System' ; Level = '3'  ; StartTime = $start ; EndTime = $end }
    $query.systeminformation      = @{ LogName = 'System' ; Level = '4'  ; StartTime = $start ; EndTime = $end }

    $query.applicationerror       = @{ LogName = 'Application' ; Level = '2'  ; StartTime = $start ; EndTime = $end }
    $query.applicationwarning     = @{ LogName = 'Application' ; Level = '3'  ; StartTime = $start ; EndTime = $end }
    $query.applicationinformation = @{ LogName = 'Application' ; Level = '4'  ; StartTime = $start ; EndTime = $end }

    $query.security               = @{ LogName = 'Security' ; Level = '0' ; StartTime = $start ; EndTime = $end }

			# Query win event log
            $query.GetEnumerator() | ForEach-Object -Parallel{

                $q = $_
                [System.Collections.ArrayList]$r = @()

				Set-Location $USING:HomeDir 
				. .\Get-DateTimeFQDN.ps1 

                Try
                {

                   Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Query $($q.value.logname) $($q.value.level) $($q.value.starttime) $($q.value.endtime) ."
                   $r = Get-WinEvent -FilterHashtable $q.value -EA STOP

                }
                Catch [system.exception]
                {

                    Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found for query: $($q.value.logname) $($q.value.level) $($q.value.starttime) $($q.value.endtime) ."

                }
                Catch
                {

                    Write-Error $_

                }
                Finally
                {

                   Switch($q.value){

                        {$_.logname -eq 'System' -AND $_.level -eq '2'}
                        {
							
							[string]$eType = "SystemError"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							

                        }

                        {$_.logname -eq 'System' -AND $_.level -eq '3'}
                        {

                            [string]$eType = "SystemWarning"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                        {$_.logname -eq 'System' -AND $_.level -eq '4'}
                        {

                            [string]$eType = "SystemInformation"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '2'}
                        {

                            [string]$eType = "ApplicationError"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '3'}
                        {

                            [string]$eType = "ApplicationWarning"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '4'}
                        {

                            [string]$eType = "ApplicationInformation"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                        {$_.logname -eq 'Security' -AND $_.level -eq '0'}
                        {

                            [string]$eType = "Security"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($USING:fqdn).cliXML"
							
                        }

                   } #switch

                   Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Output filename: '$($cliXMLFile)' ."


                   if( !($null -eq $r) ){

						$r | Export-Clixml -Path $cliXMLFile -Encoding UTF8 -Force -Confirm:$false
                       
					    # Summary populate 
						[uint32]$eventCount = '0'
						[uint32]$eventCount = $r.count
						
						Switch($q.value){
							
							{$_.LogName -eq 'System' -AND $_.level -eq '2'}
							{
								
								[uint32]$SystemErrorCount = $eventCount 
								
							}
							
							{$_.LogName -eq 'System' -AND $_.level -eq '3'}
							{
								
								[uint32]$SystemWarningCount = $eventCount
								
							}
							
							{$_.LogName -eq 'System' -AND $_.level -eq '4'}
							{
								
								[uint32]$SystemInformationCount = $eventCount
								
							}
							
							{$_.LogName -eq 'Application' -AND $_.level -eq '2'}
							{
								
								[uint32]$ApplicationErrorCount = $eventCount
								
							}
							
							{$_.LogName -eq 'Application' -AND $_.level -eq '3'}
							{
								
								[uint32]$ApplicationWarningCount = $eventCount 
								
							}
							
							{$_.LogName -eq 'Application' -AND $_.level -eq '4'}
							{
								
								[uint32]$ApplicationInformationCount = $eventCount  
								
							}
							
							{$_.LogName -eq 'Security'}
							{
								
								[uint32]$SecurityCount = $eventCount 
								
							}
							
						}
						
						write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($r.count) event/s exported to $($cliXMLfile) ."

						$r | ForEach-Object -Process {

								Write-Debug "$($_.timecreated) $($_.id) $($_.level) $($_.providername) $($_.recordid) $($_.message)"

						}

						write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($r.count) event/s found ."

						# Clean up
						$r = @()

                   }
                   else
                   {

                        $null | Export-Clixml -Path $cliXMLFile -Encoding UTF8 -Force -Confirm:$false
                        write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) 0 event/s exported to $($cliXMLfile) ."

                   }

                   $q = $null

                }

            } -ThrottleLimit $ThrottleLimit # Foreach -parallel 
			
			
	}
    End
    {
		
			# Summary storage 
			$Summary = @{
				
				'DateTime' = $start2
				'FQDN' = $fqdn
				
				'System' = @{
					
					'Error' = @{ Count = '0' }
					'Warning' = @{ Count = '0' }
					'Information' = @{ Count = '0' }
					
				}
				
				'Application' = @{
					
					'Error' = @{ Count = '0' }
					'Warning' = @{ Count = '0' }
					'Information' = @{ Count = '0' }
					
				}
				
				'Security' = @{
					
					Count = '0'
					
				}
				
			} # Summary
			
			# Read latest cliXML --> populate summary witch event count for all event types 
			
			@(
			
				'SystemError',
				'ApplicationError',
				'Security',
				'SystemWarning',
				'ApplicationWarning',
				'SystemInformation',
				'ApplicationInformation'
				
			) | foreach-object -process{
				
				$eType = $_
				$o = Import-cliXML -path (Get-ChildItem -Path $dataDir -File -Filter "*$($eType)*.cliXML" | sort-object creationTime | select-object -expandproperty FullName)  
				
					Switch($eType){
						
						{$_ -eq 'SystemError'}
						{
							
								$Summary.System.Error.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'ApplicationError'}
						{
							
								$Summary.Application.Error.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'Security'}
						{
							
								$Summary.Security.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'SystemWarning'}
						{
							
								$Summary.System.Warning.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'ApplicationWarning'}
						{
							
								$Summary.Application.Warning.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'SystemInformation'}
						{
							
								$Summary.System.Information.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
						{$_ -eq 'ApplicationInformation'}
						{
							
								$Summary.Application.Information.Count = $o.count
								write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."
							
						}
						
					} # Switch
				 
				$o = $null 
				
			}# Foreach 
			
			# Write Summary to JSON file
			Set-Location $homeDir 
			. .\Write-SummaryFile.ps1 
			Write-SummaryFile
		
		# Remove no events found exception, why is this a terminating exception?
		# Non critical for this project, remove from $error variable
		For($i=$error.count ; $i -gt 0 ; $i--){

			 if( $Error[$i].Exception.Message -like "*No events were found that match the specified selection criteria*" )
			 {

				 $error.removeAt($i)
				 $i++

			 }

		}

		# Generate 2 CSV files, every midnight + every run (15 minutes)

		# Generate CSV every run (every 15 miutes)

		[string]$CSVDelimiter = ","

		[string]$CsvFullName= $CsvDir + "\" + "welp15m.csv"

		Set-Location $homeDir

		. .\Write-CsvData.ps1

		Write-CSVdata -Seconds 900 -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		Set-Location $homeDir
		. .\Test-IsMidnight.ps1
		# . .\Test-IsEndOfWorkday.ps1
		# . .\Test-IsStartOfWorkday.ps1
		# . .\Test-IsLunch.ps1
		# . .\Test-IsWeekend.ps1

		# Read last 24 hours cliXML files, write append count for all event types to CSV

		if( Test-IsMidnight )
		{

			[string]$CsvFullName = $CsvDir + "\" + "welp24h.csv"
			Write-CSVdata -Seconds 86400 -csvFileName $CsvFullName -Delimiter $CSVDelimiter

		}


		# Create graph

		if( Test-IsMidnight )
		{

			Set-Location $homeDir
			. .\New-EventPieChartSvg.ps1
			$csvFileName = Join-Path $CsvDir "welp24h.csv" 
			New-EventPieChartSvg

		}
		
		# Top event id, count, providername --> CSV 
		if( Test-IsMidnight )
		{

			Set-Location $homeDir
			. .\Get-Top.ps1
			Get-Top -InputFolderFullName $dataDir -Seconds (24*60*60) -CsvDelimiter ',' -Filter '*.cliXML' 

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
			
			Compress-Data -Hours $oldHours 
			
			Delete-OldData -Hours $oldHours 
			
			# $factor x $oldhours 
			Delete-OldArchive -Hours $oldHours -Factor 2
			
		}


		# Create SVG graph (pie chart - event log distribution)
		If( Test-IsMidnight )
		{

			set-location $homeDir
			. .\New-EventPieChartSvg.ps1
			New-EventPieChartSvg

		}


		# Remove log files older than $logHours hours

		Try{

			[uint32]$LogHours = 3*7*24 # 3 weeks, expressed in hours
			$oldLogFiles = get-childitem $logDir -File -filter "*.txt" -EA STOP | where-object{ $_.creationTime -lt (get-date).AddHours(-$LogHours) }

			if( $null -eq $oldLogFiles ){

				write-verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) No old log files found ."
				RETURN

			}

			write-debug "Old log file/s to be removed:"
			$oldLogFiles | Foreach-Object -Process{ write-debug "$_.fullname" }

			$oldLogFiles | Remove-Item -Force -Confirm:$false -EA STOP

			write-verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Old log files successfully removed ."

		}
		Catch{

			write-verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Old log files delete failed ."
			write-error $_

		}
		finally{

			If( !($null -eq $oldLogFiles) ){

				$oldLogFiles.clear()

			}

		}

		# Quit

		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script executed in $($sw.elapsedMilliseconds) [ms] with $($error.count) error/s ."
        stop-transcript
		$sw.stop()
    }
}