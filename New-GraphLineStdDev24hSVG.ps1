function New-GraphLineStdDev24hSVG {
    [CmdletBinding()]
    param(
        [Parameter(mandatory=$false)]
        [string]$CsvPath = (Join-Path $CsvDir "StandardDeviation.CSV") ,

        [Parameter(mandatory=$false)]
        [string]$SvgPath = (Join-Path $GraphDir "Graph-StandardDeviation-$($start2)-$($FQDN).SVG") ,

        [Parameter(mandatory=$false)]
        [ValidateRange(1, 10000)]
        [int]$Last = 96,

        [Parameter(mandatory=$false)]
        [ValidateRange(200, 9600)]
        [uint32]$Width = 1600 ,

        [Parameter(mandatory=$false)]
        [uint32]$Height = [MATH]::Round(( 1.6 * $Width ),0) -as [uint32] ,

        [Parameter(mandatory=$false)]
        [ValidateSet(',', ';')]
        [string]$Delimiter = $CSVDelimiter
    )

    if ([string]::IsNullOrWhiteSpace($CsvPath)) {
        $csvDirectory = Get-Variable -Name CsvDir -Scope 1 -ValueOnly -ErrorAction SilentlyContinue
        if ([string]::IsNullOrWhiteSpace([string]$csvDirectory)) {
            $csvDirectory = Get-Variable -Name CsvDir -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        }
        if ([string]::IsNullOrWhiteSpace([string]$csvDirectory)) {
            $csvDirectory = Join-Path $PSScriptRoot 'CSV'
        }
        $CsvPath = Join-Path $csvDirectory 'standarddeviation.csv'
    }

    $resolvedCsvPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CsvPath)
    if (-not [System.IO.File]::Exists($resolvedCsvPath)) {
        throw "CSV file not found: '$CsvPath'."
    }

    if ([string]::IsNullOrWhiteSpace($SvgPath)) {
        $graphDirectory = Get-Variable -Name GraphDir -Scope 1 -ValueOnly -ErrorAction SilentlyContinue
        if ([string]::IsNullOrWhiteSpace([string]$graphDirectory)) {
            $graphDirectory = Get-Variable -Name GraphDir -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        }
        if ([string]::IsNullOrWhiteSpace([string]$graphDirectory)) {
            $graphDirectory = Join-Path $PSScriptRoot 'Graph'
        }

        $dateName = Get-Variable -Name end3 -Scope 1 -ValueOnly -ErrorAction SilentlyContinue
        if ([string]::IsNullOrWhiteSpace([string]$dateName)) {
            $dateName = Get-Variable -Name end3 -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        }
        if ([string]::IsNullOrWhiteSpace([string]$dateName)) {
            $dateName = (Get-Date).ToString('yyyy-MM-dd')
        }

        $hostName = Get-Variable -Name FQDN -Scope 1 -ValueOnly -ErrorAction SilentlyContinue
        if ([string]::IsNullOrWhiteSpace([string]$hostName)) {
            $hostName = Get-Variable -Name FQDN -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        }
        if ([string]::IsNullOrWhiteSpace([string]$hostName)) {
            $hostName = [System.Net.Dns]::GetHostName()
        }

        $SvgPath = Join-Path $graphDirectory "Graph_StdDev24h_$($dateName)_$($hostName).SVG"
    }
    $resolvedSvgPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SvgPath)

    $requiredColumns = @(
        'DateTime',
        'SystemErrorStandardDeviation',
        'ApplicationErrorStandardDeviation',
        'SecurityStandardDeviation',
        'SystemWarningStandardDeviation',
        'ApplicationWarningStandardDeviation',
        'SystemInformationStandardDeviation',
        'ApplicationInformationStandardDeviation'
    )
    $rows = @(Import-Csv -LiteralPath $resolvedCsvPath -Delimiter $Delimiter -Encoding UTF8 -ErrorAction Stop)
    if ($rows.Count -eq 0) {
        throw "CSV file contains no data rows: '$CsvPath'."
    }

    $availableColumns = @($rows[0].PSObject.Properties.Name)
    foreach ($column in $requiredColumns) {
        if ($column -notin $availableColumns) {
            throw "CSV file is missing the required '$column' column."
        }
    }

    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $dateFormat = 'yyyy-MM-dd_HHmm'
    $parsedRows = [System.Collections.Generic.List[object]]::new()
    $rowNumber = 1

    foreach ($row in $rows) {
        $rowNumber++
        $dateText = [string]$row.DateTime
        $timestamp = [datetime]::MinValue
        if (-not [datetime]::TryParseExact(
                $dateText,
                $dateFormat,
                $culture,
                [System.Globalization.DateTimeStyles]::None,
                [ref]$timestamp
            )) {
            throw "CSV row $rowNumber has an invalid DateTime '$dateText'; expected '$dateFormat'."
        }

        $values = @{}
        foreach ($column in $requiredColumns | Select-Object -Skip 1) {
            $rawValue = [string]$row.$column
            if ([string]::IsNullOrWhiteSpace($rawValue)) {
                $values[$column] = [decimal]0
                continue
            }

            $value = [decimal]0
            if (-not [decimal]::TryParse(
                    $rawValue.Trim(),
                    [System.Globalization.NumberStyles]::Number,
                    $culture,
                    [ref]$value
                ) -or $value -lt 0) {
                throw "CSV row $rowNumber column '$column' must contain a non-negative number or be blank."
            }
            $values[$column] = $value
        }

        $parsedRows.Add([pscustomobject]@{
            DateTime = $timestamp
            Values = $values
        })
    }

    $points = @($parsedRows | Sort-Object DateTime | Select-Object -Last $Last)
    if ($points.Count -eq 0) {
        throw "CSV file contains no usable data rows: '$CsvPath'."
    }

	Set-Location $homeDir 
	. .\ColorHEX.ps1 

    $panels = @(
        [pscustomobject]@{
            Title = 'System events'
            Series = @(
                [pscustomobject]@{ Name = 'Error standard deviation'; Column = 'SystemErrorStandardDeviation'; Color = $colorHEX.PinkLight }
                [pscustomobject]@{ Name = 'Warning standard deviation'; Column = 'SystemWarningStandardDeviation'; Color = $colorHEX.BlueLight }
                [pscustomobject]@{ Name = 'Information standard deviation'; Column = 'SystemInformationStandardDeviation'; Color = $colorHEX.GreenLight }
            )
        }
        [pscustomobject]@{
            Title = 'Application events'
            Series = @(
                [pscustomobject]@{ Name = 'Error standard deviation'; Column = 'ApplicationErrorStandardDeviation'; Color = $colorHEX.PinkMedium }
                [pscustomobject]@{ Name = 'Warning standard deviation'; Column = 'ApplicationWarningStandardDeviation'; Color = $colorHEX.BlueMedium }
                [pscustomobject]@{ Name = 'Information standard deviation'; Column = 'ApplicationInformationStandardDeviation'; Color = $colorHEX.GreenMedium }
            )
        }
        [pscustomobject]@{
            Title = 'Security events'
            Series = @(
                [pscustomobject]@{ Name = 'Security standard deviation'; Column = 'SecurityStandardDeviation'; Color = $colorHEX.BrownMedium }
            )
        }
    )

	$t0 = [datetime]::ParseExact( ($rows.datetime | Select-Object -Last $last)[0] , 'yyyy-MM-dd_HHmm' , $null ).tostring("yyyy-MM-dd HH:mm:ss")
	$t1 = [datetime]::ParseExact( ($rows.datetime | Select-Object -Last $last)[-1] , 'yyyy-MM-dd_HHmm' , $null ).tostring("yyyy-MM-dd HH:mm:ss")
	
    $left = 92
    $right = 36
    $plotWidth = $Width - $left - $right
    $panelTopStart = 56
    $panelSpacing = [int][math]::Floor(($Height - 56) / 3)
    $plotTopOffset = 51
    $plotHeight = [int][math]::Max(100, $panelSpacing - 102)
    $svg = [System.Text.StringBuilder]::new()
    [void]$svg.AppendLine("<svg xmlns='http://www.w3.org/2000/svg' width='$Width' height='$Height' viewBox='0 0 $Width $Height'>")
    [void]$svg.AppendLine("<rect width='100%' height='100%' fill='white'/>")
    [void]$svg.AppendLine("<text x='$left' y='30' font-family='Segoe UI,Arial,sans-serif' font-size='20' font-weight='bold'> [ $($(Get-FQDN)) $($t0) - $($t1) ] Event count standard deviation (sample) </text>")

    for ($panelIndex = 0; $panelIndex -lt $panels.Count; $panelIndex++) {
        $panel = $panels[$panelIndex]
        $panelTop = $panelTopStart + ($panelIndex * $panelSpacing)
        $plotTop = $panelTop + $plotTopOffset
        $plotBottom = $plotTop + $plotHeight
        $panelValues = @(
            foreach ($series in $panel.Series) {
                foreach ($point in $points) {
                    $point.Values[$series.Column]
                }
            }
        )
        $maximum = [decimal](($panelValues | Measure-Object -Maximum).Maximum)
        $tickStep = if ($maximum -le 100) { [decimal]10 } else { [decimal]100 }
        $axisMaximum = [decimal]([math]::Ceiling([double]$maximum / [double]$tickStep) * [double]$tickStep)
        if ($axisMaximum -eq 0) {
            $axisMaximum = $tickStep
        }

        [void]$svg.AppendLine("<text x='$left' y='$($panelTop + 18)' font-family='Segoe UI,Arial,sans-serif' font-size='16' font-weight='bold'>$($panel.Title)</text>")
        $legendX = $left
        foreach ($series in $panel.Series) {
            [void]$svg.AppendLine("<line x1='$legendX' y1='$($panelTop + 36)' x2='$($legendX + 18)' y2='$($panelTop + 36)' stroke='$($series.Color)' stroke-width='3'/>")
            [void]$svg.AppendLine("<text x='$($legendX + 24)' y='$($panelTop + 40)' font-family='Segoe UI,Arial,sans-serif' font-size='11'>$($series.Name)</text>")
            $legendX += 250
        }

        for ($tick = [decimal]0; $tick -le $axisMaximum; $tick += $tickStep) {
            $y = $plotBottom - ($plotHeight * [double]$tick / [double]$axisMaximum)
            $yText = [string]::Format($culture, '{0:0.##}', $y)
            $valueText = [string]::Format($culture, '{0:0.##}', $tick)
            [void]$svg.AppendLine("<line x1='$left' y1='$yText' x2='$($left + $plotWidth)' y2='$yText' stroke='#dddddd' stroke-width='1'/>")
            [void]$svg.AppendLine("<text x='$($left - 10)' y='$([string]::Format($culture, '{0:0.##}', ($y + 4)))' text-anchor='end' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$valueText</text>")
        }

        [void]$svg.AppendLine("<line x1='$left' y1='$plotTop' x2='$left' y2='$plotBottom' stroke='#555'/>")
        [void]$svg.AppendLine("<line x1='$left' y1='$plotBottom' x2='$($left + $plotWidth)' y2='$plotBottom' stroke='#555'/>")
        [void]$svg.AppendLine("<text transform='translate(20 $([string]::Format($culture, '{0:0.##}', ($plotTop + ($plotHeight / 2)))) rotate(-90)' text-anchor='middle' font-family='Segoe UI,Arial,sans-serif' font-size='12'>Event count standard deviation</text>")

        foreach ($series in $panel.Series) {
            $coordinates = [System.Collections.Generic.List[string]]::new()
            for ($pointIndex = 0; $pointIndex -lt $points.Count; $pointIndex++) {
                $x = if ($points.Count -eq 1) {
                    $left + ($plotWidth / 2)
                }
                else {
                    $left + ($plotWidth * $pointIndex / ($points.Count - 1))
                }
                $value = $points[$pointIndex].Values[$series.Column]
                $y = $plotBottom - ($plotHeight * [double]$value / [double]$axisMaximum)
                $xText = [string]::Format($culture, '{0:0.##}', $x)
                $yText = [string]::Format($culture, '{0:0.##}', $y)
                $coordinates.Add("$xText,$yText")
                [void]$svg.AppendLine("<circle cx='$xText' cy='$yText' r='2.5' fill='$($series.Color)'/>")
            }

            if ($coordinates.Count -gt 1) {
                [void]$svg.AppendLine("<polyline points='$([string]::Join(' ', $coordinates))' fill='none' stroke='$($series.Color)' stroke-width='2'/>")
            }
        }

        $labelIndexes = [System.Collections.Generic.List[int]]::new()
        for ($pointIndex = 0; $pointIndex -lt $points.Count; $pointIndex += 16) {
            $labelIndexes.Add($pointIndex)
        }
        if ($labelIndexes.Count -eq 0 -or $labelIndexes[$labelIndexes.Count - 1] -ne ($points.Count - 1)) {
            $labelIndexes.Add($points.Count - 1)
        }

        foreach ($pointIndex in $labelIndexes) {
            $x = if ($points.Count -eq 1) {
                $left + ($plotWidth / 2)
            }
            else {
                $left + ($plotWidth * $pointIndex / ($points.Count - 1))
            }
            $xText = [string]::Format($culture, '{0:0.##}', $x)
            $label = $points[$pointIndex].DateTime.ToString('MM-dd HH:mm', $culture)
            [void]$svg.AppendLine("<line x1='$xText' y1='$plotBottom' x2='$xText' y2='$($plotBottom + 4)' stroke='#555'/>")
            [void]$svg.AppendLine("<text x='$xText' y='$($plotBottom + 17)' text-anchor='middle' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$label</text>")
        }
    }

    [void]$svg.AppendLine('</svg>')
    $outputDirectory = [System.IO.Path]::GetDirectoryName($resolvedSvgPath)
    if ($outputDirectory) {
        [void][System.IO.Directory]::CreateDirectory($outputDirectory)
    }
    [System.IO.File]::WriteAllText(
        $resolvedSvgPath,
        $svg.ToString(),
        [System.Text.UTF8Encoding]::new($false)
    )

    Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Wrote last $last standard deviation SVG to '$resolvedSvgPath'."
    
}
