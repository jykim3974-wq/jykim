# Tournament Manager - GitHub Actions Ready

이 패키지는 GitHub에 업로드하면 자동으로 아래 파일을 생성합니다.

- `TournamentManager_Setup.exe`
- `TournamentManager.apk`

## 사용 순서

1. 이 ZIP 압축 해제
2. GitHub 새 저장소 생성
3. 압축 해제한 전체 파일 업로드
4. `assets/fonts/NanumGothic-Regular.ttf` 파일 추가
5. GitHub 저장소의 `Actions` 탭 이동
6. `Build Setup EXE and APK` 선택
7. `Run workflow` 클릭
8. 빌드 완료 후 `Artifacts`에서 다운로드

## 생성 결과

- Android: `TournamentManager.apk`
- Windows: `TournamentManager_Setup.exe`

## 포함 기능

- 사진식 가로/세로 점수판
- 터치 입력 최적화
- 자동 순위
- 날짜 선택 달력
- 경기번호 자동 생성
- 경기 시작/종료시간
- 종목 선택
- 심판 이름
- 우승/준우승 자동 표시
- PDF 출력
- Excel 저장
- CSV 저장
- SQLite 경기 이력
- 검색 기능