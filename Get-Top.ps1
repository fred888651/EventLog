# Get-Top Event ID, count and providername (source)
# Append to CSV
Function Get-Top{
[CmdletBinding()]
    PARAM
    (
        
        # Full path to input folder
        [Parameter(Mandatory=$false)]
        [string]$InputFolderFullName = $dataDir ,
        
        # File type
        [Parameter(Mandatory=$false)]
		[ValidateSet('*.cliXML')]
        [string]$Filter = '*.cliXML' ,

		# 15 min or 24 hours
        [Parameter(Mandatory=$false)]
		[ValidateSet('900','86400')]
        [uint32]$Seconds = '900' ,

        # Full path to output CSV file (append)
		[Parameter(Mandatory=$false)]
		[string]$csvFileName = "$($CsvDir)\Top_$($Seconds).CSV" ,

        # CSV delimiter
        [Parameter(Mandatory=$false)]
		[ValidateSet( ',' , ';' )]
        [string]$Delimiter = ","
    
    )




Function Get-TopID{
    
	[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1
		
	)
    
	if($rr.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}

    RETURN [string]($rr | Group-Object -Property Id | Sort-Object count -Descending | Select-Object -First $first).Name

}

Function Get-TopCount{
    
	[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1
		
	)
	
    if($rr.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}

    RETURN [string]($rr | Group-Object -Property Id | Sort-Object count -Descending | Select-Object -First $first).Count

}

Function Get-TopProviderName{

[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1,
		
		[Parameter(Mandatory=$true)]
		[string]$Id # = (Get-TopId)

	)

if($rr.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}


RETURN [string]($rr | Where-Object{ $_.id -eq $id } | Group-Object -Property ProviderName | select-object -first $first).Name

}

Function Set-Top{
	
    [CmdletBinding()]
    
	PARAM(

    [Parameter(Mandatory=$false)]
    [ValidateSet("SystemError", "ApplicationError", "Security")]
    [string]$Type
    
    )
    
    Switch($Type){

            {$_ -eq 'SystemError'}
            {
            
                $summary.System.Error.Top.Count = (Get-TopCount)
                
                $id = (Get-TopId)
                $summary.System.Error.Top.Id = $id 

                $summary.System.Error.Top.ProviderName = (Get-TopProviderName -Id $id) 

				$summary.system.error.top | convertto-json | write-debug 

                Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($summary.System.Error.Top.Count) Id: $($summary.System.Error.Top.Id) ProviderName: $($summary.System.Error.Top.ProviderName) ."

            }

            {$_ -eq 'ApplicationError'}
            {
				
				
                $summary.Application.Error.Top.Count = (Get-TopCount)
                
                $id = (Get-TopId)
                $summary.Application.Error.Top.Id = $id 

                $summary.Application.Error.Top.ProviderName = (Get-TopProviderName -Id $id) 
				
				$summary.application.error.top | convertto-json | write-debug 
				
				Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($summary.Application.Error.Top.Count) Id: $($summary.Application.Error.Top.Id) ProviderName: $($summary.Application.Error.Top.ProviderName) ."


            }
            
            {$_ -eq 'Security'}
            {
				
				# Security event log is usually the largest and most busy one, so nice to have a timer measurement in log file...
				$swSecTop = [System.Diagnostics.Stopwatch]::startNew()
				
				$id = (Get-TopId)
				$summary.Security.Top.Id = $id  
                $summary.Security.Top.Count = (Get-TopCount)
				$summary.Security.Top.ProviderName = (Get-TopProviderName -Id $id) 
                
				$swSecTop.Stop()
				
				$summary.security.top | convertto-json | write-debug 
				
				Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) processed in $($swSecTop.Elapsed.TotalMilliseconds) [milliseconds] ." 

				Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($summary.Security.Top.Count) Id: $($summary.Security.Top.Id) ProviderName: $($summary.Security.Top.ProviderName) ."

            } 
        } # Switch

}

# System error, application error, security only

