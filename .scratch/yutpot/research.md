# 윷팟 조사 자료

2026-12-25 기준. "확인"은 원문이나 실물을 직접 본 것, "보고"는 다른 개발자나 기사의 주장.

## 벤치마크

- **AirBlocks Pro 2 영상**: 로컬 웹페이지. 흰 배경, 물체 하나, 결과 한 줄. AirPods가 떨어진 뒤에도 화면이 3초쯤 더 돈다. 센서를 실제로 읽는지는 영상만으로 알 수 없다.
- **博杯 1.1.1** (App Store 6840848305, 확인): SwiftUI, SceneKit, CoreMotion, AVFAudio, Accelerate. 물리 엔진 호출은 찾지 못했다. 센서 자세를 따라가다 착지하면 정해진 자세로 멈춘다. 반대쪽 이어폰은 1.8~14.5kHz 탐지음을 iPhone 마이크로 들어 추정한다. '자동으로 착용 감지'를 끄라고 안내하고, iPhone 흔들기를 대안으로 제공한다. 착지 후 남은 가속도를 두 번째 던지기로 오인한 버그를 고친 이력이 있다.

## AirPods 센서

- 한 번에 한쪽만 데이터를 준다. 각 샘플에 좌우가 표시된다. (확인: [WWDC23](https://developer.apple.com/videos/play/wwdc2023/10179))
- 자동으로 착용 감지가 켜져 있으면 귀에서 뺄 때 끊긴다. (확인: 같은 영상)
- 권한 문구가 필요하고, 갱신 간격은 정할 수 없다. (확인: SDK 헤더)
- 속도는 [25Hz](https://arxiv.org/pdf/2501.06744) 또는 macOS에서 [약 50Hz](https://github.com/Winston774/air-mouse/blob/HEAD/docs/compatibility.md). (보고)
- 통화용 마이크 입력을 켜면 데이터가 멈췄다. (보고: 위 air-mouse)
- 귀 밖에서는 데이터가 잠들 수 있어 짧은 소리로 깨운다. (보고: [skatefit](https://github.com/banddude/skatefit-airpods-motion/blob/HEAD/SkateMotion/Services/AirPodAudioWake.swift))

## 심사

- [지침](https://developer.apple.com/app-store/review/guidelines/) 2.4.2(기기 손상 위험), 1.4.5(신체 위험), 2.4.4(핵심 기능과 무관한 설정 변경 요구)가 관련된다.
- 휴대폰을 높이 던지는 Send Me To Heaven은 2013년 기기 손상 우려로 [거절됐다](https://www.cultofmac.com/news/meet-the-game-apple-rejected-to-save-you-from-smashing-up-your-iphone). 博杯는 부드러운 곳에 살살 던지라고 안내하고 출시됐다.

## 윷놀이

- 결과, 29자리 말판, 추가 던지기, 잡기, 업기: [국립민속박물관](https://folkency.nfm.go.kr/en/topic/detail/1595), [한국민족문화대백과](https://encykorea.aks.ac.kr/Article/E0042794)
- 빽도는 1991년 무렵 퍼진 새 규칙이다. ([국립민속박물관 웹진](https://webzine.nfm.go.kr/2021/02/01/설날의-윷놀이-출발과-귀환의-즐거운-한-판/)) 전통 규칙이라고 소개하지 않는다.
- 확률 (둥근 면이 위로 올 확률별, 독립 가정으로 계산):

| 둥근 면 위 | 도(빽도 포함) | 개 | 걸 | 윷 | 모 |
|---|---|---|---|---|---|
| 0.50 | 25 | 37.5 | 25 | 6.25 | 6.25 |
| **0.46 (목표)** | 21.0 | 37.0 | 29.0 | 8.5 | 4.5 |
| 0.421 | 17.3 | 35.7 | 32.7 | 11.2 | 3.1 |

  실측 근거: [논문 1](https://koreascience.kr/article/JAKO201031559285334.pdf), [논문 2](https://koreascience.kr/article/JAKO201013351016101.pdf). 연구마다 값이 달라 0.46은 우리가 고른 목표다.

## 주령구

신라, 1975년 월지(안압지) 출토. 사각형 6면과 육각형 8면, 높이 약 4.7cm. 원본은 보존 처리 중 불타 복제품만 남았다. 출처: [논문](https://koreascience.kr/article/JAKO200634718424436.pdf), [위키백과](https://ko.wikipedia.org/wiki/주령구), [국가유산청 데이터](https://www.data.go.kr/data/15165322/fileData.do)

| 면 | 원문 | 음 | 일반적인 뜻 | 비고 |
|---|---|---|---|---|
| 사각 | 禁聲作舞 | 금성작무 | 소리 없이 춤추기 | |
| 사각 | 衆人打鼻 | 중인타비 | 여러 사람이 코 때리기 | 1978년 보고서는 象人打鼻, 다른 판독도 있음. 순화 필요 |
| 사각 | 飮盡大笑 | 음진대소 | 잔을 비우고 크게 웃기 | 술 |
| 사각 | 三盞一去 | 삼잔일거 | 한 번에 석 잔 | 술, 해석 갈림 |
| 사각 | 有犯空過 | 유범공과 | 덤벼도 가만히 있기 | 해석 갈림 |
| 사각 | 自唱自飮 | 자창자음 | 혼자 노래하고 마시기 | 술 |
| 육각 | 曲臂則盡 | 곡비즉진 | 팔을 구부려 다 마시기 | 술 |
| 육각 | 弄面孔過 | 농면공과 | 얼굴을 간질여도 참기 | |
| 육각 | 任意請歌 | 임의청가 | 누구에게나 노래 청하기 | |
| 육각 | 月鏡一曲 | 월경일곡 | '월경' 한 곡 부르기 | 해석 갈림 |
| 육각 | 空詠詩過 | 공영시과 | 시 한 수 읊기 | |
| 육각 | 兩盞則放 | 양잔즉방 | 두 잔이면 쏟아버리기 | 술, 해석 갈림 |
| 육각 | 醜物莫放 | 추물막방 | 더러운 것을 버리지 않기 | 해석 갈림 |
| 육각 | 自唱怪來晩 | 자창괴래만 | '괴래만' 부르기 | 해석 갈림 |

## 윷점

세 번 던져 도 1, 개 2, 걸 3, 윷·모 4로 읽는 64가지. 확인한 예: 도·도·도 "아이가 인자한 어머니를 만난다". ([한국민족문화대백과](https://encykorea.aks.ac.kr/Article/E0042795)) 나머지 문구는 아직 모으지 않았다.

## Apple 디자인 가이드

- [게임 디자인](https://developer.apple.com/design/human-interface-guidelines/designing-for-games): 바로 시작, 놀면서 배우기, 권한은 필요할 때, 버튼 44pt 이상, 색에만 의존하지 않기
- [자이로와 가속도계](https://developer.apple.com/design/human-interface-guidelines/gyro-and-accelerometer): 놀이 밖에서 동작으로 화면을 조작하지 않기
- [햅틱](https://developer.apple.com/design/human-interface-guidelines/playing-haptics): 원인과 맞추고, 끌 수 있게 하기
- [재질](https://developer.apple.com/design/human-interface-guidelines/materials): Liquid Glass는 조작 층에만 쓰기
- [앱 아이콘](https://developer.apple.com/design/human-interface-guidelines/app-icons): 단순하게, Apple 하드웨어 모양 금지, Icon Composer에는 PNG 레이어도 가능

## 제작 도구

- 即梦 CLI 1.6.1: 이미지, 영상, 음성, 3D(GLB). 효과음 전용 모델은 찾지 못했다.
- ElevenLabs: 키는 다른 프로젝트의 로컬 환경 파일에 있다. 호출은 아직 시험하지 않았다.
