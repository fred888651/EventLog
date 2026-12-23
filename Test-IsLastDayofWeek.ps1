Function Test-IsLastDayofWeek{
    
    [uint16]$t0 = Get-WeekNumber -Date (Get-Date)
    [uint16]$t1 = Get-WeekNumber -Date (Get-Date).AddDays(1)
    
    RETURN $t0 -lt $t1 
 
}