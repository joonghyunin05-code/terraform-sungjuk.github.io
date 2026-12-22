<?php
$pdo = new PDO('mysql:host=db.score.test;dbname=sungjuk;charset=utf8mb4',
    'scoreapp', trim(file_get_contents('/etc/score8/db.pass')), [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_EMULATE_PREPARES => false,
    PDO::MYSQL_ATTR_SSL_CA => '/etc/score8/ca.pem',
    PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT => true
]);
$tls = $pdo->query("SHOW SESSION STATUS LIKE 'Ssl_cipher'")->fetchColumn(1);
if (!$tls) throw new RuntimeException('TLS required');
