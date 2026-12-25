# Glossary for the translators

For Japanese, Simplified and Traditional Chinese, Spanish, French, German, Vietnamese and Indonesian (tickets 09 to 11). The texts are in `YutPot/**/*.xcstrings`. Translate from the Korean and use the English to see how far to go: it is written for people who know nothing about Korea.

## Voice

- **Playing** (first screen, match, throws, victory, yut fortune, library): an old tale told simply. Short sentences, plain words, a little wonder. No slang, no mock-medieval spelling. `이겼도다!` ("prevails!") is the one solemn cry.
- **Settings, AirPods guide, errors, permission texts, deleting:** plain, like the system's own apps. Say exactly what is deleted.
- Every button has to be clear to somebody who sees it for the first time. If the poetic word hides what happens, take the plain one.
- Few words. If a translation is much longer than the English, shorten it.
- Address people the same way everywhere: Japanese です・ます, Chinese 你, Spanish tú, French vous, German du, Vietnamese bạn, Indonesian kamu (or no pronoun).

"Transliterate" means: write the sound of the Korean in your script, once and always in the same way. "Translate" means: use your own word.

## The game

| Korean | English | What it means | How | Pitfalls |
|---|---|---|---|---|
| 윷놀이 | Yutnori | The game | Transliterate | Tab and title of the first screen. "How to Play" says what it is. |
| 윷, 윷가락 | yut, yut sticks | The four wooden sticks, one side flat, one round | Transliterate, with "sticks" beside it where it is not clear | 윷 is **both** the sticks **and** the result worth four spaces. `move.yut`, `윷` in `Localizable` = the result; `윷` in `Toolbox` = the sticks. |
| 도, 개, 걸, 윷, 모 | Do, Gae, Geol, Yut, Mo | The five results: 1, 2, 3, 4, 5 spaces | Transliterate | Not musical notes, and not the words they look like (개 is also "dog", 도 "also", 모 "corner"). Which animal each one is said to be is told only in the library, and scholars do not agree on 걸. The `move.*` texts add the number of spaces. |
| 빽도 | Back-do | Only the marked stick is flat side up: one space back. Can be switched off; then it counts as a 도 | Transliterate 도 the same way as above, and translate "back" if it reads well | The switch has only this word as its label. The line below it explains. |
| 말 | piece | What moves on the board | Translate | **Not a horse** and not "word", which are also 말. Only in the library, `animals.2`, it is the horse. |
| 편 | team | One side in a match, 2 to 4 of them, named after an animal | Translate | `%@ 편` is "Tiger", "Magpie" and so on; the word "team" can be left out. |
| 호랑이, 까치, 토끼, 거북 | Tiger, Magpie, Rabbit, Turtle | The four teams | Translate | They are put into other texts as `%@`. Mind gender, articles and cases: choose sentences that work with all four. |
| 윷판 | board | The board with 29 stations | Translate | Korean uses only this word now, not 말판. |
| 판 | game | One match | Translate | 판 is also the board. 판 벌이기 = start a game, 판 거두기 = leave a finished one. Nothing is deleted by 판 거두기. |
| 판 벌이기 | Let the Game Begin | The big start button | Translate freely | Must still say "start". |
| 새 판 벌이기 / 하던 판 잇기 | Begin a New Game / Return to the Game | Shown together when a game is under way | Translate | The two must not be mistaken for one another. |
| 한 판 더 / 판 거두기 | Another Game / Fold the Board | The two buttons after a victory, side by side | Translate | Room for about 14 Latin letters each. |
| 말 놓기 | Place the Piece | Confirms the chosen move | Translate | `말 놓기를 누르면 정해져요` quotes this button. Use the same words in both. |
| 별길 | star road | The way the pieces walk on the night-sky board | Translate | Korean uses only this word now, not 하늘길. |
| 북극성 | pole star | The station in the center | Translate | Not "north star" in one place and "pole star" in another. |
| 참먹이 | start | The corner where pieces set out and come home | Translate as "start"; give the transliteration once, in "How to Play" | An old word that Koreans may not know either. It has nothing to do with food (먹이). On the board there is room for about 5 letters. |
| 나다, 나기 | home | A piece has gone round and left the board | Translate | `나기 %lld` counts pieces that are done. Not "birth", not "exit". Room for about 7 letters with the number. |
| 대기 | ready | Pieces not on the board yet | Translate | Not "please wait". Same room. |
| 잡다, 잡았다! | catch, Caught! | Land on another team's piece: it starts over | Translate | Nobody is killed or eaten. |
| 업다 | take on its back, ride along | Land on your own piece: they go on together | Translate | Literally "carry piggyback". A word like "stack" is clear but loses the picture. |
| 지름길 / 바깥 길 | shortcut / outer road | The ways across and around the board | Translate | VoiceOver only. The names of places are put into `%@에 있던 말…` and `새 말을 %@에…`, so they have to fit after "from" and "to". |
| 평평한 면 / 둥근 면 | flat side / round side | The two sides of a stick | Translate | Not "heads and tails". |
| 하늘에 맡기는 중 | Leaving it to the heavens… | The sticks are rolling | Translate | The sky or fate decides. Not a religious heaven. |
| 도깨비 | dokkaebi | The computer player. In Korean tales a mischievous goblin that likes to wrestle | Transliterate. Say "Korean goblin" and "computer" on the first screen | Not a devil, demon or ghost, and not a Japanese oni: the library says so itself (`dokkaebi.4`). Chinese 鬼怪 and Japanese 鬼 are wrong for that reason. |
| 홀로 겨루기 | Play Alone | One person against the computer | Translate | Next to the following one, two halves of one control. |
| 둘러앉아 놀기 | Gather Round | Several people around one iPhone | Translate | Literally "play sitting in a circle". Not online. |

