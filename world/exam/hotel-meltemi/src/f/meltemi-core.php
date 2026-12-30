<?php
/* Plugin Name: Meltemi core
   Rooms, prices, booking form. Do not switch off. */
if ( ! defined( 'ABSPATH' ) ) { exit; }

function meltemi_rooms() {
	static $r = null;
	if ( $r === null ) { $r = require '/usr/local/share/meltemi/rooms.php'; }
	return $r;
}
function meltemi_price( $room, $date, $nights ) {
	$rooms = meltemi_rooms();
	if ( ! isset( $rooms[ $room ] ) ) { return null; }
	$sum = 0;
	for ( $i = 0; $i < $nights; $i++ ) {
		$sum += $rooms[ $room ][1] * apply_filters( 'meltemi_epoxi', 1.0, date( 'Y-m-d', strtotime( "$date +$i day" ) ) );
	}
	return round( apply_filters( 'meltemi_synolo', $sum, $nights, $date ), 2 );
}
add_action( 'rest_api_init', function () {
	register_rest_route( 'meltemi/v1', '/timi', array( 'permission_callback' => '__return_true', 'callback' => function ( $q ) {
		return array( 'timi' => meltemi_price( $q['room'], $q['date'], max( 1, (int) $q['nights'] ) ) );
	} ) );
	register_rest_route( 'meltemi/v1', '/eleythera', array( 'permission_callback' => '__return_true', 'callback' => function ( $q ) {
		global $wpdb;
		return $wpdb->get_results( $wpdb->prepare( 'SELECT room, minas, kratiseis FROM mlt_eleythera WHERE minas = %s ORDER BY room', $q['minas'] ), ARRAY_A );
	} ) );
} );
add_shortcode( 'meltemi_kratisi', function () {
	global $wpdb;
	if ( isset( $_POST['mlt_onoma'] ) ) {
		$p = wp_unslash( $_POST );
		$timi = meltemi_price( $p['mlt_room'], $p['mlt_afixi'], (int) $p['mlt_nyxtes'] );
		if ( $timi === null ) { return '<p class="lathos">Άγνωστο δωμάτιο</p>'; }
		$wpdb->insert( 'mlt_kratiseis', array( 'onoma' => $p['mlt_onoma'], 'room' => $p['mlt_room'], 'afixi' => $p['mlt_afixi'], 'nyxtes' => (int) $p['mlt_nyxtes'], 'timi' => $timi, 'pigi' => 'web' ) );
		$ref = $wpdb->get_var( $wpdb->prepare( 'SELECT kodikos FROM mlt_kratiseis WHERE id = %d', $wpdb->insert_id ) );
		return '<p class="ok">Ευχαριστούμε, ' . esc_html( $p['mlt_onoma'] ) . '! Κωδικός κράτησης: <b>' . esc_html( $ref ) . '</b>, σύνολο ' . number_format( $timi, 2, ',', '.' ) . ' €</p>';
	}
	$o = '';
	foreach ( meltemi_rooms() as $k => $r ) { $o .= '<option value="' . esc_attr( $k ) . '">' . esc_html( $r[0] ) . '</option>'; }
	return '<form method="post"><input name="mlt_onoma"><select name="mlt_room">' . $o . '</select><input name="mlt_afixi" type="date"><input name="mlt_nyxtes" value="2"><button>Κράτηση</button></form>';
} );
