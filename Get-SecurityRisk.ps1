# Search security event log for high risk event Id's
# https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor

Function Get-SecurityRisk{
[CmdletBinding()]
PARAM()

$SecurityId = @{

    'HighRisk' = @{

        'A monitored security event pattern has occurred.' = @{
            Id          = '4618'
            Description = 'A monitored security event pattern has occurred.'
        }

        'A replay attack was detected. May be a harmless false positive due to misconfiguration error.' = @{
            Id          = '4649'
            Description = 'A replay attack was detected. May be a harmless false positive due to misconfiguration error.'
        }

        'System audit policy was changed.' = @{
            Id          = '4719'
            Description = 'System audit policy was changed.'
        }

        'SID History was added to an account.' = @{
            Id          = '4765'
            Description = 'SID History was added to an account.'
        }

        'An attempt to add SID History to an account failed.' = @{
            Id          = '4766'
            Description = 'An attempt to add SID History to an account failed.'
        }

        'An attempt was made to set the Directory Services Restore Mode.' = @{
            Id          = '4794'
            Description = 'An attempt was made to set the Directory Services Restore Mode.'
        }

        'Role separation enabled.' = @{
            Id          = '4897'
            Description = 'Role separation enabled.'
        }

        'Special groups have been assigned to a new logon.' = @{
            Id          = '4964'
            Description = 'Special groups have been assigned to a new logon.'
        }

        'A security setting was updated on the OCSP Responder Service.' = @{
            Id          = '5124'
            Description = 'A security setting was updated on the OCSP Responder Service.'
        }

        'The audit log was cleared.' = @{
            Id          = '1102'
            Description = 'The audit log was cleared.'
        }

    }

    'MediumRisk' = @{

        'Administrator recovered system from CrashOnAuditFail. Users who are not administrators will now be allowed to log on. Some auditable activity might not have been recorded.' = @{
            Id          = '4621'
            Description = 'Administrator recovered system from CrashOnAuditFail. Users who are not administrators will now be allowed to log on. Some auditable activity might not have been recorded.'
        }

        'SIDs were filtered.' = @{
            Id          = '4675'
            Description = 'SIDs were filtered.'
        }

        'Backup of data protection master key was attempted.' = @{
            Id          = '4692'
            Description = 'Backup of data protection master key was attempted.'
        }

        'Recovery of data protection master key was attempted.' = @{
            Id          = '4693'
            Description = 'Recovery of data protection master key was attempted.'
        }

        'A new trust was created to a domain.' = @{
            Id          = '4706'
            Description = 'A new trust was created to a domain.'
        }

        'Kerberos policy was changed.' = @{
            Id          = '4713'
            Description = 'Kerberos policy was changed.'
        }

        'Encrypted data recovery policy was changed.' = @{
            Id          = '4714'
            Description = 'Encrypted data recovery policy was changed.'
        }

        'The audit policy (SACL) on an object was changed.' = @{
            Id          = '4715'
            Description = 'The audit policy (SACL) on an object was changed.'
        }

        'Trusted domain information was modified.' = @{
            Id          = '4716'
            Description = 'Trusted domain information was modified.'
        }

        'An attempt was made to reset an account''s password.' = @{
            Id          = '4724'
            Description = 'An attempt was made to reset an account''s password.'
        }

        'A security-enabled global group was created.' = @{
            Id          = '4727'
            Description = 'A security-enabled global group was created.'
        }

        'A security-enabled local group was changed.' = @{
            Id          = '4735'
            Description = 'A security-enabled local group was changed.'
        }

        'A security-enabled global group was changed.' = @{
            Id          = '4737'
            Description = 'A security-enabled global group was changed.'
        }

        'Domain Policy was changed.' = @{
            Id          = '4739'
            Description = 'Domain Policy was changed.'
        }

        'A security-enabled universal group was created.' = @{
            Id          = '4754'
            Description = 'A security-enabled universal group was created.'
        }

        'A security-enabled universal group was changed.' = @{
            Id          = '4755'
            Description = 'A security-enabled universal group was changed.'
        }

        'A security-disabled group was deleted.' = @{
            Id          = '4764'
            Description = 'A security-disabled group was deleted.'
        }

        'A group''s type was changed.' = @{
            Id          = '4764'
            Description = 'A group''s type was changed.'
        }

        'The ACL was set on accounts which are members of administrators groups.' = @{
            Id          = '4780'
            Description = 'The ACL was set on accounts which are members of administrators groups.'
        }

        'RPC detected an integrity violation while decrypting an incoming message.' = @{
            Id          = '4816'
            Description = 'RPC detected an integrity violation while decrypting an incoming message.'
        }

        'A trusted forest information entry was added.' = @{
            Id          = '4865'
            Description = 'A trusted forest information entry was added.'
        }

        'A trusted forest information entry was removed.' = @{
            Id          = '4866'
            Description = 'A trusted forest information entry was removed.'
        }

        'A trusted forest information entry was modified.' = @{
            Id          = '4867'
            Description = 'A trusted forest information entry was modified.'
        }

        'The certificate manager denied a pending certificate request.' = @{
            Id          = '4868'
            Description = 'The certificate manager denied a pending certificate request.'
        }

        'Certificate Services revoked a certificate.' = @{
            Id          = '4870'
            Description = 'Certificate Services revoked a certificate.'
        }

        'The security permissions for Certificate Services changed.' = @{
            Id          = '4882'
            Description = 'The security permissions for Certificate Services changed.'
        }

        'The audit filter for Certificate Services changed.' = @{
            Id          = '4885'
            Description = 'The audit filter for Certificate Services changed.'
        }

        'The certificate manager settings for Certificate Services changed.' = @{
            Id          = '4890'
            Description = 'The certificate manager settings for Certificate Services changed.'
        }

        'A property of Certificate Services changed.' = @{
            Id          = '4892'
            Description = 'A property of Certificate Services changed.'
        }

        'One or more rows have been deleted from the certificate database.' = @{
            Id          = '4896'
            Description = 'One or more rows have been deleted from the certificate database.'
        }

        'The CrashOnAuditFail value has changed.' = @{
            Id          = '4906'
            Description = 'The CrashOnAuditFail value has changed.'
        }

        'Auditing settings on object were changed.' = @{
            Id          = '4907'
            Description = 'Auditing settings on object were changed.'
        }

        'Special Groups Logon table modified.' = @{
            Id          = '4908'
            Description = 'Special Groups Logon table modified.'
        }

        'Per User Audit Policy was changed.' = @{
            Id          = '4912'
            Description = 'Per User Audit Policy was changed.'
        }

        'IPsec dropped an inbound packet that failed an integrity check.' = @{
            Id          = '4960'
            Description = 'IPsec dropped an inbound packet that failed an integrity check.'
        }

        'IPsec dropped an inbound packet that failed a replay check.' = @{
            Id          = '4961'
            Description = 'IPsec dropped an inbound packet that failed a replay check.'
        }

        'IPsec dropped an inbound packet that failed a replay check. The inbound packet had too low a sequence number to ensure it was not a replay.' = @{
            Id          = '4962'
            Description = 'IPsec dropped an inbound packet that failed a replay check. The inbound packet had too low a sequence number to ensure it was not a replay.'
        }

        'IPsec dropped an inbound clear text packet that should have been secured.' = @{
            Id          = '4963'
            Description = 'IPsec dropped an inbound clear text packet that should have been secured.'
        }

        'IPsec received a packet from a remote computer with an incorrect Security Parameter Index (SPI).' = @{
            Id          = '4965'
            Description = 'IPsec received a packet from a remote computer with an incorrect Security Parameter Index (SPI).'
        }

    }

}

# Build RegEx 

[System.Collections.ArrayList]$rx = @()

[uint32]$i=1
 
$SecurityId.HighRisk.Values.Id | ForEach-Object -Process{

		if( $i -eq ($SecurityId.HighRisk.Values.Id | Measure-Object).count ){
			
			$rx += $_
			[string]$RegEx = "$rx".Replace(' ','')
			$rx.clear() 

		}
		else
		{

			$rx += $_ + "|"

		} 

	$i++

}

write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Regular expression == $($rx) ."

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
	
	$filtered = $eData | Select-Object TimeCreated,Id,RecordID,ProviderName,Message | Where-Object{ $_.id -match $regEx }
				
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eDataTop.count)' events filtered in '$($sws.Elapsed.Milliseconds)' [milliseconds] ."
	$swS.stop() 
	
	$filtered | convertto-json | foreach-object -process{  
		
		#write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)  $($_.TimeCreated)`n $($_.Id)`n ($_.RecordID)`n $($_.ProviderName)`n $($_.Message)"
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($_)"
	
	}	
	
	if($filtered.count -eq 0){ 

		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No events. Will write empty file." 

	}
	
	$filtered | Out-File $SecurityHighRiskFullName -Encoding utf8 -Force -confirm:$false
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Wrote '$($filtered.count)' event/s to $SecurityHighRiskFullName ."
	
	###
	
	[uint16]$first = '10'
	$SecurityHighRiskTopFullName = Join-Path $secDir "Security-HighRisk-Top-$($first)-$($start2)-$($fqdn).json"
	
	$swS = [System.Diagnostics.Stopwatch]::StartNew()
	
	$eDataTop = $filtered | Select-Object TimeCreated,Id,RecordID,ProviderName,Message | Group-Object -Property Id | Sort-Object Count -Descending | Select-Object -First $first | Select-Object @{ name='Id' ; expression={ $_.name } } | ConvertTo-Json 
				
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($filtered.count)' events grouped in '$($sws.Elapsed.Milliseconds)' [milliseconds] ."
	$swS.stop() 
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eDataTop.count)' events filtered in '$($sws.Elapsed.Milliseconds)' [milliseconds] ."
	
	$eDataTop | foreach-object -process{  
		
		write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Count: $($_.count) Id: $($_.Id)"
	
	}
	
	$eDataTop | Out-File $SecurityHighRiskTopFullName -Encoding utf8 -Force -confirm:$false
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Wrote to '$($eDataTop.count)' event/s $SecurityHighRiskTopFullName ."
	
	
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
		$CSVData += $filtered.count
		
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
	
}

Write-SecurityRisk

# Populate summary 
if( ($null -eq $filtered.count) -OR ($filtered.count -eq '') -OR ($filtered.count -like " *") )
{

$Summary.Security.HighRiskCount = [uint32]'0'
	
}
else
{
	
$Summary.Security.HighRiskCount = $filtered.count
	
}

}