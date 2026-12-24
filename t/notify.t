#!/usr/bin/perl

# The subject of a notification has a single date only if the report is about
# that calendar day. Any other interval needs both ends, even if it has 24 hours.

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

use PINGDOMFETCH::Config;
use PINGDOMFETCH::DateHelper;
use PINGDOMFETCH::Notify;

$ENV{TZ} = 'UTC';
tzset();

# The version is read from a file, which exists only after building the package.
{
    no warnings 'redefine';
    *PINGDOMFETCH::Notify::get_version_full = sub () { '' };
}

# Uses --notify-dummy, which prints the mail, so that the tests never send one.
# The config is not created with new, as this reads the config files of the user.
sub subject {
    my ( $from, $to ) = @_;

    my $config = bless {
        'arg.notify-dummy'          => 1,
        'notify.email.sender'       => 'pingdomfetch@example.org',
        'warning.if.avail.is.less'  => 99,
        'critical.if.avail.is.less' => 98,
        'dh_from' => PINGDOMFETCH::DateHelper->new( undef, $from ),
        'dh_to'   => PINGDOMFETCH::DateHelper->new( undef, $to ),
      },
      'PINGDOMFETCH::Config';

    my $notify = PINGDOMFETCH::Notify->new( config => $config );
    $notify->message_push("A result\n");

    open my $fh, '>', \my $mail or die "Can't capture the mail: $!";
    my $stdout = select $fh;
    $notify->notification_send_to();
    select $stdout;

    return $mail =~ /^ *Availability stats for (.*)$/m ? $1 : $mail;
}

# 30.03.2026 00:00:00
my $midnight = 1774828800;
my $day      = 86400;

is( subject( $midnight, $midnight + $day ),
    '30.03.2026', 'calendar day has a single date' );

is(
    subject( $midnight + 45000, $midnight + 45000 + $day ),
    "'30.03.2026 12:30:00' - '31.03.2026 12:30:00'",
    '24 hours from noon to noon have both ends'
);

is(
    subject( $midnight, $midnight + 2 * $day ),
    "'30.03.2026 00:00:00' - '01.04.2026 00:00:00'",
    'two calendar days have both ends'
);

done_testing();
