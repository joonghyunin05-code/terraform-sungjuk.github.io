<?php
declare(strict_types=1);
ini_set('display_errors','0');
session_start(['cookie_httponly'=>true,'cookie_samesite'=>'Strict','use_strict_mode'=>true]);
header('Content-Type: text/html; charset=utf-8');
header("Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'");
header('Cache-Control: no-store');
function h($x){ return htmlspecialchars((string)$x, ENT_QUOTES | ENT_SUBSTITUTE,'UTF-8'); }
function stop_request($n,$msg){ http_response_code($n); exit($msg); }
function grade($s){
    if (!is_string($s) || !preg_match('/^(?:[0-9]|[1-9][0-9]|100)$/D',$s))
        stop_request(422,'점수는 0~100 사이 정수로 입력하세요.');
    return (int)$s;
}
$token = $_SESSION['token'] ??= bin2hex(random_bytes(32));
try {
    require '/etc/score8/connect.php';
    if ($_SERVER['REQUEST_METHOD']==='POST'){
        if (!is_string($_POST['csrf']??null) || !hash_equals($token,$_POST['csrf'])) stop_request(403,'요청을 다시 확인하세요.');
        $op=$_POST['op']??'';
        $no=$_POST['student_no']??'';
        if (!is_string($no) || !preg_match('/^[A-Z0-9]{1,12}$/D',$no)) stop_request(422,'학번 형식을 확인하세요.');
        if ($op==='delete'){
            $pdo->prepare('DELETE FROM score WHERE student_no=?')->execute([$no]);
        } elseif (in_array($op,['insert','update'],true)){
            $name=is_string($_POST['name']??null)?trim($_POST['name']):'';
            if (!preg_match('/^.{1,40}$/uD',$name)) stop_request(422,'이름은 1~40자입니다.');
            $values=[$name,grade($_POST['kor']??null),grade($_POST['eng']??null),grade($_POST['math']??null),$no];
            $sql=$op==='insert'?'INSERT INTO score(name,kor,eng,math,student_no) VALUES(?,?,?,?,?)':
                'UPDATE score SET name=?,kor=?,eng=?,math=? WHERE student_no=?';
            $pdo->prepare($sql)->execute($values);
        } else stop_request(400,'잘못된 작업입니다.');
        header('Location: /',true,303); exit;
    }
    $rows=$pdo->query('SELECT * FROM score ORDER BY student_no')->fetchAll(PDO::FETCH_ASSOC);
    $edit=null;
    foreach($rows as $r) if ($r['student_no']===($_GET['edit']??null)) $edit=$r;
} catch(Throwable $e){
    if ($e instanceof PDOException && ($e->errorInfo[1]??0)===1062) stop_request(409,'이미 등록한 학번입니다.');
    error_log('score8 error '.get_class($e).' '.$e->getCode());
    stop_request(503,'서비스 연결을 확인하세요.');
}
?>
<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>성적 관리 실습</title><style>
body{font:16px/1.6 sans-serif;background:#eff4f7;color:#173249;margin:5vw auto;max-width:1050px;padding:12px}
section{padding:22px;background:white;border-radius:15px;overflow:auto;margin:18px 0}
small,a{color:#006e70}input,button{padding:10px;border:1px solid #bed1da;border-radius:6px;font-size:15px}
label{display:inline-grid;margin:4px}input{width:9em}input[type=number]{width:5em}button{background:#006e70;color:white;cursor:pointer}
table{border-collapse:collapse;width:100%;white-space:nowrap}td,th{padding:10px;border-bottom:1px solid #dae5ea;text-align:center}
td form{display:inline}td button{background:white;color:#a12d38}h1{margin:0}
</style>
<small>AZURE / SCORE LAB　 ·　 MySQL TLS <?=h($tls)?></small><h1>성적 관리</h1>
교육용 가상 데이터만 입력하세요.
<section><form method="post" action="/">
<input type="hidden" name="csrf" value="<?=h($token)?>">
<label>학번<input name="student_no" pattern="[A-Z0-9]{1,12}" required value="<?=h($edit['student_no']??'')?>" <?=$edit?'readonly':''?>></label>
<label>이름<input name="name" maxlength="40" required value="<?=h($edit['name']??'')?>"></label>
<?php foreach(['kor'=>'국어','eng'=>'영어','math'=>'수학'] as $k=>$v): ?>
<label><?=$v?><input name="<?=$k?>" type="number" min="0" max="100" required value="<?=h($edit[$k]??'')?>"></label>
<?php endforeach ?>
<button name="op" value="<?=$edit?'update':'insert'?>"><?=$edit?'수정 저장':'등록'?></button> <a href="/">초기화</a></form></section>
<section><b>수강생 <?=count($rows)?>명</b><table><tr><th>학번</th><th>이름</th><th>국어</th><th>영어</th><th>수학</th><th>총점</th><th>평균</th><th>작업</th></tr>
<?php foreach($rows as $r): ?><tr><?php foreach(['student_no','name','kor','eng','math','total','avg_score'] as $k): ?><td><?=h($r[$k])?></td><?php endforeach ?>
<td><a href="/?edit=<?=h($r['student_no'])?>">수정</a>
<form method="post" action="/"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="student_no" value="<?=h($r['student_no'])?>"><button name="op" value="delete">삭제</button></form></td></tr>
<?php endforeach ?></table></section></html>
