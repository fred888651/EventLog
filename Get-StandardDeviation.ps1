# Standard deviation (sample)
Function Get-StandardDeviation{

    [CmdletBinding()]
    PARAM
    (
        [Parameter(Mandatory=$true,ValueFromPipeline=$true)]
        [double]$InputObject
    )

    begin {
        $Values = [System.Collections.Generic.List[double]]::new()
    }

    process {
        $Values.Add($InputObject)
    }

    end {

        if ($Values.Count -lt 2) {
            
            Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) At least 2 values are required to calculate sample standard deviation."
            RETURN 

        }

        $Mean = ($Values | Measure-Object -Average).Average
        
        [double]$SumOfSquares = 0
        
        $Values | ForEach-Object -Process{

            $SumOfSquares += [Math]::Pow(($_ - $Mean), 2)
            
        }

        # Sample standard deviation
        [double]$SampleStdDev = [Math]::Sqrt($SumOfSquares / ($Values.Count - 1))
        write-debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Standard deviation (sample) '$($SampleStdDev)' ."
        RETURN $SampleStdDev 

    }
}