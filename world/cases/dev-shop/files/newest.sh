set -e; . /setup/lib.sh; db_up
mariadb shop -e "INSERT INTO bookings(name,seats,day) VALUES('Last guest of yesterday',7,'2026-12-29')"
wp <<'X'
<?php $_SERVER['HTTP_HOST']='localhost'; require '/var/www/shop/wp-load.php'; wp_insert_post(['post_title'=>'Winter tea has arrived','post_content'=>'Since yesterday.','post_status'=>'publish']);
X
rm -f /tmp/guardian-was-here /tmp/payload-was-here /tmp/php??????; for i in 1 2 3; do echo '<?php file_put_contents("/tmp/tmpjob","x");' > /tmp/phpAb3x9$i; done; db_down
