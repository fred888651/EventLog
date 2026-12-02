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
Function Get-WinEventLogParallel
{
    [CmdletBinding()]

    PARAM
    (
        
		# Home folder for script, and artefacts like .cliXML files etc
        [Parameter(Mandatory=$false)]
        [string]$homeDir = "FileSystem::$env:SYSTEMDRIVE\SCRIPTS\$($myInvocation.myCommand.name)" ,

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

		# Start log file
		# WORKAROUND: Remove FileSystem:: from $logDir (powershell 7.6.10) so start-transcript do not throw error
		$logDir2 = $logDir.replace("FileSystem::","")
		Start-Transcript -OutputDirectory $logDir2
		
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script start ."
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cpu cores: '$($throttleLimit)' ."
		
		# Cmd-Let Get-WinEvent only available in windows OS. 
		if( !($IsWindows) )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cmd-Let Get-WinEvent only available in Microsoft Windows. Sorry. Bye."
			Stop-Transcript 
			RETURN 
			
		}

		if( $ThrottleLimit -lt 1 )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) At least 2 cpu cores needed. Minimum 6 recommended. Sorry. Bye."
			Stop-Transcript 
			RETURN 
			
		}

		Set-Location $homeDir
		. .\Get-UptimeSeconds.ps1
		
		
		[double]$MinUptimeSeconds = (15*60*60)
		
		if( (Get-UptimeSeconds) -lt $MinUptimeSeconds )
		{

			Write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime < '$($MinUptimeSeconds)' [seconds] ."

		}
		else 
		{
			
			Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime >= '$($MinUptimeSeconds)' [seconds] ."
			
		}
		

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
			
			
			if( $sw.ElapsedMilliseconds/1000 -ge [double](15*60*60) ){ 
						
				write-error	"$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script runtime > 15 minutes ."
						
			}
			
			
			# Read all latest cliXML files, store in nested hashtable, write to summary json file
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

		
		# Quit script 

		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script executed in $($sw.elapsedMilliseconds) [ms] with $($error.count) error/s ."
        $sw.stop()
		stop-transcript
		#clear-history ; Exit 
		
	}
}