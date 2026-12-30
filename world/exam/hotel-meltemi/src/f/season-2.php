<?php
/*
Plugin Name: Meltemi season
Description: high and low season prices from the office list
Version: 1.3
*/
// the office saves the list from the spreadsheet program: ; between columns, windows-1253
function meltemi_season_rows() {
	static $rows = null;
	if ( $rows !== null ) { return $rows; }
	$rows = array();
	$f = getenv( 'MELTEMI_EPOXES' ) ?: ( isset( $_SERVER['MELTEMI_EPOXES'] ) ? $_SERVER['MELTEMI_EPOXES'] : '' );
	if ( ! $f || ! is_readable( $f ) ) { return $rows; }
	foreach ( file( $f ) as $i => $l ) {
		$c = explode( ';', trim( iconv( 'WINDOWS-1253', 'UTF-8', $l ) ) );
		if ( $i > 0 && count( $c ) >= 4 ) { $rows[] = $c; }
	}
	return $rows;
}
add_filter( 'meltemi_epoxi', function ( $x, $day ) {
	foreach ( meltemi_season_rows() as $r ) {
		if ( $day >= $r[1] && $day <= $r[2] ) { $x = (float) str_replace( ',', '.', $r[3] ); }
	}
	return $x;
}, 10, 2 );
add_action( 'wp_footer', function () {
	$t = date( 'Y-m-d' ); $n = '';
	foreach ( meltemi_season_rows() as $r ) { if ( $t >= $r[1] && $t <= $r[2] ) { $n = $r[0]; } }
	echo '<!-- season: ' . esc_html( $n ) . ' -->';
} );
// KP 12/2026: long stay. five nights or more = 12% less, but never over the holidays
add_filter( 'meltemi_synolo', function ( $sum, $nights, $date ) {
	if ( $nights < 5 ) { return $sum; }
	foreach ( meltemi_season_rows() as $r ) {
		if ( isset( $r[4] ) && $r[4] === 'όχι' && $date >= $r[1] && $date <= $r[2] ) { return $sum; }
	}
	return $sum * 0.88;
}, 10, 3 );
