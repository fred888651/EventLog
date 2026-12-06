# Read latest cliXML files, for all types, write event count to summary json file

### TESTOLLE
# Var, i vilka filer, och rader, ska summary anropas och adderas, utan att behöva läsa in csv filerna?
#
#
#
###
Function Write-SummaryFile{

# Summary storage object
			$Summary = @{

				'DateTime' = $start2
				'FQDN' = $fqdn

				'System' = @{

					'Error' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						TopID = 'NA'
						TopCount = 'NA'
						#Outlier = 'NA' # median X (3 X standarddeviation (sample) )
						
					}
					
					'Warning' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						TopID = 'NA'
						TopCount = 'NA'

					}
					
					'Information' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						TopID = 'NA'
						TopCount = 'NA'

					}

				}

				'Application' = @{

					'Error' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						TopID = 'NA'
						TopCount = 'NA'
						
					}
					
					'Warning' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						TopID = 'NA'
						TopCount = 'NA'

					}
					
					'Information' = @{ 
					
						Count = '0' 
						StandardDeviation = 'NA'
						TopID = 'NA'
						TopCount = 'NA'

					}

				}

				'Security' = @{

					Count = '0'
					StandardDeviation = '0'
					TopID = 'NA'
					TopCount = 'NA'
					HighRiskCount = 'NA'
					

				}

			} # Summary

			Function Set-Count{

							Switch($eType){

								{$_ -eq 'SystemError'}
								{

										$Summary.System.Error.Count = $o.count

										if(

											$null -eq $Summary.System.Error.Count -OR
											'' -eq $Summary.System.Error.Count -OR
											' *' -like $Summary.System.Error.Count

										){

											$Summary.System.Error.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'ApplicationError'}
								{

										$Summary.Application.Error.Count = $o.count

										if(

											$null -eq $Summary.Application.Error.Count -OR
											'' -eq $Summary.Application.Error.Count -OR
											' *' -like $Summary.Application.Error.Count

										){

											$Summary.Application.Error.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'Security'}
								{

										$Summary.Security.Count = $o.count

										if(

											$null -eq $Summary.Security.Count -OR
											'' -eq $Summary.Security.Count -OR
											' *' -like $Summary.Security.Count

										){

											$Summary.Security.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'SystemWarning'}
								{

										$Summary.System.Warning.Count = $o.count

										if(

											$null -eq $Summary.System.Warning.Count -OR
											'' -eq $Summary.System.Warning.Count -OR
											' *' -like $Summary.System.Warning.Count

										){

											$Summary.System.Warning.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'ApplicationWarning'}
								{

										$Summary.Application.Warning.Count = $o.count

										if(

											$null -eq $Summary.Application.Warning.Count -OR
											'' -eq $Summary.Application.Warning.Count -OR
											' *' -like $Summary.Application.Warning.Count

										){

											$Summary.Application.Warning.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'SystemInformation'}
								{

										$Summary.System.Information.Count = $o.count

										if(

											$null -eq $Summary.System.Information.Count -OR
											'' -eq $Summary.System.Information.Count -OR
											' *' -like $Summary.System.Information.Count

										){

											$Summary.System.Information.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

								{$_ -eq 'ApplicationInformation'}
								{

										$Summary.Application.Information.Count = $o.count

										if(

											$null -eq $Summary.Application.Information.Count -OR
											'' -eq $Summary.Application.Information.Count -OR
											' *' -like $Summary.Application.Information.Count

										){

											$Summary.Application.Information.Count = '0'

										}

										write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($o.count)' ."

								}

							} # Switch

						} #Function Set-Count

				@(

					'SystemError',
					'ApplicationError',
					'Security',
					'SystemWarning',
					'ApplicationWarning',
					'SystemInformation',
					'ApplicationInformation'

				) | foreach-object -process{

					Try{

						$eType = $_

						$eFile = (Get-ChildItem -Path $dataDir -File -Filter "$($eType)*.cliXML" -EA STOP | select-object creationtime,length,fullname | sort-object creationTime -descending | select-object -first 1).FullName

						$o = Import-cliXML -Path $eFile -EA STOP

						Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Read cliXML file '$($eFile)' ."


					}
					Catch{

						write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to read cliXML file '$($eFile)' ."
						write-Error $_

					}
					Finally{

						Switch($eType){
							
							{$_ -eq 'SystemError'}
							{
								
								$summary.system.error.count = $o.count
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							{$_ -eq 'ApplicationError'}
							{
								
								$summary.application.error.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							{$_ -eq 'Security'}
							{
								
								$summary.security.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							{$_ -eq 'SystemWarning'}
							{
								
								$summary.system.warning.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							{$_ -eq 'ApplicationWarning'}
							{
								
								$summary.application.warning.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							
							{$_ -eq 'SystemInformation'}
							{
								
								$summary.system.information.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
							{$_ -eq 'ApplicationInformation'}
							{
								
								$summary.application.information.count = $o.count 
								Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($_)' == '$($o.count)' ."								
								
							}
							
						} #Switch
						
						$o = $null

					}
				
				}# Foreach

	$SummaryFile = Join-Path $SummaryDir "Summary_$($start2).json"

	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Summary data--> $($($Summary | ConvertTo-Json)) ."

	Try{


		$Summary | ConvertTo-Json | out-file $SummaryFile -encoding UTF8 -Force -Confirm:$false -EA STOP
		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Summary --> '$($SummaryFile)' ."

	}
	Catch{

		write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Summary failed to write to --> '$($SummaryFile)' ."
		write-error $_

	}

	#Clear
	$summary = @{}

}