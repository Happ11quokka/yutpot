# 03: Firebase, GA4, BigQuery, APNs 연결

**What to build:** 실제 Firebase 프로젝트에 앱을 잇고, 기록과 푸시가 끝까지 가는지 확인한다. 순서는 `../setup.md`에 있다.

**Blocked by:** 01, 02

**Status:** ready-for-human

- [x] Firebase 프로젝트에 iOS 앱 `com.donghyun.yutpot`이 있고 `GoogleService-Info.plist`를 받았다
- [x] GA4가 켜져 있고 Google 신호는 꺼져 있다. 맞춤 측정기준을 등록했다
- [x] BigQuery 내보내기를 켰다
- [x] APNs 인증 키를 Firebase에 올렸다
- [x] DebugView에서 이벤트를 봤다
- [ ] 실제 iPhone에서 시험 푸시를 받았다

## Comments

### 2026-12-26

- GA4 이벤트 데이터 보관은 14개월, Google 신호는 꺼짐. 측정기준 19개, 측정항목 4개, 주요 이벤트 `match_end`를 등록했다.
- BigQuery는 서울, 매일, 광고 ID 제외, 결제 없는 샌드박스다. 무료로 쓰기로 했다. 원본은 60일 뒤 지워지므로 그 전에 질의 결과를 파일로 남긴다. 첫 표가 생기면 `bigquery/queries.sql`을 실제로 돌려 본다.
- 시뮬레이터에서 보낸 `screen_view`, `book_open`, `airpods_trouble`과 사용자 속성 `throw_input`을 DebugView에서 봤다.
- APNs 키를 Sandbox와 Production으로 하나씩 만들었고, 사용자가 Firebase에 올렸다. 두 칸의 키 ID가 맞는 것을 확인했다.
