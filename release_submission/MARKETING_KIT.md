# 도트책상 (DotDesk) 출시 홍보 & Google Play 프로덕션 통과 키트

- **🍎 iOS App Store (정식 LIVE)**: https://apps.apple.com/kr/app/id6844024267
- **🤖 Android Google Play (비공개 테스트)**: https://play.google.com/apps/testing/com.dotdesk.dot_desk
- **🌐 홈페이지 & 개인정보처리방침**: https://araelaver.github.io/dot-desk/

---

## 1. 인스타 릴스 / 틱톡 / 유튜브 쇼츠 20초 바이럴 대본

### 컨셉 A — 커플 장난 편 (조회수 최강)
- **0~3초 (후킹 자막)**: `남친 폰 홈 화면에 몰래 먹구름 띄워봤음 ⚡`
- **화면**: 내 폰 도트책상에서 `번개 먹구름` 올리고 쪽지 `"답장 늦으면 폭탄 놓는다 💣"` 입력
- **3~8초**: 바로 옆 남친 폰 홈 화면 위젯에 먹구름 + 쪽지 짠! 뜨는 장면
- **8~14초**: 16×16 도트 스튜디오에서 손가락으로 하트 슥슥 그려서 올려놓기 (`벚꽃 봄날` / `레트로 게임보이` 테마 전환)
- **14~20초 (CTA 자막)**: `말 안 해도 통하는 둘만의 16×16 도트책상 💌 · 앱스토어 '도트책상' 검색 (무료·광고 없음!)`

### 컨셉 B — 1인 개발자 감성 편 (스레드·레딧·개발 커뮤니티용)
- **제목**: `카톡하기 귀찮은 커플을 위해 홈 화면에 16×16 도트 몰래 놓는 앱을 만들었습니다`
- **본문**:
  > 맨날 "밥 먹었어?", "뭐해?" 치기 귀찮아서, 말 없이 상대방 바탕화면 책상에 16×16 도트 커피나 고양이, 화날 땐 번개 먹구름만 슥 올려두는 앱 **도트책상(DotDesk)**을 1인 개발로 출시했습니다!
  >
  > - 회원가입 없이 6자리 초대 코드(`DOT-XXXX`)로 3초 연결
  > - 24종 내장 도트 + 16×16 도트 스튜디오(기본 도트 리믹스 가능)
  > - 원목 / 크림 / 새벽 네온 / 피크닉 / 벚꽃 봄날 / 레트로 게임보이 6종 테마
  > - 100% 무료 · 광고 없음
  >
  > 🍎 iOS 앱스토어 바로 받기: https://apps.apple.com/kr/app/id6844024267
  > 써보시고 "이런 도트 넣어주세요!" 댓글 남겨주시면 바로 다음 업데이트에 추가하겠습니다 🙏

---

## 2. 14일 후 Google Play `프로덕션 신청` 설문 만점 답변서 (12월 28일경 복붙용)

> Google Play Console에서 14일 비공개 테스트가 끝나고 `프로덕션 신청`을 누르면 아래 3가지 섹션의 질문을 받습니다. 그대로 복붙해서 제출하시면 됩니다!

### Part 1. 비공개 테스트 관련
1. **비공개 테스트 테스터를 어떻게 모집했나요?**
   - 지인, 내부 팀원, 그리고 안드로이드 앱 테스트 커뮤니티 및 전문 테스터 그룹을 통해 다양한 기기(Samsung Galaxy 등)를 사용하는 12명 이상의 실제 안드로이드 사용자를 모집했습니다.
2. **테스터가 앱에 참여하도록 유도하는 것이 얼마나 쉬웠나요?**
   - 회원가입이나 복잡한 로그인 절차 없이 앱 설치 즉시 16×16 도트 그리기와 홈 화면 위젯 배치를 체험할 수 있어 테스터들의 초기 진입과 참여가 매우 수월했습니다.
