# Mugshot SwiftUI Preview

새 체크아웃에서는 저장소 루트에서 한 번 실행합니다. Sparkle과 번역 파일을 준비하며 모델이나 설치 패키지는 필요하지 않습니다.

```sh
bash scripts/prepare-previews.sh
open MugshotCanvas.xcodeproj
```

1. **MugshotCanvas → My Mac**을 선택하고 `Previews/Canvas.swift`를 엽니다.
2. **Editor → Canvas**에서 **Resume**을 누릅니다. Live 모드에서 상단 메뉴로 설정 페이지, 등록 여부, 다크 모드를 바꿉니다. ⌘R로 같은 갤러리를 별도 창에서 볼 수 있습니다.
3. 수정할 `menubar/*.swift`를 열면 해당 파일의 `#Preview`를 바로 선택할 수 있습니다. 예를 들어 `Onboarding.swift`에서 스캔 중과 실패를, `AuthHistoryView.swift`에서 빈 목록과 최근 기록을 비교하세요.

공통 데이터는 `Canvas.swift`의 `Samples`에 있습니다. 비공개 상태가 필요한 예시는 해당 View 파일 하단에 있습니다. 새 Swift 파일을 추가할 때는 **Target Membership**에 **MugshotCanvas**를 포함하세요. 번역을 수정하면 준비 스크립트를 다시 실행하세요.

미리보기는 별도 샌드박스와 `MUGSHOT_CANVAS` 컴파일 조건을 사용합니다. 화면 안의 실제 작업 버튼은 마우스 입력을 받지 않습니다. 인증·설치 동작 검증에는 사용하지 마세요.
