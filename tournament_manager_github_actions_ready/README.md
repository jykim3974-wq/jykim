# Tournament Manager Flutter

정식 대회운영 앱 Flutter 버전입니다.

## 포함 기능
- 사진처럼 가로/세로 점수판 UI
- 터치 입력 최적화
- 자동 순위
- 날짜 선택 달력
- 경기번호 자동 생성
- 경기 시작/종료시간
- 종목 선택
- 심판 이름
- 우승/준우승 자동 표시
- PDF 출력: 한글 폰트 포함
- Excel 저장
- CSV 저장
- 경기 이력 데이터베이스
- 검색 기능
- Android APK 빌드
- Windows EXE 빌드

## 한글 PDF 폰트
`assets/fonts/NanumGothic-Regular.ttf` 파일을 넣어야 PDF 한글이 정상 출력됩니다.

## Android APK 만들기
```bash
flutter pub get
flutter build apk --release
```
완성 파일:
`build/app/outputs/flutter-apk/app-release.apk`

## Windows EXE 만들기
```bash
flutter config --enable-windows-desktop
flutter build windows --release
```
완성 폴더:
`build/windows/x64/runner/Release`

## GitHub Actions 자동 빌드
이 프로젝트를 GitHub에 올리면 `.github/workflows/build.yml`이 자동으로 APK와 Windows EXE를 만듭니다.