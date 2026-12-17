use strict;
use warnings;
use utf8;

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';
$| = 1;

sub parse_number {
    my ($text) = @_;

    $text =~ s/^\s+//;
    $text =~ s/\s+$//;
    $text =~ s/^0+//;

    if ($text !~ /\A[1-9][0-9]{0,14}\z/) {
        return undef;
    }

    return 0 + $text;
}

sub read_invoice_counts {
    my ($path) = @_;
    open my $file, '<', $path or die "не удалось открыть $path: $!\n";

    my %counts;
    my $line_number = 0;
    while (my $line = <$file>) {
        $line_number++;
        if ($line =~ /^\s*$/) {
            next;
        }

        my $number = parse_number($line);
        if (!defined $number) {
            die "неверный номер накладной в строке $line_number\n";
        }

        $counts{$number}++;
    }

    close $file or die "не удалось закрыть $path: $!\n";
    return %counts;
}

sub ask_number {
    my ($prompt) = @_;
    print $prompt;

    my $line = <STDIN>;
    if (!defined $line) {
        die "ввод номера прерван\n";
    }

    my $number = parse_number($line);
    if (!defined $number) {
        die "введите положительный целый номер длиной до 15 цифр\n";
    }
    return $number;
}

sub write_number_list {
    my ($file, $heading, @numbers) = @_;
    print {$file} "$heading\n" or die "не удалось записать отчёт: $!\n";

    if (!@numbers) {
        print {$file} "нет\n" or die "не удалось записать отчёт: $!\n";
        return;
    }

    for my $number (@numbers) {
        print {$file} "$number\n" or die "не удалось записать отчёт: $!\n";
    }
}

my %counts = read_invoice_counts('invoices.txt');
my $first_number = ask_number('ожидаемый первый номер: ');
my $last_number = ask_number('ожидаемый последний номер: ');

if ($first_number > $last_number) {
    die "первый номер не может быть больше последнего\n";
}

my @missing;
for my $number ($first_number .. $last_number) {
    if (!exists $counts{$number}) {
        push @missing, $number;
    }
}

my @duplicates;
for my $number (sort { $a <=> $b } keys %counts) {
    if ($counts{$number} > 1) {
        push @duplicates, $number;
    }
}

my $report_path = 'report.txt';
open my $report, '>:encoding(UTF-8)', $report_path
    or die "не удалось открыть $report_path: $!\n";

write_number_list($report, 'пропущенные номера:', @missing);
print {$report} "\n" or die "не удалось записать отчёт: $!\n";
write_number_list($report, 'повторяющиеся номера:', @duplicates);
close $report or die "не удалось сохранить $report_path: $!\n";

my $missing_count = scalar @missing;
print "количество пропусков: $missing_count\n";
print "отчёт сохранён в $report_path\n";
