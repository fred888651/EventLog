# Search security event log for high risk event Id's
# https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor

Function Get-SecurityRisk{
[CmdletBinding()]
PARAM()

# Load event ID's to monitor 
Set-Location $homeDir 
. .\Set-SecurityID.ps1 


# Build Regular expression

[uint32]$i=1 
[string]$regEx = ""

$SecurityId.HighRisk.values.id | Sort-Object | ForEach-Object -Process{

    if($i -lt $SecurityId.HighRisk.count){

        $regEx = $RegEx + $_ + "|"

    }
    else
    {

        $regEx = $RegEx + $_

    }

  $i++

}

write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Regular expression == $($regEx) ."

# Get security event log from cliXML 

[System.Collections.ArrayList]$eData = @()

[uint32]$Seconds = (15*60)
write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Seconds '$($seconds)' ."

Get-ChildItem $dataDir -file -filter 'Security*.cliXML' | Where-Object {$_.creationTime -ge (get-date).addSeconds(-$seconds) } | ForEach-Object -Process{

    $eData += Import-CliXML $_.fullname
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Added $($_.fullname) to collection ."
	
}

# Write report to file

Function Write-SecurityRisk{
[CmdletBinding()]
PARAM(

[Parameter(Mandatory=$false)]
[ValidateSet(",", ";")]
[string]$Delimiter = $CSVDelimiter

)
	
	$d = $Delimiter
	
	### Always write to file, even if no events
	### Security event log is usually very very busy, put in a timer, nice to have in event log, if running on a primary domain controller w lots of users/logins etc
	$SecurityHighRiskFullName = Join-Path $secDir "Security-HighRisk-$($start2)-$($fqdn).txt"
	
	
	
	# 23614/157.0006033 == 150,407065346608 == about 150 events/sec on old xeon cpu
	$swS = [System.Diagnostics.Stopwatch]::StartNew()
	
	$filtered = @(
		$eData | Select-Object TimeCreated,Id,RecordID,ProviderName,Message | Where-Object{ $_.id -match $regEx }
	)

	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($filtered.Count)' events filtered in '$($swS.Elapsed.Milliseconds)' [milliseconds] ."
	$swS.stop() 
	
	$filtered | convertto-json | foreach-object -process{  
		
		#write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)  $($_.TimeCreated)`n $($_.Id)`n ($_.RecordID)`n $($_.ProviderName)`n $($_.Message)"
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($_)"
	
	}	
	
	if($filtered.Count -eq 0){

		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No events. Will write empty file." 

	}
	
	$filtered | Out-File $SecurityHighRiskFullName -Encoding utf8 -Force -confirm:$false
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Wrote '$($filtered.Count)' event/s to $SecurityHighRiskFullName ."
	
	###
	
	[uint16]$first = '10'
	$SecurityHighRiskTopFullName = Join-Path $secDir "Security-HighRisk-Top-$($first)-$($start2)-$($fqdn).json"
	
	$swS = [System.Diagnostics.Stopwatch]::StartNew()
	
	$eDataTop = @(
		$filtered |
			Select-Object TimeCreated,Id,RecordID,ProviderName,Message |
			Group-Object -Property Id |
			Sort-Object Count -Descending |
			Select-Object -First $first |
			Select-Object @{ Name = 'Id'; Expression = { $_.Name } }, Count
	)
				
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eDataTop.Count)' event IDs grouped in '$($swS.Elapsed.Milliseconds)' [milliseconds] ."
	$swS.stop() 
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eDataTop.Count)' top event IDs selected ."
	
	$eDataTop | foreach-object -process{  
		
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Count: $($_.count) Id: $($_.Id)"
	
	}
	
	ConvertTo-Json -InputObject $eDataTop | Out-File $SecurityHighRiskTopFullName -Encoding utf8 -Force -confirm:$false
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Wrote '$($eDataTop.Count)' top event IDs to $SecurityHighRiskTopFullName ."
	
	
	# CSV 
	$HighRiskCSVFullName = Join-Path $CsvDir "Security-HighRisk-$($fqdn).CSV"
	
	# Write CSV Header to new file, if file do not exist
	
	if( !(test-path $HighRiskCSVFullName -pathtype leaf) )
	{
		
		$CSVHeader = @() 
		
		$CSVHeader += "DateTime"
		$CSVHeader += "$($d)"
		$CSVHeader += "SecurityHighRiskIDCount"
		
		[string]$CSVHeader = "$CSVHeader".replace(' ','')
		
		Try{
		
			$CSVHeader | out-file $HighRiskCSVFullName -encoding UTF8 -force -confirm:$false -EA STOP | out-null 
			write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created new file $CsvHeader --> $HighRiskCSVFullName"
		
		}
		Catch{
			
			write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Create new file failed $HighRiskCSVFullName"
			write-error $_
			
		}
		
	}
		
		
	# Populate CSV data and append to CSV file 
	
		$CSVData = @() 
		
		$CSVData += "$Start2"
		$CSVData += "$($d)"
		$CSVData += $filtered.Count
		
		[string]$CSVData = "$CSVData".replace(' ','')
		
		Try{
		
			$CSVData | out-file $HighRiskCSVFullName -encoding UTF8 -Append -force -confirm:$false -EA STOP | out-null 
			write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Appended data $CSVData --> $HighRiskCSVFullName"
			
		}
		Catch{
			
			write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Appended data failed $CSVData --> $HighRiskCSVFullName"
			write-error $_
			
		}
		Finally{
				
				#$filtered = @()
				#$eDataTop = @() 

		}
	
	$Summary.Security.HighRiskCount = [uint32]$filtered.Count
}

Write-SecurityRisk

}