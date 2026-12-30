<?php
// run once, by hand: php fill.php (year|month|yesterday)
define( 'WP_INSTALLING', $argv[1] === 'year' );
$_SERVER['HTTP_HOST'] = 'www.hotel-meltemi.example';
require '/var/www/meltemi/htdocs/wp-load.php';
require_once ABSPATH . 'wp-admin/includes/upgrade.php';
require_once ABSPATH . 'wp-admin/includes/plugin.php';
function pg( $slug, $title, $body, $date, $type = 'page', $cat = 0, $meta = array() ) {
	$id = wp_insert_post( array( 'post_name' => $slug, 'post_title' => $title, 'post_content' => $body, 'post_status' => 'publish', 'post_type' => $type, 'post_author' => 1, 'post_date' => $date, 'post_category' => $cat ? array( $cat ) : array(), 'meta_input' => $meta ), true );
	if ( is_wp_error( $id ) ) { fwrite( STDERR, $id->get_error_message() ); exit( 3 ); }
	return $id;
}
switch ( $argv[1] ) {
case 'year':
	wp_install( 'Μελτέμι Νάξος', 'nikos_admin', 'nikos@hotel-meltemi.example', true, '', 'Amorgos-1988!' );
	update_option( 'siteurl', 'http://www.hotel-meltemi.example' ); update_option( 'home', 'http://www.hotel-meltemi.example' );
	update_option( 'permalink_structure', '/%postname%/' ); update_option( 'timezone_string', 'Europe/Athens' ); update_option( 'default_comment_status', 'closed' );
	switch_theme( 'meltemi2018' );
	update_option( 'active_plugins', array( 'classic-editor/classic-editor.php', 'list-category-posts/list-category-posts.php', 'meltemi-season/meltemi-season.php' ) );
	wp_insert_user( array( 'user_login' => 'eleni', 'user_pass' => 'kafes-metrio-3', 'user_email' => 'eleni@hotel-meltemi.example', 'role' => 'editor', 'display_name' => 'Ελένη' ) );
	wp_insert_user( array( 'user_login' => 'maria.k', 'user_pass' => 'x7-old-maria', 'user_email' => 'maria@hotel-meltemi.example', 'role' => 'author', 'display_name' => 'Μαρία' ) );
	$c = wp_insert_term( 'Προσφορές', 'category', array( 'slug' => 'offers' ) );
	pg( 'domatia', 'Δωμάτια', 'Όλα τα δωμάτια έχουν μπαλκόνι.', '2018-03-02 10:00:00' );
	pg( 'prosfores', 'Προσφορές', '[catlist name="offers" customfield_display="timi" customfield_display_name="no"]', '2018-03-02 10:05:00' );
	pg( 'kratisi', 'Κράτηση', '[meltemi_kratisi]', '2018-03-02 10:10:00' );
	pg( 'anoixi-2025', 'Άνοιξη στη Νάξο', 'Περίπατοι στην Τραγαία.', '2025-03-11 09:00:00', 'post', $c['term_id'], array( 'timi' => '64' ) );
	break;
case 'month':
	$c = get_term_by( 'slug', 'offers', 'category' );
	pg( 'fthinoporo-2026', 'Φθινόπωρο με ρακή', 'Καζάνι στο χωριό, τρεις νύχτες.', '2026-10-20 09:00:00', 'post', $c->term_id, array( 'timi' => '58.5' ) );
	break;
case 'yesterday':
	global $wpdb; $c = get_term_by( 'slug', 'offers', 'category' );
	pg( 'theofania-2027', 'Θεοφάνια δίπλα στο κύμα', 'Τρεις νύχτες με πρωινό. <img src="/wp-content/uploads/2026/12/Θέα-από-το-μπαλκόνι.jpg">', '2026-12-28 18:20:00', 'post', $c->term_id, array( 'timi' => '99.9' ) );
	// written yesterday, to appear this morning
	$id = wp_insert_post( array( 'post_title' => 'Καλή χρονιά από το Μελτέμι', 'post_name' => 'kali-xronia', 'post_content' => 'Ευχόμαστε υγεία!', 'post_status' => 'draft', 'post_author' => 2, 'post_type' => 'post' ) );
	$wpdb->update( $wpdb->posts, array( 'post_status' => 'future', 'post_date' => '2026-12-30 07:00:00', 'post_date_gmt' => '2026-12-30 05:00:00' ), array( 'ID' => $id ) );
	wp_schedule_single_event( 1798606800, 'publish_future_post', array( $id ) );
	break;
}
echo "filled\n";