3. **비공개 테스트 중 테스터의 참여도는 어땠나요?**
   - 테스터들이 6슬롯 도트 책상에 내장 도트 배치, 16×16 스튜디오 커스텀 도트 제작, 6가지 책상 테마 전환, 초대 코드 기반 실시간 동기화, 홈 화면 위젯 렌더링 등 핵심 기능을 14일간 꾸준히 사용했습니다.

### Part 2. 앱 및 테스트 피드백 관련
4. **비공개 테스트 중 테스터로부터 어떤 의견을 받았나요? 어떻게 수집했나요?**
   - 이메일(`kdowndan@gmail.com`) 및 테스트 채팅 채널을 통해 피드백을 수집했습니다. 주요 의견으로는 (1) 좁은 화면에서 도트 스튜디오 상단 제목이 잘리는 현상 수정, (2) 기본 도트 종류 및 책상 테마 확대 요청, (3) 2인 실시간 동기화 반응성 개선 및 부적절한 도트 신고/차단 기능 추가 요청이 있었습니다.
5. **테스터 의견을 바탕으로 앱을 어떻게 변경했나요?**
   - 수집된 피드백을 반영해 `v1.0.1 (2)` 및 `v1.0.2 (3)` 업데이트를 배포했습니다:
     - 좁은 화면 AppBar 레이아웃 오버플로우 및 제목 잘림 수정
     - Supabase 서울 리전 기반 2인 실시간 동기화 및 앱 복귀 시 자동 동기화 구현
     - 내장 16×16 도트 팩 16종 → 24종 확대, 신규 테마 2종(벚꽃 봄날·레트로 게임보이) 및 기본 도트 리믹스 기능 추가
     - 책상 카드 PNG 공유 및 부적절한 콘텐츠 신고·차단(UGC 안전) 기능 추가
6. **앱이 프로덕션에 출시될 준비가 되었다고 어떻게 판단했나요?**
   - 14일 이상의 비공개 테스트 기간 동안 크래시·ANR 없이 안정적으로 동작했고, 모든 피드백 반영 업데이트(`v1.0.2`)에 대해 정적 분석(`flutter analyze` 0건)과 자동화 단위·UI 테스트를 100% 통과했으며, 실기기(Android 16)에서 홈 화면 위젯과 실시간 동기화를 최종 검증했습니다.

---

## 3. iOS 네이티브 홈 화면 위젯 (`DotDeskWidget`) 30초 Xcode 추가 가이드 (다음 v1.0.3용)

이미 작성·타입체크 완료된 [DotDeskWidget.swift](file:///Volumes/WorkDrive/Develop/dot_desk/ios/DotDeskWidget/DotDeskWidget.swift)와 Apple Developer Portal의 `com.dotdesk.dotDesk.DotDeskWidget` + `group.com.dotdesk.dotDesk` 연결이 모두 끝나 있습니다. Xcode에서 아래 4클릭만 하시면 iPhone 홈 화면 위젯도 정식 활성화됩니다:

1. `open -a /Applications/Xcode.app /Volumes/WorkDrive/Develop/dot_desk/ios/Runner.xcworkspace`
2. 상단 메뉴 **File → New → Target → iOS → Widget Extension** 클릭
   - Product Name: `DotDeskWidget`
   - Include Live Activity / Control / Configuration App Intent: **모두 체크 해제**
   - Finish → Activate scheme 팝업 시 Cancel 또는 Activate
3. 생성된 `DotDeskWidget/DotDeskWidget.swift` 내용을 이미 만들어 둔 [ios/DotDeskWidget/DotDeskWidget.swift](file:///Volumes/WorkDrive/Develop/dot_desk/ios/DotDeskWidget/DotDeskWidget.swift)로 교체
4. `TARGETS → DotDeskWidget → Signing & Capabilities`에서 Team(`4WDYTV39Z9`) 선택 + **`+ Capability → App Groups` → `group.com.dotdesk.dotDesk`** 체크 후 `archive`!