@(

'Security',
'SystemError',
'ApplicationError'

) | ForEach-Object -Process{

    Try{

        $type = $null
        $type = $_

        #Workaround: 'Cannot overwrite variable r because the variable has been optimized.'
        New-Variable -Name 'rr' -Value ([System.Collections.ArrayList]::new()) -Force
		

        Get-ChildItem $InputFolderFullName -File -Filter $filter -EA STOP | Select-Object FullName,Name,Length,CreationTime | Where-Object{
    
            $_.name -MATCH $type -AND 
            $_.creationTime -ge (Get-Date).AddSeconds(-$seconds) -AND 
            $_.length -gt 82
        
        } | Sort-Object creationTime | foreach-object -Process{
            
            Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type): $($($_ | Select-Object length,creationTime,Fullname | ConvertTo-Json))"
            
                $rr += Import-cliXML -Path $_.fullname -EA STOP
            
            Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type): $($rr.count) event/s stored ." 
            
        }# Foreach 

    }
    Catch{
    
        Write-Error $_
    
    }

    Set-Top -Type $type
    
}# Foreach 

Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($($($summary | ConvertTo-Json)))"

[string]$d = $Delimiter

if( !(Test-Path $csvFileName -PathType Leaf) )
{

    [System.Collections.ArrayList]$csvHeader = @() 
	
	$csvHeader += "DateTime"
    $csvHeader += "$($d)"
    $csvHeader += "SystemErrorTopId"
	$csvHeader += "$($d)"
	$csvHeader += "SystemErrorTopCount"
	$csvHeader += "$($d)"
	$csvHeader += "SystemErrorTopProviderName"
    $csvHeader += "$($d)"
	
    $csvHeader += "ApplicationErrorTopId"
	$csvHeader += "$($d)"
	$csvHeader += "ApplicationErrorTopCount"
	$csvHeader += "$($d)"
	$csvHeader += "ApplicationErrorTopProviderName"
    $csvHeader += "$($d)"
    	
	$csvHeader += "SecurityTopId"
	$csvHeader += "$($d)"
	$csvHeader += "SecurityTopCount"
	$csvHeader += "$($d)"
	$csvHeader += "SecurityTopProviderName"
	
    [string]$csvHeader = "$csvHeader".Replace(' ','')    

    Try{
    
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created CSV file and wrote header: $($CsvHeader) --> $($CsvFileName) ."
        $CsvHeader | Out-File $csvFileName -Encoding utf8 -Force -Confirm:$false
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created new CSV file $($CsvFileName) ."
    
    }
    Catch{

        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to create CSV file with header: $($CsvHeader) --> $($CsvFileName) ."
        Write-Error $_

    }

}

[System.Collections.ArrayList]$CsvData = @()

$CsvData += "$start2" 
$CsvData += "$($d)"
$CsvData += "$($summary.System.Error.Top.Id)"
$CsvData += "$($d)"
$CsvData += "$($summary.System.Error.Top.Count)"
$CsvData += "$($d)"
$CsvData += "$($summary.System.Error.Top.ProviderName)"
$CsvData += "$($d)"

$CsvData += "$($summary.Application.Error.Top.Id)"
$CsvData += "$($d)"
$CsvData += "$($summary.Application.Error.Top.Count)"
$CsvData += "$($d)"
$CsvData += "$($summary.Application.Error.Top.ProviderName)"
$CsvData += "$($d)"

$CsvData += "$($summary.Security.Top.Id)"
$CsvData += "$($d)"
$CsvData += "$($summary.Security.Top.Count)"
$CsvData += "$($d)"
$CsvData += "$($summary.Security.Top.ProviderName)"

[string]$CsvData = "$CsvData".Replace(' ','')  

Try{

    
    Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($CsvData) ."
    $CsvData | out-file $csvFileName -Encoding utf8 -Append -Force -Confirm:$false -EA STOP
    Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Added data: $($CsvData) --> $($CsvFileName) ."
    
}
Catch{
    
    Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to add data: $($CsvData) --> $($CsvFileName) ."
    Write-Error $_

}

If($rr.count -gt 0){

	Try{	

		$rr.Clear()
		$rr.TrimToSize()

	}
	Catch{
		
		Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) collection could not be cleared/trimmer $_"
		
	}

}

$CsvHeader   = ""
$CsvData     = ""
$csvFileName = ""

} # Get-Top 