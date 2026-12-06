# 도트책상 (DotDesk) — Android & iOS 즉시 출시 가이드

> **둘이 몰래 바꿔놓는 16×16 도트 책상 홈 화면 위젯 앱**

---

## 1. 바로 실행해보기 (서버 설정 0원 / 10초)

서버 키 없이도 로컬 저장소 + 내장 16종 도트 스티커 + 16×16 도트 스튜디오 + 홈 위젯이 즉시 동작합니다.

```bash
cd /Volumes/WorkDrive/Develop/dot_desk
flutter pub get
flutter run
```

---

## 2. 실시간 커플/친구 동기화 켜기 (Supabase 무료 티어 · 2분)

1. [Supabase](https://supabase.com)에서 무료 프로젝트 생성
2. **SQL Editor**에 `supabase/schema.sql` 전체를 복사해 실행
3. **Project Settings → API**에서 `Project URL`과 `anon public` 키 복사
4. 아래 명령어로 실행/빌드하면 두 폰의 책상과 홈 위젯이 실시간 동기화됩니다:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

---

## 3. Android (Google Play) 출시 절차

Android 네이티브 위젯(`DotDeskWidgetProvider.kt`, 레이아웃, `AndroidManifest.xml`)은 **이미 프로젝트에 완전히 연결**되어 있습니다.

1. 업로드 키스토어 생성 (최초 1회):
   ```bash
   keytool -genkey -v -keystore ~/dotdesk-upload-key.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias dotdesk
   ```
2. `android/key.properties` 작성 및 `android/app/build.gradle.kts`에 release `signingConfig` 연결
3. Play Store 업로드용 AAB 빌드:
   ```bash
   flutter build appbundle --release \
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```
4. 생성된 `build/app/outputs/bundle/release/app-release.aab`를 Google Play Console에 업로드

---

## 4. iOS (App Store) 출시 절차

iOS WidgetKit 소스(`ios/DotDeskWidget/DotDeskWidget.swift`)와 App Group Entitlement가 준비되어 있습니다. Xcode에서 Widget Extension 타겟만 3분 연결하면 끝납니다.

1. `open ios/Runner.xcworkspace`로 Xcode 열기
2. **File → New → Target → Widget Extension** 추가 (이름: `DotDeskWidget`, Include Configuration App Intent 체크 해제)
3. 생성된 Swift 파일 대신 이미 작성된 `ios/DotDeskWidget/DotDeskWidget.swift` 사용
4. **Runner** 타겟과 **DotDeskWidget** 타겟 모두 **Signing & Capabilities → + Capability → App Groups** 추가 후 `group.com.dotdesk.dotDesk` 체크
5. iOS Release IPA 빌드:
   ```bash
   flutter build ipa --release \
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```
6. Xcode Organizer 또는 Transporter로 App Store Connect 업로드

---

## 5. 스토어 등록 문구 (복붙용)

### 앱 이름
- **한국어**: `도트책상 - 둘만의 16x16 도트 위젯`
- **영어**: `DotDesk - Couple Pixel Widget`

### 한 줄 부제
- **한국어**: `상대방 홈 화면에 몰래 올려두는 16×16 도트`
- **영어**: `Secretly drop 16x16 pixel art on their home screen`

### 앱 설명
> 말 없이도 통하는 우리 둘만의 작은 책상!
>
> **도트책상**은 커플, 찐친, 가족끼리 서로의 홈 화면 위젯 속 작은 책상에 16×16 도트 물건을 몰래 올려두고 바꾸는 초경량 감성 위젯 앱입니다.
>
> • **16×16 도트 스튜디오**: 연필, 지우개, 채우기, 스포이드, 3가지 감성 팔레트로 누구나 10초 만에 귀여운 도트 제작
> • **바로 쓰는 16종 도트 팩**: 따뜻한 커피, 하트 편지, 번개 먹구름, 치즈 고양이, 붕어빵, 장난 폭탄 등 내장
> • **홈 화면 위젯 실시간 반영**: 상대방이 올려둔 도트와 한 줄 쪽지가 내 바탕화면에 바로 등장
> • **4가지 책상 테마**: 따뜻한 원목 · 몽글 크림 · 새벽 네온 · 초록 피크닉
> • **초간단 초대 코드**: 복잡한 회원가입 없이 6자리 코드(`DOT-XXXX`)로 즉시 연결

### App Store / Play Store 심사 메모 (Review Notes)
> No account login is required. Reviewers can immediately place built-in 16x16 pixel items onto the desk, draw custom pixel art in the studio, react with emojis, switch themes, and tap "깜짝 방문 체험 (Demo Partner Drop)" on the main tab to test receiving a partner update and home widget refresh without needing a second physical device.
