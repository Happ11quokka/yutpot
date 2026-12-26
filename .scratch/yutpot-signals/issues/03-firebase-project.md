# 03: Firebase, GA4, BigQuery, APNs 연결

**What to build:** 실제 Firebase 프로젝트에 앱을 잇고, 기록과 푸시가 끝까지 가는지 확인한다. 순서는 `../setup.md`에 있다.

**Blocked by:** 01, 02

**Status:** ready-for-human

- [x] Firebase 프로젝트에 iOS 앱 `com.donghyun.yutpot`이 있고 `GoogleService-Info.plist`를 받았다
- [x] GA4가 켜져 있고 Google 신호는 꺼져 있다. 맞춤 측정기준을 등록했다
- [x] BigQuery 내보내기를 켰다
- [x] APNs 인증 키를 Firebase에 올렸다
- [x] DebugView에서 이벤트를 봤다
- [x] 실제 iPhone에서 시험 푸시를 받았다

## Comments

### 2026-12-26

- GA4 이벤트 데이터 보관은 14개월, Google 신호는 꺼짐. 측정기준 19개, 측정항목 4개, 주요 이벤트 `match_end`를 등록했다.
- BigQuery는 서울, 매일, 광고 ID 제외, 결제 없는 샌드박스다. 무료로 쓰기로 했다. 원본은 60일 뒤 지워지므로 그 전에 질의 결과를 파일로 남긴다. 첫 표가 생기면 `bigquery/queries.sql`을 실제로 돌려 본다.
- 시뮬레이터에서 보낸 `screen_view`, `book_open`, `airpods_trouble`과 사용자 속성 `throw_input`을 DebugView에서 봤다.
- APNs 키를 Sandbox와 Production으로 하나씩 만들었고, 사용자가 Firebase에 올렸다. 두 칸의 키 ID가 맞는 것을 확인했다.
- 실제 iPhone(iPhone 17)에서 `test_ko`로 보낸 푸시를 받았다. 거기서만 드러난 버그 두 개를 고쳤다.
  - `FirebaseMessagingInstallationIdEnabled`가 없어 소식을 구독할 수 없었다.
  - 어떤 알림이든 누르면 앱이 죽었다. 알림 대리자의 async 함수가 메인 스레드 밖에서 끝났기 때문이다.
- 고친 뒤: iPhone에서 윷점 알림이 제시간에 오고, 누르면 윷점이 열린다. 시뮬레이터의 `simctl push`로 받은 소식을 누르면 서가가 열린다. FCM으로 온 푸시를 iPhone에서 다시 눌러 보지는 않았다.
