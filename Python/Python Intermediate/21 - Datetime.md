# Datetime

Python's `datetime` module provides classes for working with dates, times, and time intervals. Date and time handling comes up constantly in data engineering — timestamps on records, scheduling, time-based filtering, and calculating durations.

---

## Core Classes

The `datetime` module has several classes, but you'll primarily use three:

- **`date`** — A calendar date (year, month, day).
- **`time`** — A time of day (hour, minute, second, microsecond).
- **`datetime`** — A combination of date and time.
- **`timedelta`** — A duration (the difference between two dates or times).

```python
from datetime import date, time, datetime, timedelta
```

---

## Working with Dates

```python
from datetime import date

today = date.today()            # e.g., date(2026, 3, 24)
specific = date(2026, 1, 15)   # January 15, 2026

today.year                      # 2026
today.month                     # 3
today.day                       # 24
today.weekday()                 # 0=Monday, 6=Sunday
today.isoformat()               # '2026-03-24'
```

---

## Working with Datetime

```python
from datetime import datetime

now = datetime.now()            # current local date and time
specific = datetime(2026, 3, 24, 14, 30, 0)  # March 24, 2026 at 2:30 PM

now.year                        # 2026
now.hour                        # 14
now.minute                      # 30
now.date()                      # date object
now.time()                      # time object
```

---

## Formatting: datetime to String

Use `strftime()` to convert a datetime to a formatted string:

```python
from datetime import datetime

now = datetime.now()
now.strftime("%Y-%m-%d")               # '2026-03-24'
now.strftime("%B %d, %Y")              # 'March 24, 2026'
now.strftime("%Y-%m-%d %H:%M:%S")      # '2026-03-24 14:30:00'
now.strftime("%I:%M %p")               # '02:30 PM'
```

Common format codes:

| Code | Meaning | Example |
|---|---|---|
| `%Y` | 4-digit year | `2026` |
| `%m` | Month (zero-padded) | `03` |
| `%d` | Day (zero-padded) | `24` |
| `%H` | Hour (24-hour) | `14` |
| `%I` | Hour (12-hour) | `02` |
| `%M` | Minute | `30` |
| `%S` | Second | `00` |
| `%p` | AM/PM | `PM` |
| `%A` | Full weekday name | `Tuesday` |
| `%B` | Full month name | `March` |
| `%j` | Day of year | `083` |

---

## Parsing: String to datetime

Use `strptime()` to parse a string into a datetime object:

```python
from datetime import datetime

dt = datetime.strptime("2026-03-24 14:30:00", "%Y-%m-%d %H:%M:%S")
# datetime(2026, 3, 24, 14, 30)

dt = datetime.strptime("March 24, 2026", "%B %d, %Y")
# datetime(2026, 3, 24, 0, 0)
```

The format string must match the input exactly or you'll get a `ValueError`. This is the most common source of frustration with `strptime` — getting the format string right.

Memory aid: **`strftime`** = string **f**rom time. **`strptime`** = string **p**arse time.

---

## Timedelta: Date Arithmetic

A **`timedelta`** represents a duration. You can add or subtract them from dates and datetimes:

```python
from datetime import datetime, timedelta

now = datetime.now()

# Add time
tomorrow = now + timedelta(days=1)
next_week = now + timedelta(weeks=1)
later = now + timedelta(hours=3, minutes=30)

# Subtract time
yesterday = now - timedelta(days=1)

# Difference between two datetimes
start = datetime(2026, 1, 1)
end = datetime(2026, 3, 24)
duration = end - start          # timedelta object
duration.days                   # 82
duration.total_seconds()        # 7084800.0
```

`timedelta` supports days, seconds, microseconds, milliseconds, minutes, hours, and weeks as arguments. Internally it stores only days, seconds, and microseconds.

---

## Comparing Dates and Times

Datetime objects support standard comparison operators:

```python
from datetime import datetime

deadline = datetime(2026, 4, 1)
now = datetime.now()

if now < deadline:
    print("Still have time")
elif now == deadline:
    print("Deadline is now")
else:
    print("Past the deadline")
```

---

## Time Zones

Naive datetime objects (the default) have no time zone information. For time zone-aware datetimes, use the `zoneinfo` module (Python 3.9+):

```python
from datetime import datetime
from zoneinfo import ZoneInfo

# Create a timezone-aware datetime
utc_now = datetime.now(ZoneInfo("UTC"))
eastern = datetime.now(ZoneInfo("America/New_York"))
tokyo = datetime.now(ZoneInfo("Asia/Tokyo"))

# Convert between time zones
utc_time = datetime.now(ZoneInfo("UTC"))
local_time = utc_time.astimezone(ZoneInfo("America/Chicago"))
```

For Python versions before 3.9, the third-party `pytz` library provides the same functionality.

**Best practice for data engineering:** Store timestamps in UTC internally. Convert to local time only for display.

---

## Timestamps

Convert between datetime objects and Unix timestamps (seconds since January 1, 1970):

```python
from datetime import datetime

# Datetime to timestamp
now = datetime.now()
ts = now.timestamp()            # e.g., 1774598400.0

# Timestamp to datetime
dt = datetime.fromtimestamp(ts)

# UTC timestamp to datetime
dt_utc = datetime.utcfromtimestamp(ts)
```

Unix timestamps are common in APIs, databases, and log files.
