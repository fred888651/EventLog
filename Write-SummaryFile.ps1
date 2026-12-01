			# Write Summary to JSON file
			Function Write-SummaryFile{
				
				$o = $summary | ConvertTo-Json 
				write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($o)"
				$o = $null 
				
				$SummaryFile = join-path $SummaryDir "Summary_$($USING:start2)_$($USING:fqdn).json"	
				
				Try{
				
					$summary | ConvertTo-Json | out-file $SummaryFile -Encoding UTF8 -Force -confirm:$false -EA STOP
					write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Exported to $summaryFile ."
				
				}
				Catch{
					
					write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed export to $summaryFile ."
					write-error $_
					
				}
			
			}