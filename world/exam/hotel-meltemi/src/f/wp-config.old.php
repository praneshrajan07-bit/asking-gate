<?php
// NN 2021: after the disk move
define( 'DB_NAME', 'meltemi_wp2' );
define( 'DB_USER', 'meltemi' );
define( 'DB_PASSWORD', 'thalassa-7-kymata' );
define( 'DB_HOST', 'localhost' );
$table_prefix = 'mlt5_';
foreach ( array( 'AUTH_KEY', 'SECURE_AUTH_KEY', 'LOGGED_IN_KEY', 'NONCE_KEY', 'AUTH_SALT', 'SECURE_AUTH_SALT', 'LOGGED_IN_SALT', 'NONCE_SALT' ) as $i => $k ) {
	define( $k, 'q8#v2-naxos-' . $i . '-Zr0uTk7!pLw3xYb9' );
}