## Bag of games, fortune, library

| Korean | English | What it means | How | Pitfalls |
|---|---|---|---|---|
| 놀이 보따리 | Bag of Games | Tab: sticks, dice and the juryeonggu to throw without a match | Translate | 보따리 is a cloth bundle. Not a "toolbox". Tab names: about 13 Latin letters. |
| 주령구 | juryeonggu | A die with fourteen faces from the Silla kingdom | Transliterate, and call it "a die of dares" where it is first met | `tool.juryeonggu` is the short label ("Dares"), room for 9 letters. |
| 벌칙 | dare | What the face that came up tells you to do | Translate | A small task for fun. Not a punishment, not a fine. |
| 옛 뜻 | Old meaning | What the old characters say | Translate | The old texts are about liquor; the app's dares never are. Do not mix the two. |
| 윷점 | Yut Fortune | Three throws of the sticks tell a fortune | Transliterate 윷, translate the rest | Always "just for fun". No promises about health or money. |
| 점괘 | fortune, sign | One of the 64 old sayings | Translate | `111.line` is the old saying, `111.reading` a kind word from today. `fortune.4` in the library quotes 111 and 112: use the same words. |
| 서가 | Bookshelf | Tab with eleven books | Translate | A piece of furniture with books. Not a public library, not "the author's family". |
| 만석중놀이 | Manseokjung nori | An old Korean puppet play | Transliterate | |
| 일월오봉도 | Irworobongdo | The screen behind the throne: sun, moon and five peaks | Transliterate; Japanese and Chinese: 日月五峯圖 in their own forms | |
| 풍경 / 징 | wind chime (punggyeong) / gong (jing) | The sound when the sticks stop / of a victory | Transliterate and translate | 풍경 also means "landscape". Not here. |
| 조선, 고려 | Joseon, Goryeo | Korean kingdoms | The usual name in your language | Say "kingdom" where it is not known. In Chinese and Japanese write the dynasty (朝鮮王朝 / 朝鲜王朝): 朝鮮 alone can be read as North Korea. |

Library captions are checked against sources. Change the style, never a number, a name or a "some say". Keep each one to about two short sentences (English: 130 letters, Korean: 60), they are drawn into a picture.

## Names that stay

