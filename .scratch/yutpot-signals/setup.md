# 연결 순서

공개 저장소다. 프로젝트 ID, 키, 이메일을 이 파일에 적지 않는다.

## 1. Firebase 프로젝트

1. `firebase login --reauth`
2. 프로젝트를 만든다. 콘솔에서 만들면 Google Analytics(GA4)까지 한 번에 켤 수 있다.
3. iOS 앱을 더한다. 번들 ID는 `com.donghyun.yutpot`.
4. `GoogleService-Info.plist`를 받아 `YutPot/` 폴더에 넣는다. `.gitignore`에 있으므로 커밋되지 않는다. 작업 트리마다 따로 넣어야 한다.
   - 없으면 Debug 앱은 아무것도 보내지 않고 돌아가며, Release 빌드는 실패한다.

## 2. GA4

1. Google 신호를 켜지 않고, Google Ads를 잇지 않는다. 켜면 개인정보 항목과 처리방침이 틀린 말이 된다.
2. 관리 > 데이터 수집 및 수정 > 데이터 보관에서 이벤트 데이터를 14개월로 바꾼다.
3. `events.md`의 맞춤 정의와 주요 이벤트를 등록한다.

## 3. BigQuery

1. Firebase 콘솔 > 프로젝트 설정 > 통합 > BigQuery에서 Google Analytics를 잇는다. 처음에는 최대 48시간이 걸린다.
2. **매일** 내보내기를 고른다. 하루 100만 건까지다. 광고 ID는 포함하지 않는다.
3. 지역은 나중에 바꿀 수 없다. 서울은 `asia-northeast3`.
4. 결제를 켜지 않은 샌드박스는 무료지만 표가 **60일 뒤 지워지고**, 저장은 모두 합쳐 10 GiB까지이며, 스트리밍 내보내기를 못 쓴다. 설날부터의 기록을 오래 두려면 출시 전에 결제를 켜고 데이터세트의 만료를 없앤다. 예산 알림도 만든다.
5. 분석은 `bigquery/queries.sql`에서 시작한다.

## 4. 푸시

1. Apple Developer > Certificates, Identifiers & Profiles > Identifiers > `com.donghyun.yutpot`에서 Push Notifications를 켠다. Xcode의 자동 서명이 대신 켜 줄 수도 있다.
2. Keys에서 APNs 키를 두 개 만든다: Sandbox와 Production, 둘 다 Topic Specific으로 `com.donghyun.yutpot`만. 두 환경을 합친 키는 팀의 모든 앱에 쓰이는 것만 만들 수 있다. `.p8` 파일은 한 번만 받을 수 있다. 저장소에 넣지 않는다.
3. Firebase 콘솔 > 프로젝트 설정 > 클라우드 메시징에서 개발 칸에 Sandbox 키를, 프로덕션 칸에 Production 키를 올린다.

### 푸시 보내기

1. Firebase 콘솔 > Messaging > 새 캠페인 > 알림.
2. 대상은 주제다. 언어마다 하나씩 보낸다: `news_ko`, `news_en`, `news_ja`, `news_zh-Hans`, `news_zh-Hant`, `news_es`, `news_es-419`, `news_fr`, `news_de`, `news_vi`, `news_id`.
3. 먼저 `test_ko`로 보내 Debug 빌드에서 확인한다.
4. 열 화면이 있으면 맞춤 데이터에 `screen` = `match`, `toolbox`, `fortune`, `library`.
5. 한국 사용자에게 밤 9시부터 아침 8시 사이에는 보내지 않는다. 광고로 볼 수 있는 내용이면 제목 앞에 `(광고)`를 붙인다.

## 5. 확인

1. DebugView: Xcode 스킴의 Run 인자에 `-FIRDebugEnabled`를 넣고 GA4 > 관리 > DebugView를 본다. Debug 빌드는 이 인자가 있을 때만 보내므로 시험한 기록이 통계에 섞이지 않는다. 끝나면 `-FIRDebugDisabled`로 한 번 돌린다.
2. Firebase 없이도 보인다: `log stream --predicate 'category == "Signals"' --level debug`를 시뮬레이터에서.
3. 허락하지 않은 채로 DebugView가 비어 있는지 본다.
4. 푸시는 실제 iPhone에서 확인한다. 알림을 누른 뒤의 일만 볼 때는 시뮬레이터에 `xcrun simctl push <UDID> com.donghyun.yutpot push.json`으로 보내도 된다.

## 6. App Store Connect의 개인정보 항목

추적에는 모두 "아니요", 사용자와 연결에는 모두 "아니요"다. `YutPot/PrivacyInfo.xcprivacy`와 같아야 한다.

| 데이터 | 목적 | 까닭 |
|---|---|---|
| 제품 상호작용 | 분석 | 이벤트 |
| 기기 ID | 분석, 앱 기능, 개발자의 광고 또는 마케팅(명절과 새 책 소식) | Firebase 설치 ID, 푸시 토큰 |
| 대략적인 위치 | 분석 | GA4가 IP 주소로 지역을 짐작한다 |
| 기타 진단 데이터 | 앱 기능 | Firebase가 자기 매니페스트에 적은 것 |

참고: [Firebase의 App Store 데이터 안내](https://firebase.google.com/docs/ios/app-store-data-collection), [Google Analytics의 안내](https://support.google.com/analytics/answer/10285841), [BigQuery 내보내기](https://support.google.com/analytics/answer/9358801), [BigQuery 샌드박스](https://cloud.google.com/bigquery/docs/sandbox)
