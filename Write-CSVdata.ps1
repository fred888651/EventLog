Function Write-CSVdata{

	[CmdletBinding()]
	PARAM(

		# read event data from cliXML files, for last $seconds Seconds
		# 24*60*60 = 24 h       = 86400 seconds
		# 15*60    = 15 minutes = 900 seconds
		[Parameter(Mandatory=$true)]
		[ValidateSet( '86400' , '900' )]
		[uint32]$Seconds ,

		# Full path to output CSV file
		[Parameter(Mandatory=$true)]
		[string]$csvFileName ,

		[Parameter(Mandatory=$false)]
		[string]$Delimiter = $CSVDelimiter

	)

# CSV

[string]$d  = $Delimiter

# Write csv file + header if not exist
if( !(Test-Path $csvFileName -PathType Leaf) )
{
		[string]$csvHeader = "StartTime$($d)SystemError$($d)ApplicationError$($d)SystemWarning$($d)ApplicationWarning$($d)SystemInformation$($d)ApplicationInformation$($d)Security"

		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV header == $csvHeader"

		$csvHeader | out-file $csvFileName -Encoding utf8 -Force -Confirm:$false

		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created $csvFileName ."

}

# Storage for event count
[PsCustomObject]$eObj = @{

        SystemError = '0'
        ApplicationError = '0'
        SystemWarning = '0'
        ApplicationWarning = '0'
        SystemInformation = '0'
        ApplicationInformation = '0'
        Security = '0'

}


# Get XML event data, store event count for all types in pscustomobject, populate and write to csv file

	@(

		'SystemError',
		'ApplicationError',
		'SystemWarning',
		'ApplicationWarning',
		'SystemInformation',
		'ApplicationInformation',
		'Security'

	) | ForEach-Object -Process{

		[System.Collections.ArrayList]$eData = @()

		$eType = $_

			Get-ChildItem $dataDir -File -Filter "$($eType)*.cliXML" | Where-Object{

				$_.CreationTime -ge (Get-Date).AddSeconds(-$Seconds)

			} | ForEach-Object -Process {

				$eData += Import-Clixml $_.fullname

			} #Foreach

				# Populate event count for all event types
				Switch($eType){

					{$_ -eq 'SystemError'}
					{ 
						
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.SystemError           	= [uint32]$eData.count 
						$Summary.System.Error.Count 	= $eObj.SystemError
						
						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
					
					}
					
					{$_ -eq 'ApplicationError'}
					{ 
						
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.ApplicationError           	= [uint32]$eData.count
						$Summary.Application.Error.Count 	= $eObj.ApplicationError
						
						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
					
					}

					{$_ -eq 'SystemWarning'}
					{ 
					
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.SystemWarning 			= [uint32]$eData.count 
						$Summary.System.Warning.Count 	= $eObj.SystemWarning
						
						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
						
					}
					
					{$_ -eq 'ApplicationWarning'}{ 
					
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.ApplicationWarning 			= [uint32]$eData.count
						$Summary.Application.Warning.Count 	= $eObj.ApplicationWarning	

						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
						
					}

					{$_ -eq 'SystemInformation'}
					{ 
						
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.SystemInformation 			= [uint32]$eData.count
						$Summary.System.Information.Count 	= $eObj.SystemInformation

						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
						
					}
					
					{$_ -eq 'ApplicationInformation'}
					{ 
						
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						
						$eObj.ApplicationInformation 			= [uint32]$eData.count 
						$Summary.Application.Information.Count 	= $eObj.ApplicationInformation

						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
						
					}

					{$_ -eq 'Security'}
					{ 
					
						if( ($null -eq $eData.count) -OR ($eData.count -eq '') -OR ($eData.count -like " *") )
						{ $eData.Count = [uint32]'0' }
						
						$eObj.Security 				= [uint32]$eData.count 
						
						$Summary.Security.Count 	= $eObj.Security
					
						Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' == '$($eData.count)' ."
						
					}

				}#Switch

			# Cleanup
			[System.Collections.ArrayList]$eData = @()

	}#Foreach

[System.Collections.ArrayList]$CsvData = @()

if( $Seconds -eq '900' ){

	# $start2 = "yyyy-MM-dd_HHmm"
	$csvData += "$($start2)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemError)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationError)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemWarning)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationWarning)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemInformation)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationInformation)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.Security)"

}

if( $Seconds -eq '86400' ){

	# $start3 = "yyyy-MM-dd"
	$csvData += "$($start3)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemError)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationError)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemWarning)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationWarning)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.SystemInformation)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.ApplicationInformation)"
	$csvData += "$($d)"
	
	$csvData += "$($eObj.Security)"

}

[string]$CsvData = "$CsvData".replace(' ','')

write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eObj | ConvertTo-Json)'"
write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($csvData)'"


Try{

	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Csv data: '$($CsvData)' "
	$csvData | Out-File $csvFileName -Encoding utf8 -Append -Force -Confirm:$false -EA STOP
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Csv data appended to CSV file '$($csvFileName)'"

}
Catch{

	Try{

		write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data could not be appended to CSV file: $($csvFileName)"
		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Trying to append to temporary CSV file: $($csvFileName2)"

		$csvFileName2 = join-path $env:TEMP (split-path $csvFileName -leaf)
		$csvData | Out-File $csvFileName2 -Encoding utf8 -Append -Force -Confirm:$false -EA STOP

		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data appended to temporary CSV file: $($csvFileName2)"

	}
	Catch{

		write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data could not be appended to CSV file: $($csvFileName)"
		write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data could not be appended to CSV file: $($csvFileName2)"

		write-error $_

	}
	Finally{
		
		Write-EventLogMessage -LogName 'Application' -ProviderName "$scriptName" -Message "$csvData" -Id '1' -Level '4' 
		
	}

}

#Cleanup
$eObj = $null
$CsvHeader = ""
$CsvData = ""

}