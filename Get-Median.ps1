Function Get-Median {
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

        if ($Values.Count -eq 0) {
            
            write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No values."
            RETURN 

        }

        [double[]]$Sorted = $Values | Sort-Object

        $Count  = $Sorted.Count
        $Middle = [math]::Floor($Count / 2)

        if (($Count % 2) -eq 1) {

            # Odd number of values
            RETURN [double]($Sorted[$Middle])

        }
        else {

            # Even number of values
            RETURN [double](($Sorted[$Middle - 1] + $Sorted[$Middle])/2)

        }
    }
}