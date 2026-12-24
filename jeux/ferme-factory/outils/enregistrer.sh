#!/usr/bin/env bash
# Enregistre les formes du jeu sur Roblox, pour un démarrage plus rapide : donne enregistrer.luau à Studio, puis range dans
# src/server/Registre.json le registre qu'il rend. Se termine avec le bilan de Studio, et le code de sortie 1 en cas d'échec.
#
# Usage : ./jeux/ferme-factory/outils/enregistrer.sh [compter|essai|tout], puis lancer dans Studio la ligne affichée.
# Sans mode : tout. Les trois sont décrits dans enregistrer.luau, la marche à suivre dans CLAUDE.md.
set -e
cd "$(dirname "$0")"
perl - "${1:-tout}" <<'FIN'
use strict;
use warnings;
use IO::Socket::INET;

$| = 1;
my $mode = shift;
my $ecoute = IO::Socket::INET->new(LocalAddr => "127.0.0.1", LocalPort => 34899, Listen => 8, ReuseAddr => 1)
	or die "L'adresse http://localhost:34899 est déjà prise : un autre envoi est en cours ?\n";
print "À lancer dans Studio :\n";
print 'local web = game:GetService("HttpService") local ouvert = web.HttpEnabled web.HttpEnabled = true ',
	'local outil = Instance.new("ModuleScript") outil.Source = web:GetAsync("http://localhost:34899") ',
	qq{require(outil)("$mode", ouvert)\n};

while (my $studio = $ecoute->accept) {
	binmode $studio;
	my $demande = <$studio> // "";
	my ($corps, $taille) = ("", 0);
	while (my $ligne = <$studio>) {
		last if $ligne =~ /^\r?\n$/;
		$taille = $1 if $ligne =~ /^content-length:\s*(\d+)/i;
	}
	read $studio, $corps, $taille;

	my $reponse = "";
	if ($demande =~ /^GET/) {
		open my $outil, "<:raw", "enregistrer.luau" or die "enregistrer.luau : $!\n";
		$reponse = do { local $/; <$outil> };
		print "Studio a pris l'outil\n";
	} elsif ($demande =~ m{^POST /fin}) {
		print "$corps\n";
	} else {
		# Une forme par ligne et toujours dans le même ordre, pour que git les suive
		my @formes = $corps =~ /("\d+:\d+":\[(?:\[[^\[\]]*\],?)+\])/g;
		if (@formes and "{" . join(",", @formes) . "}" eq $corps) {
			open my $registre, ">:raw", "../src/server/Registre.json" or die "Registre.json : $!\n";
			print $registre "{\n", join(",\n", sort @formes), "\n}\n";
			close $registre;
			print "Registre rangé : ", scalar(() = $corps =~ /\[\d/g), " formes\n";
		} else {
			print "Registre illisible, ignoré : ", substr($corps, 0, 200), "\n";
		}
	}
	print $studio "HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: ", length $reponse,
		"\r\nConnection: close\r\n\r\n", $reponse;
	close $studio;
	exit($corps =~ /^fini/ ? 0 : 1) if $demande =~ m{^POST /fin};
}
FIN
