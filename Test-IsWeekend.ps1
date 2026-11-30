Function Test-IsWeekend{

					if(

						(get-date).DayOfWeek -eq "Saturday" -OR
						(get-date).DayOfWeek -eq "Sunday"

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