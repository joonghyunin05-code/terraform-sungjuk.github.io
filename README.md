# Terraform + Ansible / Azure 성적 관리 · 학생용

2차시에는 ①, 3차시에는 ②~⑥을 수정하고 TODO 주석을 지운다. 체크 및 메모는 자동 저장되지 않는다. worksheet.md에 실제 결과를 기록한다.

## 시작
guide.html에서 버전과 설치 명령을 확인한다. RHEL 9.9 Bash에서 일반 사용자로 프로젝트 최상위에 위치한다. Terraform 1.7 이상 2.0 미만, Azure CLI, Python 3.12, SSH, unzip이 필요하다.
1. bash scripts/prepare.sh 후 source .venv/bin/activate를 실행한다. ansible.mysql 5.2.1 및 ansible-core 2.21.x를 사용한다.
2. 키 준비와 구독 선택 후 ARM_SUBSCRIPTION_ID를 설정한다. terraform.tfvars.example을 terraform.tfvars로 복사하고 공인 IPv4/32와 개인 lab_id를 지정한다. VM 크기와 할당량을 확인한다.
3. bash scripts/local.sh 및 python scripts/check.py를 통과한다. bash scripts/vault.sh로 Vault 파일을 생성한다. 기존 파일은 유지된다.
4. 신규 전용 그룹용 bash launch.sh 또는 교재의 단계별 배포 중 한 경로를 고른다. 유료 Azure 자원이 만들어진다. Azure Run Command 권한이 없으면 교재의 지문 확인 절차를 따른다. 승인 후 지문을 대조한다.
5. ssh -F .run/ssh.conf -N -L 127.0.0.1:8080:127.0.0.1:80 score-web 으로 터널을 유지하고 http://127.0.0.1:8080/ 에 접속한다.
6. 기존 서버 설정 재적용은 ansible-playbook site.yml --ask-vault-pass 로 실행한다. 별도의 -e test_crud=true는 테스트 행을 만들고 지운다.
7. 가상 성적만 사용하고 worksheet.md에 관찰 결과를 작성한다. Vault, 암호, .run, 상태 파일과 계획 파일을 제출하지 않는다.
8. 터널을 종료하고 전용 그룹인지 확인한다. guide.html 8차시에 따라 삭제 계획 검토 및 적용 후 그룹과 상태 양쪽을 확인한다.

## 역할
- common은 VM 초기화 대기, Ubuntu 확인, 공통 패키지를 관리한다.
- mysql은 DB 인증서와 서버 설정, 계정, 스키마를 관리하며 공개 CA를 등록한다.
- web은 등록된 CA와 Vault 값을 사용한다. Apache 구성은 이 실습용 신규 VM 전용이다.
- verify는 PDO 암호군과 버전, HTTP 응답을 검사한다. 선택적으로 CRUD를 수행한다.
