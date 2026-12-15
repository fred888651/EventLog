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
		[uint16]$ThrottleLimit = ( [System.Environment]::ProcessorCount -2 ) ,
		
		# Return name of this invocation/function name only
        [Parameter(Mandatory=$false)]
		[switch]$ReturnInvocation = $false

    )

    Begin
    {	
	} # Begin
    Process
    {
	} # Process
    End
    {
		
		# Return function name, and exit
		If($true -eq $ReturnInvocation){ RETURN "$($myInvocation.myCommand.name)" }

		$error.clear()
		
		$sw1 = [System.Diagnostics.Stopwatch]::StartNew()
		
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Script start ."
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Cpu cores: '$($throttleLimit)' ."
		
		
		if( $ThrottleLimit -lt 1 )
		{

			Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) At least 2 cpu cores needed. Minimum 6 recommended. Sorry. Bye."
			RETURN

		}
		
		# Display raw data about win event log
		@(

			'System',
			'Application',
			'Security'

		) | ForEach-Object -Process{

				Get-WinEvent -ListLog $_ -EA SilentlyContinue | Foreach-Object -Process{

					write-verbose "$($_.LogMode) $($_.MaximumSizeInBytes) $($_.recordCount) $($_.logname)"

				} # Foreach
		
		} # Foreach
		
		# Build event log queries
		$query                        = @{}

		$query.systemerror            = @{ LogName = 'System' ; Level = '2'  ; StartTime = $start ; EndTime = $end }
		$query.systemwarning          = @{ LogName = 'System' ; Level = '3'  ; StartTime = $start ; EndTime = $end }
		$query.systeminformation      = @{ LogName = 'System' ; Level = '4'  ; StartTime = $start ; EndTime = $end }

		$query.applicationerror       = @{ LogName = 'Application' ; Level = '2'  ; StartTime = $start ; EndTime = $end }
		$query.applicationwarning     = @{ LogName = 'Application' ; Level = '3'  ; StartTime = $start ; EndTime = $end }
		$query.applicationinformation = @{ LogName = 'Application' ; Level = '4'  ; StartTime = $start ; EndTime = $end }

		$query.security               = @{ LogName = 'Security' ; Level = '0' ; ProviderName = 'Microsoft-Windows-Security-Auditing' ; StartTime = $start ; EndTime = $end }

		$WV = @()
		
		####################################################################################################################################
		####################################################################################################################################
		####################################################################################################################################
		# Query Windows event log in asynchronus/parallel
		####################################################################################################################################
		####################################################################################################################################
		####################################################################################################################################
			
			
            $query.GetEnumerator() | ForEach-Object -Parallel{

				# Do not load this function from $homeDir - TODO: Solve issue with $USING:Get-DateTimeFQDN not working inside parallel loop
				Function Get-FQDN{ RETURN [string]"$([System.Net.Dns]::GetHostByName($env:COMPUTERNAME).hostname)";}
				Function Get-DateTime{ RETURN [string]"$((Get-Date).ToString("o"))";}
				Function Get-DateTimeFQDN{ RETURN [string]"$($(Get-DateTime)) $($(Get-FQDN))";}
                
				Try
                {

					# Exclude this applications own events (if activated)
					$q = $_
					[System.Collections.ArrayList]$r = @()
					
					Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Query $($q.value.logname) $($q.value.level) $($q.value.starttime) $($q.value.endtime) ."
					$r = Get-WinEvent -FilterHashtable $q.value -WarningVariable WV -EA STOP | Where-Object {$_.providerName -ne "$($myInvocation.myCommand.name)"}
					Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($r.count)' event/s found: $($q.value.logname) $($q.value.level) ."
					
                }
                Catch [system.exception]
                {
					
					# No event/s found.
					if( $_.FullyQualifiedErrorId -like "NoMatchingEventsFound*" )
					{
						
						$error.RemoveAt(0)
						Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found: $($q.value.logname) $($q.value.level) ."
						
					}
					
                
				}
                Catch
                {
					
					Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Unknown terminating exception: $($q.value.logname) $($q.value.level) $_"
					
                }
                Finally
                {

                   Switch($q.value){

                        {$_.logname -eq 'System' -AND $_.level -eq '2'}
                        {

							[string]$eType = "SystemError"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"


                        }

                        {$_.logname -eq 'System' -AND $_.level -eq '3'}
                        {

                            [string]$eType = "SystemWarning"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                        {$_.logname -eq 'System' -AND $_.level -eq '4'}
                        {

                            [string]$eType = "SystemInformation"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '2'}
                        {

                            [string]$eType = "ApplicationError"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '3'}
                        {

                            [string]$eType = "ApplicationWarning"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                        {$_.logname -eq 'Application' -AND $_.level -eq '4'}
                        {

                            [string]$eType = "ApplicationInformation"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                        {$_.logname -eq 'Security' -AND $_.level -eq '0'}
                        {

                            [string]$eType = "Security"
                            $cliXMLFile = $USING:dataDir + "\" + "$($eType)_$($USING:start2)_$($(Get-FQDN)).cliXML"

                        }

                   } #switch

                   Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Output filename: '$($cliXMLFile)' ."

                   if( !($null -eq $r) ){
						
						Try{
						
							$r | Export-Clixml -Path $cliXMLFile -Encoding UTF8 -Force -Confirm:$false -EA STOP -WarningVariable WV
							write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($r.count)' event/s exported to $($cliXMLfile) ."
						
						}
						Catch{
							
							write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($r.count)' event/s failed to exported $($cliXMLfile) ."
							write-error $_
							
							Write-debug "Events:"
							$r | Convertto-Json | Foreach-Object -process{ write-debug $_ } 
						
						}
						
                   }
                   else
                   {

						Try{
                        
							$null | Export-Clixml -Path $cliXMLFile -Encoding UTF8 -Force -Confirm:$false -EA STOP -WarningVariable WV
							write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) 0 event/s exported to $($cliXMLfile) ."
							
						}
						Catch{
							
							write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) 0 event/s failed to export to $($cliXMLfile) ."
							write-error $_ 
							
						}
						Finally{
						
							$r = @() 	
							$q = $null
						
						}
					}
				}
			} -ThrottleLimit $ThrottleLimit -WarningVariable WV # Foreach -parallel
		
		####################################################################################################################################
		####################################################################################################################################
		####################################################################################################################################
		# END: Query Windows event log in asynchronus/parallel
		####################################################################################################################################
		####################################################################################################################################
		####################################################################################################################################
		
		# Remove no events found exception, why is this a terminating exception?
		# Non critical for this project, remove from $error variable
		For($i=$error.count - 1 ; $i -ge 0 ; $i--){
		
			 if( $Error[$i].FullyQualifiedErrorId -like "NoMatchingEventsFound*" )
			 {

				 $error.removeAt($i)

			 }

		} # For

		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Executed in $($sw1.elapsedMilliseconds) [milliseconds] with '$($error.count)' error/s ."
		
		if($WV.count -ge 1){
			
			Write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Finished with '$($WV.count)' warning/s :"
			$WV | convertTo-JSON | foreach-object -process{ write-debug $_ }
		
		}
        
		$sw1.stop()
		
	} # End 
} # Function