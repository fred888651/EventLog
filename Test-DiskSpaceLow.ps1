Function Test-DiskSpaceLow{

    [CmdletBinding()]
    [OutputType([boolean])]

    PARAM(
        
        # Drive letter OS drive 
        [Parameter(Mandatory=$false)]
        [string]
        $DeviceID = (Split-Path $homeDir -NoQualifier).Split('\')[0] ,

        # Min free GB
        [Parameter(Mandatory=$false)]
        [ValidateRange( (1/2) , 1024 )]
        [double]
        $MinFreeGB = 30 ,

        # Min free relative
        # 1/5 * 250mb = 50 mb
        [Parameter(Mandatory=$false)]
        [ValidateRange( (1/5) , (1/3) )]
        [double]
        $MinFreeRelative = [math]::round(( (1/5) ),1)

    )

$logicalDisk             = Get-CimInstance Win32_LogicalDisk -filter 'drivetype=3' | Where-Object {$_.deviceID -eq $DeviceID }

if($null -eq $logicalDisk.size -OR $logicalDisk.size -eq '0')
{
    
    Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Division by zero ."
    RETURN 

}

[double]$freeGB          = [math]::round(( ($logicalDisk.FreeSpace/1kb/1mb) ),1)
[double]$freeRelative    = [math]::round(( ($logicalDisk.freeSpace / $logicalDisk.size) ),1)

$logicalDisk = $null 

    If( $freeGB -le $MinFreeGB )
    {

        Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Free $DeviceID disk space <= $minfreegb [gb] ."
        RETURN $TRUE 

    }


    If( $freeRelative -le $MinFreeRelative )
    {

        Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Free $DeviceID disk space <= $minfreerelative [%] ."
        RETURN $TRUE 

    }

 Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Free $DeviceID disk space > $minfreeGB [GB] or $minfreerelative [%] ."
 RETURN $FALSE 

}