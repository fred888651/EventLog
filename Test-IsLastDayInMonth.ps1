Function Test-IsLastDayInMonth{

			if(	[uint16](Get-Date).AddDays(1).toString("MM") -gt [uint16](Get-Date).toString("MM") )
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