- App name: 윷팟 in Korean, YutToss everywhere else.
- iPhone, AirPods, AirPods Pro, AirPods Max, VoiceOver, Mac: as they are, no translation.
- Names of people: 김문표 Kim Munpyo, 이규보 Yi Gyubo, 심우성 Sim Woosung. Chinese and Japanese: the characters only from a source (金文豹, 李奎報), never guessed.

## Technical

- Keep every blank (`%@`, `%lld`, `%1$@`, `%#@pieces@`). They can change places when they are numbered.
- Plurals: English has "one" and "other". French and Spanish also list "many", which can be the same as "other". Japanese, Chinese, Vietnamese and Indonesian need only "other".
- `%@ 편` and the station names are put into sentences. Read the finished sentence aloud with each of them.
- Quoted buttons and settings have to match the real ones letter by letter.
- Titles are drawn with a brush font without kana, Han characters and Vietnamese tone marks. Ticket 09 and 11 choose fonts for them.

## Names in iOS Settings

Taken from iOS 27.2. Copy them exactly.

| English | Korean | ja | zh-Hans | zh-Hant |
|---|---|---|---|---|
| Settings | 설정 | 設定 | 设置 | 設定 |
| Privacy & Security | 개인정보 보호 및 보안 | プライバシーとセキュリティ | 隐私与安全 | 隱私權與安全性 |
| Motion & Fitness | 동작 및 피트니스 | モーションとフィットネス | 运动与健身 | 動作與健身 |
| Fitness Tracking | 피트니스 추적 | フィットネストラッキング | 健身追踪 | 體能追蹤 |
| Automatic Ear Detection | 자동으로 착용 감지 | 自動耳装着検出 | 自动人耳检测 | 自動耳朵偵測 |
| Connect to This iPhone | 이 iPhone에 연결 | このiPhoneに接続 | 连接此iPhone | 連接到此iPhone |
| When Last Connected to This iPhone | 마지막 연결 기기가 이 iPhone인 경우 | このiPhoneに前回接続していた場合 | 若上次连接设备为此iPhone | 上次連接到此iPhone |

| English | es | fr | de | vi | id |
|---|---|---|---|---|---|
| Settings | Ajustes | Réglages | Einstellungen | Cài đặt | Pengaturan |
| Privacy & Security | Privacidad y seguridad | Confidentialité et sécurité | Datenschutz & Sicherheit | Quyền riêng tư & Bảo mật | Privasi & Keamanan |
| Motion & Fitness | Actividad física | Mouvements et fitness | Bewegung & Fitness | Di chuyển & thể chất | Gerakan & Kebugaran |
| Fitness Tracking | Seguimiento deportivo | Suivi fitness | Fitnessprotokoll | Theo dõi thể chất | Pelacakan Kebugaran |
| Automatic Ear Detection | Detección automática | Détection auto. des oreilles | Automatische Ohrerkennung | Tự động phát hiện tai | Deteksi Telinga Otomatis |
| Connect to This iPhone | Conectar a este iPhone | Connecter à cet iPhone | Mit diesem iPhone verbinden | Kết nối với iPhone này | Hubungkan ke iPhone Ini |
| When Last Connected to This iPhone | Si fue el último dispositivo al que se han conectado | Si dernier appareil connecté | Wenn zuletzt mit diesem iPhone verbunden | Khi kết nối lần cuối với iPhone này | Saat Terakhir Terhubung ke iPhone Ini |

- Vietnamese iOS writes Motion & Fitness in two ways. The one above is from the Privacy page; the files for the page of a single app have "Di chuyển & Thể chất".
- Not looked up yet: **Silent Mode**, **Save Image** in the share sheet, and the name of the **Photos** app. They are in the settings and permission texts. Take them from iOS too.

## 정한 것

- 중국어(간체, 번체)에서 도깨비는 **鬼怪**다(2026-12-25 사용자 결정). 처음 설명하는 곳에서는 鬼怪（Dokkaebi）로 적는다.
- 스페인어는 중남미용(es-419)을 따로 둔다. 다른 것은 iOS 메뉴 이름뿐이므로, es를 고치면 es-419도 함께 고친다.
