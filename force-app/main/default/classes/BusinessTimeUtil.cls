public class BusinessTimeUtil {

    public enum WindowMode {
        USER_TIMEZONE_9_TO_7,
        EASTERN_TIMEZONE_9_TO_7
    }

    private static final String EASTERN_TZ_SID = 'America/New_York';

    // Cache holidays per-transaction to avoid repeated queries
    private static Set<Date> holidayCache;
    private static Date holidayCacheMin;
    private static Date holidayCacheMax;

    public static Long businessSeconds(Datetime startUtc, Datetime endUtc, String userTimeZoneSidKey, WindowMode mode) {
        System.debug('startUtc ## ' + startUtc);
        System.debug('endUtc ## ' + endUtc);
        System.debug('userTimeZoneSidKey ## ' + userTimeZoneSidKey);
        System.debug('mode ## ' + mode);
        if (startUtc == null || endUtc == null) return 0;
        if (endUtc.getTime() <= startUtc.getTime()) return 0;

        String tzSid = (mode == WindowMode.EASTERN_TIMEZONE_9_TO_7)
            ? EASTERN_TZ_SID
            : (String.isBlank(userTimeZoneSidKey) ? UserInfo.getTimeZone().getID() : userTimeZoneSidKey);
		System.debug('tzSid ## ' + tzSid);
        TimeZone tz = TimeZone.getTimeZone(tzSid);
        System.debug('tz ## ' + tz);

        // Convert start/end to local dates for looping
        Date startLocalDate = localDate(startUtc, tz);
        Date endLocalDate   = localDate(endUtc, tz);

        
        System.debug('startLocalDate ## ' + startLocalDate);
        System.debug('endLocalDate ## ' + endLocalDate);
        // Load holidays for date range
        Set<Date> holidays = getHolidays(startLocalDate, endLocalDate);
		System.debug('holidays ## ' + holidays);
        Long totalSeconds = 0;

        for (Date d = startLocalDate; d.daysBetween(endLocalDate) >= 0; d = d.addDays(1)) {
            if (isWeekend(d, tz)) continue;
            if (holidays.contains(d)) continue;

            // Local window: 09:00:00 -> 19:00:00
            Datetime dayStartUtc = localToUtc(d, Time.newInstance(9, 0, 0, 0), tz);
            Datetime dayEndUtc   = localToUtc(d, Time.newInstance(19, 0, 0, 0), tz);
            System.debug('dayStartUtc ## ' + dayStartUtc);
            System.debug('dayEndUtc ## ' + dayEndUtc);
            System.debug('startUtc ## ' + startUtc);
            System.debug('endUtc ## ' + endUtc);
            Datetime s = (startUtc.getTime() > dayStartUtc.getTime()) ? startUtc : dayStartUtc;
            Datetime e = (endUtc.getTime()   < dayEndUtc.getTime())   ? endUtc   : dayEndUtc;
            System.debug('s ## ' + s);
            System.debug('e ## ' + e);
            if (e.getTime() > s.getTime()) {
                Long ms = e.getTime() - s.getTime();
                System.debug('ms '+ ms);
                totalSeconds += (ms / 1000);
                System.debug('totalSeconds '+ totalSeconds);
            }
        }

        return totalSeconds;
    }

    /*public static Decimal secondsToMinutes(Long seconds) {
        if (seconds == null) return 0;
        return (Decimal.valueOf(seconds) / 60);
    }*/
    
    /*public static String secondsToMinutes(Long seconds) {
        if (seconds == null) return '0 minutes 0 seconds';
        
        Long minutes = seconds / 60;
        Long remainingSeconds = Math.mod(seconds, 60);
        
        String minuteLabel = minutes == 1 ? 'minute' : 'minutes';
        String secondLabel = remainingSeconds == 1 ? 'second' : 'seconds';
        
        return minutes + ' ' + minuteLabel + ' ' + remainingSeconds + ' ' + secondLabel;
    }*/

    public static String secondsToDHMS(Long seconds) {
        if (seconds == null || seconds <= 0) {
            return '0:0:0:0';
        }
        
        Long days = seconds / 36000; // 60 * 60 * 10
        Long remainingAfterDays = Math.mod(seconds, 36000);
        
        Long hours = remainingAfterDays / 3600; // 60 * 60
        Long remainingAfterHours = Math.mod(remainingAfterDays, 3600);
        
        Long minutes = remainingAfterHours / 60;
        Long remainingSeconds = Math.mod(remainingAfterHours, 60);
        
        return days + ':' + hours + ':' + minutes + ':' + remainingSeconds;
    }



    
    private static Date localDate(Datetime utcDt, TimeZone tz) {
        // Use format with timezone, then Date.valueOf
        String ymd = utcDt.format('yyyy-MM-dd', tz.getID());
        return Date.valueOf(ymd);
    }

    private static Datetime localToUtc(Date localDate, Time localTime, TimeZone tz) {
        // Approximation method:
        // 1) assume local date/time as if it were GMT
        // 2) subtract timezone offset at that moment
        Datetime approx = Datetime.newInstanceGmt(localDate, localTime);
        Integer offsetMs = tz.getOffset(approx);
        return approx.addSeconds(-1 * (offsetMs / 1000));
    }

    private static Boolean isWeekend(Date d, TimeZone tz) {
        // Compute day-of-week in the target timezone (Mon=1..Sun=7 via 'u')
        Datetime noonUtc = localToUtc(d, Time.newInstance(12, 0, 0, 0), tz);
        Integer dow = Integer.valueOf(noonUtc.format('u', tz.getID()));
        return (dow == 6 || dow == 7);
    }

    private static Set<Date> getHolidays(Date minD, Date maxD) {
        if (minD == null || maxD == null) return new Set<Date>();

        // refresh cache if needed
        if (holidayCache == null || holidayCacheMin == null || holidayCacheMax == null
            || minD < holidayCacheMin || maxD > holidayCacheMax) {

            holidayCache = new Set<Date>();
            holidayCacheMin = minD;
            holidayCacheMax = maxD;

            for (Holiday h : [
                SELECT ActivityDate
                FROM Holiday
                WHERE ActivityDate >= :minD
                  AND ActivityDate <= :maxD
            ]) {
                holidayCache.add(h.ActivityDate);
            }
        }
        return holidayCache;
    }
}