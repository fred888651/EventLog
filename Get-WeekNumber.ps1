function Get-WeekNumber {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [datetime]$Date = (Get-Date)
    )

    $calendar = [System.Globalization.CultureInfo]::InvariantCulture.Calendar

    $day = $calendar.GetDayOfWeek($Date)

    if ($day -ge [DayOfWeek]::Monday -and $day -le [DayOfWeek]::Wednesday) {
        $Date = $Date.AddDays(3)
    }

    return $calendar.GetWeekOfYear(
        $Date,
        [System.Globalization.CalendarWeekRule]::FirstFourDayWeek,
        [DayOfWeek]::Monday
    )
}