Function Test-ComputerName { 

PARAM([string]$computerNameStartWith)

	if(

	($null -eq $computerNameStartWith) -OR 
	('' -eq $computerNameStartWith) -OR 
	(' *' -like $computerNameStartWith)

	){ 

		RETURN 

	}

RETURN [bool]($env:COMPUTERNAME -NOTLIKE "$($computerNameStartWith)*")

}
