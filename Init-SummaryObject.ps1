Function Init-SummaryObject{
			
			[CmdletBinding()]
			PARAM()
			
			# Summary storage object
			
			$Summary = @{

				'DateTime' = $start2
				'FQDN' = $fqdn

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
			
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created empty nested hashtable: $($($summary | convertto-json)) ."

}