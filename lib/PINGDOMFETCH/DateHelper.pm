package PINGDOMFETCH::DateHelper;

use strict;
use warnings;

use Date::Format;
use Time::Local qw(timelocal_nocheck);
use Time::ParseDate;

use PINGDOMFETCH::Config;
use PINGDOMFETCH::Display;
use PINGDOMFETCH::Utils;

our @ISA = ('PINGDOMFETCH::Display');

use overload '""' => sub {
    my ($self) = @_;
    $self->full_str();
};

sub new ($;$) {
    my ( $class, $config, $time ) = @_;

    my $self = bless { config => $config }, $class;

    $self->time($time);

    return $self;
}

sub time {
    my ( $self, $time ) = @_;

    my $config = $self->{config};

    $time = $self->{time} if not defined $time or $time eq '';

    if ( not defined $time or $time eq '' ) {
        $time //= time();
        return $self->{time} = $time;

    }
    elsif ( $time !~ /^\d+$/ ) {
        my $parsed = parsedate($time);
        $self->error("Can't parse time '$time'") unless defined $parsed;
        $time = $parsed;
    }

    return $self->{time} = $time;
}

sub flatten {
    my ( $self, $flatten ) = @_;

    if ( $flatten eq 'bod' ) {
        return $self->begin_of_day();
    }
    elsif ( $flatten eq 'eod' ) {
        return $self->end_of_day();
    }
    elsif ( $flatten eq 'boh' ) {
        return $self->begin_of_hour();
    }
    elsif ( $flatten eq 'eoh' ) {
        return $self->end_of_hour();
    }
    else {
        $self->error("Can't parse flatten method '$flatten'");
    }
}

sub localtime {
    my ( $self, $time ) = @_;

    return localtime( $self->time($time) );
}

sub prev_day {
    my ( $self, $time ) = @_;

    return $self->time( $self->time($time) - 86400 );
}

sub next_day {
    my ( $self, $time ) = @_;

    return $self->time( $self->time($time) + 86400 );
}

# Convert the calendar date back to an epoch rather than subtracting the wall
# clock time, which is not the elapsed time once the clocks have changed on that
# day. If the change skips midnight then this is the first second after it, and
# if the change repeats midnight then it is the earlier one.
sub begin_of_day {
    my ( $self, $time ) = @_;

    my ( $mday, $mon, $year ) = ( $self->localtime($time) )[ 3 .. 5 ];

    return $self->time(
        timelocal_nocheck( 0, 0, 0, $mday, $mon, $year + 1900 ) );
}

# The last second before the next day begins, because a day has 23 or 25 hours
# when the clocks change. The nocheck variant is required for the last day of a
# month, where $mday + 1 has to carry over into the next month.
sub end_of_day {
    my ( $self, $time ) = @_;

    my ( $mday, $mon, $year ) = ( $self->localtime($time) )[ 3 .. 5 ];

    return $self->time(
        timelocal_nocheck( 0, 0, 0, $mday + 1, $mon, $year + 1900 ) - 1 );
}

sub begin_of_hour {
    my ( $self, $time ) = @_;

    my @localtime = $self->localtime($time);
    my ( $sec, $min, $hour, @rest ) = @localtime;

    return $self->time( $self->time() - $sec - 60 * $min );
}

sub end_of_hour {
    my ( $self, $time ) = @_;

    return $self->time( $self->begin_of_hour() + 59 * ( 1 + 60 ) );
}

sub is_a_day {
    my ($self) = @_;

    return $self->time() == 86400;
}

# True only at 00:00:00. This needs && because return binds tighter than the low
# precedence 'and', which would return the comparison of the seconds alone.
sub is_begin_of_a_day {
    my ($self) = @_;

    my @localtime = $self->localtime( $self->time() );
    my ( $sec, $min, $hour, @rest ) = @localtime;

    return $sec == 0 && $min == 0 && $hour == 0;
}

sub is_in_future {
    my ($self) = @_;

    my $dh = PINGDOMFETCH::DateHelper->new( $self->{config} );

    return $self->time() > $dh->time() ? 1 : 0;
}

sub days_until {
    my ( $self, $dh ) = @_;

    return ( $dh->time() - $self->time() ) / 86400;
}

sub day_str {
    my ( $self, $time ) = @_;

    my @localtime = $self->localtime($time);

    #return strftime( "%D", @localtime );
    return strftime( "%d.%m.%Y", @localtime );
}

sub full_str {
    my ( $self, $time ) = @_;

    my @localtime = $self->localtime($time);

    #return strftime( "%c", @localtime );
    return strftime( "%d.%m.%Y %H:%M:%S", @localtime );
}

sub print {
    my ( $self, $time ) = @_;

    $self->time($time);

    say $self->full_str();

    return undef;
}

1;
