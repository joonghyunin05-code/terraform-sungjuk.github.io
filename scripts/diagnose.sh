#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ssh -F .run/ssh.conf score-db 'sudo systemctl is-active mysql && sudo mysql' <<'SQL'
SELECT @@bind_address,@@require_secure_transport;
SHOW GRANTS FOR 'scoreapp'@'10.42.1.10';
SELECT COUNT(*) AS row_count FROM sungjuk.score;
SQL
ssh -F .run/ssh.conf score-web 'sudo apache2ctl configtest && sudo -u www-data php' <<'PHP'
<?php
require '/etc/score8/connect.php';
echo $tls.PHP_EOL;
echo $pdo->query("SHOW SESSION STATUS LIKE 'Ssl_version'")->fetchColumn(1).PHP_EOL;
PHP
