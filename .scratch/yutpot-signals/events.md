# 이벤트 사전

코드는 `YutPotKit/Sources/Signals/UsageEvent.swift`다. 하나를 고치면 다른 하나도 고친다. 참과 거짓은 1과 0으로 보낸다.

## 화면

| 이벤트 | 값 | 언제 |
|---|---|---|
| `screen_view` | `screen_name`: match_setup, match, how_to_play, match_history, toolbox, fortune, fortune_result, library, book | 화면이 보일 때 |
| `panel_open` | `panel`: settings, throw_guide, juryeonggu_guide, past_fortunes | 시트가 열릴 때 |

## 윷놀이

`match_*`에는 판의 설정이 늘 붙는다: `side_count`, `computer_count`, `piece_count`, `back_do`.

| 이벤트 | 더 붙는 값 | 언제 |
|---|---|---|
| `match_start` | `source`: first_launch, setup, again | 판을 벌일 때. first_launch는 첫 질문에 허락한 뒤 |
| `match_resume` | | 하던 판을 이을 때 |
| `match_end` | `winner`: person, computer · `throw_count`, `capture_count` · `was_resumed` | 끝났을 때. 횟수는 도깨비를 포함하고, 판을 마지막으로 연 뒤부터 센다 |
| `match_leave` | `pieces_home`, `throw_count` | 끝내지 않고 나갈 때. 이어 할 수 있다 |
| `match_give_up` | `pieces_home` | 하던 판을 지우고 새 판을 벌일 때 |
| `piece_move` | `result`, `pieces`, `captured`, `is_home` | 사람이 말을 놓을 때 |

## 던지기 (사람이 던진 것만)

| 이벤트 | 값 | 언제 |
|---|---|---|
| `throw_made` | `place`: match, fortune, yut, dice, juryeonggu · `means`: shake, airpods, button | 던질 때. 윷놀이는 두 번 던져 한 번의 결과가 된다 |
| `throw_missed` | `place`, `means` | 던지기를 읽지 못했을 때 |
| `throw_result` | `place`, `result`, 주사위는 `dice_count` | 멈췄을 때. **윷점은 보내지 않는다** |
| `throw_input_select` | `means` | 흔들기와 AirPods을 바꿀 때 |
| `airpods_ready` | | AirPods의 움직임이 들어오기 시작할 때 |
| `airpods_trouble` | `reason`: permission_denied, fitness_tracking_off, not_connected, disconnected, no_data, unsupported, taken_by_other_device | AirPods을 쓸 수 없을 때 |

## 윷점, 서가

| 이벤트 | 값 | 언제 |
|---|---|---|
| `fortune_complete` | 없음 | 세 번 던졌을 때. 점괘는 보내지 않는다 |
| `fortune_share_tap` | 없음 | 공유를 눌렀을 때. 실제로 보냈는지는 모른다 |
| `book_open` | `book` | 책을 펼 때 |
| `book_close` | `book`, `furthest_scene`, `scene_count`, `saw_sources` | 책을 덮을 때 |
| `book_source_open` | `book` | 출처를 열 때 |

## 설정, 알림

| 이벤트 | 값 | 언제 |
|---|---|---|
| `setting_change` | `setting`: sound, music, haptics · `is_on` | |
| `notice_answer` | `is_yes` | 앱의 알림 질문에 답할 때 |
| `notice_permission` | `is_allowed` | 시스템의 질문에 답할 때 |
| `notice_change` | `notice`: news, match, fortune · `is_on` | 설정에서 바꿀 때 |
| `notice_open` | `notice` | 알림을 눌러 들어올 때 |

사용자 속성: `throw_input` (shake, airpods). GA4가 저절로 보내는 것: `first_open`, `session_start`, `user_engagement`, `app_update`, `os_update` 등.

## GA4 맞춤 정의

BigQuery에는 모든 값이 그대로 간다. GA4 보고서에서 보려면 관리 > 데이터 표시 > 맞춤 정의에 등록한다. 등록한 뒤의 기록부터 보인다.

- **측정기준(이벤트):** `panel`, `source`, `winner`, `place`, `means`, `result`, `reason`, `book`, `notice`, `setting`, `is_on`, `is_yes`, `is_allowed`, `side_count`, `computer_count`, `piece_count`, `back_do`, `was_resumed`
- **측정항목(이벤트):** `throw_count`, `capture_count`, `pieces_home`, `furthest_scene`
- **측정기준(사용자):** `throw_input`
- **주요 이벤트:** `match_end`
