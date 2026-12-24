#!/usr/bin/perl

# A local day has 23 or 25 hours when daylight saving starts or ends. The day
# boundaries must be on the calendar day nevertheless.

use strict;
use warnings;

use FindBin;
use lib "$FindBin::Bin/../lib";

use POSIX qw(tzset);
use Test::More;

BEGIN {

    # DateHelper parses dates with it, but only epochs are used here. So the
    # tests can run without having it installed.
    $INC{'Time/ParseDate.pm'} = __FILE__
      unless eval { require Time::ParseDate };
}

use PINGDOMFETCH::DateHelper;

# Zone, day, its first second, its hours and two epochs of that day to flatten.
# One is early and one is late, because assuming 24 hours breaks the end of the
# day before the clocks change, but the begin of the day afterwards.
my @days = (

    # Clocks go forward at 03:00 and back at 04:00
    [ 'Europe/Sofia', '29.03.2026', '00:00:00', 23, 1774738800, 1774776600 ],
    [ 'Europe/Sofia', '25.10.2026', '00:00:00', 25, 1792879200, 1792924200 ],

    # Clocks don't change, but the next day is in another month and year
    [ 'Europe/Sofia', '31.12.2026', '00:00:00', 24, 1798671600, 1798713000 ],

    # Clocks skip midnight, and go back at 01:00 so that midnight repeats
    [ 'America/Havana', '11.03.2018', '01:00:00', 23, 1520744400, 1520785800 ],
    [ 'America/Havana', '04.11.2018', '00:00:00', 25, 1541305800, 1541352600 ],
);

for (@days) {
    my ( $zone, $day, $first, $hours, @epochs ) = @$_;

    $ENV{TZ} = $zone;
    tzset();

    for my $epoch (@epochs) {
        my $from = PINGDOMFETCH::DateHelper->new( undef, $epoch );
        my $to   = PINGDOMFETCH::DateHelper->new( undef, $epoch );
        my $at   = "$zone at $from";

        $from->flatten('bod');
        $to->flatten('eod');

        is( "$from", "$day $first",   "begin of day, $at" );
        is( "$to",   "$day 23:59:59", "end of day, $at" );
        is( ( $to->time() - $from->time() + 1 ) / 3600,
            $hours, "hours of day, $at" );
    }
}

$ENV{TZ} = 'UTC';
tzset();

# Only 00:00:00 is the begin of a day. The offsets are seconds after midnight of
# 30.03.2026: each part of the time on its own, 12:30:00 and the last second.
for my $offset ( 0, 1, 60, 3600, 45000, 86399 ) {
    my $dh = PINGDOMFETCH::DateHelper->new( undef, 1774828800 + $offset );

    is( !!$dh->is_begin_of_a_day(), $offset == 0, "is begin of a day, $dh" );
}

done_testing();
