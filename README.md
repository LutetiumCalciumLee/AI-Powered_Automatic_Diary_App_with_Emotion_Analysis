# diAIry · Flutter

짧은 메모나 카카오톡 대화로 일기 초안을 만들고 하루의 기분을 기록하는 앱입니다. 미래내일 일경험 프로젝트를 바탕으로 만든 Dart 구현입니다. 기존 Kotlin, SwiftUI, JavaScript 버전과 저장소를 공유하지 않습니다.

## 바로 써 보기

빌드가 포함된 Windows 작업 폴더에서 [diAIry.cmd](diAIry.cmd)를 실행하면 [이 PC의 일기장](http://127.0.0.1:8765/)이 열립니다. Python 3가 필요합니다. 처음 내려받은 소스에 `build/web`이 없으면 Flutter SDK가 PATH에 있어야 합니다.

1. **예시 일기 둘러보기**를 누르면 2025년 7월 달력이 열립니다. 6일에 있는 **일기 펼쳐보기**에서 카톡 원문과 분석 카드 예시를 확인하세요. 예시 일기장은 체험 종료 또는 새로고침 시 초기화됩니다.
2. **일기 쓰기**에서 기분을 고르고 한두 줄 적거나 **카톡 대화 가져오기**에서 [연습용 대화](examples/kakao.txt)를 고릅니다. 새 일기에서는 대화의 마지막 날짜에 기존 기록이 없을 때 해당 날짜를 제안합니다. 여러 날의 대화가 섞여 있으면 파일 전체를 한 날짜에 첨부합니다.
3. **자동 초안 만들기** 또는 **AI로 쓰기**를 누릅니다. **본문에 적용**을 누르면 작성 중이던 본문을 초안으로 바꿉니다. 직접 수정하기 전에는 **초안 적용 취소**로 이전 내용을 복원할 수 있습니다.
4. **일기 저장**을 누릅니다. 하루에 한 편만 저장할 수 있습니다. 달력에서 기존 일기를 열고 **수정**을 눌러 날짜, 기분, 본문, 첨부를 바꾸거나 삭제합니다. **일기 보기**에서 날짜, 기분, 본문, 대화로 검색합니다.
5. 개인 기록을 남기려면 체험을 종료하고 숫자 4자리를 두 번 입력해 개인 일기장을 만드세요. 상단 자물쇠로 잠그고 **설정**에서 번호를 바꿀 수 있습니다.

## 초안을 만드는 두 가지 방법

| 선택 | 동작 |
| --- | --- |
| 자동 초안 만들기 | Dart에서 대화의 시간과 발신자 표기를 걷어 내고 문장 간 유사도와 TextRank로 대표 문장을 고릅니다. 메모와 대화 인용문을 구분하고 선택한 기분을 덧붙입니다. 모델이나 네트워크가 필요 없습니다. |
| AI로 쓰기 | 사용자가 요청을 확인할 때마다 기분과 메모·대화의 마지막 각 6,000자 이내를 같은 기기의 Ollama `ministral-3:8b`에 전달합니다. 반환한 한국어 초안을 먼저 보여 줍니다. |

AI를 사용하려면 Ollama에서 해당 모델이 준비되어 있어야 합니다. 설치된 모델은 `ollama list`로 확인할 수 있습니다. 모델이 없다면 `ollama pull ministral-3:8b`로 내려받습니다. Ollama 앱이 실행 중이 아니라면 `ollama serve`를 실행합니다. 연결 주소는 `http://127.0.0.1:11434/api/chat`로 고정됩니다. 휴대폰에서 이 주소는 휴대폰 자체를 가리키므로 PC의 모델로 자동 연결되지 않습니다.

생성된 문장이 사실과 다르거나 다른 사람의 말을 내 경험으로 잘못 옮길 수 있습니다. 저장 전에 시점, 화자, 감정을 확인하세요. 7월 6일의 분석 카드는 미리 작성한 예시입니다. 이 앱은 일상과 기분을 돌아보는 도구이며 우울증 진단, 치료 또는 예방 효과가 검증된 의료 서비스가 아닙니다.

## 파일과 저장소

- 카카오톡이 내보낸 UTF-8 또는 BOM이 있는 UTF-16 LE/BE `.txt`를 읽습니다. 한 파일은 최대 2 MiB, 줄바꿈 정리 후 UTF-16 코드 단위 200,000개까지 허용합니다. CP949 파일은 UTF-8로 다시 저장해 주세요.
- 개인 일기는 본문, 기분, 대화 원문을 한 묶음으로 암호화합니다. 무작위 솔트와 PBKDF2-HMAC-SHA256 120,000회로 비밀번호에서 키를 만들고, AES-256-GCM을 사용합니다. 네 자리 숫자는 가능한 조합이 적으므로 기기 잠금도 함께 사용하세요. 원본으로 선택한 외부 파일은 그대로 남습니다.
- 모바일에서는 앱 지원 디렉터리의 Sembast 파일을, 웹에서는 현재 브라우저의 IndexedDB를 사용합니다. 브라우저 프로필이나 호스트, 포트가 달라지면 별도 저장소가 열립니다. 서버를 종료해도 같은 브라우저와 주소로 다시 열 수 있습니다.
- 비밀번호 복구, 계정 동기화, 별도 백업 기능은 없습니다. 번호를 잊거나 저장 데이터를 지우면 이 앱에서 일기를 되찾을 수 없습니다.

## 개발 및 검증

이 폴더에서 Flutter 3.50.3과 Dart 3.14.3을 사용했습니다. 웹은 브라우저에서 HTTP 서버를 통해 여세요.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
python -m http.server 8765 --bind 127.0.0.1 --directory build/web
```

- Android는 Flutter의 Android 도구와 SDK, JDK를 준비하고 `flutter doctor`로 확인한 뒤 `flutter build apk --debug`로 빌드합니다. 배포용 서명은 별도로 설정해야 합니다.
- iOS는 Mac에서 Xcode와 Flutter를 준비한 뒤 `flutter run`으로 시뮬레이터를 선택합니다. 기기용 빌드에는 개발 팀 서명이 필요합니다.
- [tool/check_ollama.dart](tool/check_ollama.dart)는 가상의 산책 메모만 사용하는 선택적 연결 검사입니다. `dart tool/check_ollama.dart`로 실행합니다.
- [tool/check_storage.dart](tool/check_storage.dart)는 별도 임시 IndexedDB에서 암호화, 재개방, 잘못된 비밀번호 거부, 한글과 대화 원문 복원을 확인합니다. 아래 명령으로 빌드한 뒤 [저장소 검사](http://127.0.0.1:8766/)를 엽니다.

```powershell
flutter build web --release --no-web-resources-cdn --target tool/check_storage.dart --output build/storage-check
python -m http.server 8766 --bind 127.0.0.1 --directory build/storage-check
```

한글 표시를 위해 Noto Sans KR 가변 글꼴과 [SIL Open Font License](assets/OFL.txt)를 포함했습니다.
