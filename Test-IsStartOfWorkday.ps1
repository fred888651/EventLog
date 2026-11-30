Function Test-IsStartOfWorkday{

					if(

					[uint16](get-date).Hour -eq '7' -AND
					( [uint16](get-date).Minute -ge '0' -AND [uint16](get-date).Minute -lt '45' )

					)
					{

						write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) == true ."
						RETURN $TRUE

					}
					else
					{

						write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) == false ."
						RETURN $FALSE

					}
		}