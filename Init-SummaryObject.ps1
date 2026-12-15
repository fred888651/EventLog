Set-Location $homeDir 
. .\Get-FQDN.ps1 

Function Init-SummaryObject{
		
			[CmdletBinding()]
			PARAM()
			
			# Summary storage object
			
			[System.Collections.Hashtable]$Summary = @{

				'DateTime' = $start2
				'FQDN' = Get-FQDN

				'System' = @{

					'Error' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						
							'Top' = @{
							
								Id = 'NA'
								Count = 'NA'
								ProviderName = 'NA'
							
							}
						
					}
					
					'Warning' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						
					}
					
					'Information' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						
					}

				}

				'Application' = @{

					'Error' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						
						'Top' = @{
							
								Id = 'NA'
								Count = 'NA'
								ProviderName = 'NA'
							
							}
						
					}
					
					'Warning' = @{ 
					
						Count = '0' 
						StandardDeviation = '0'
						
					}
					
					'Information' = @{ 
					
						Count = '0' 
						StandardDeviation = 'NA'
						
					}

				}

				'Security' = @{

					Count = '0'
					StandardDeviation = '0'
					HighRiskCount = 'NA'
					
						'Top' = @{
								
									Id = 'NA'
									Count = 'NA'
									ProviderName = 'NA'
								
								}

				}

			} # Summary
		
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)"
		$Summary | ConvertTo-Json -Depth 3 | ForEach-Object -Process{ Write-Debug "$($_)" }
		RETURN [System.Collections.Hashtable]$Summary 
}