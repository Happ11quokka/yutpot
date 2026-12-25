# 윷팟 에셋 목록

그림과 3D는 모두 即梦 CLI로, 소리는 ElevenLabs로 만들었다. 코드로 한 일은 자르기, 크기 조절, 형식 변환, 메시 정리, 만든 그림을 모델 표면에 입히기뿐이다. 그림 속에는 글자가 없다. 한글과 한자는 앱이 얹는다.

- `Images`: 화면 그림
- `Models`: USDZ와 면 정보(`faces.json`)
- `Sounds`: 효과음과 배경 음악
- `AppIcon`: Icon Composer 문서와 한 장짜리 PNG
- `Preview`: 검수용 모음 그림. 앱에 넣지 않는다

Xcode 프로젝트가 이 폴더를 그대로 앱에 넣는다. 파일을 더하면 저절로 들어간다. `Preview`, `README.md`, `icon-flat-1024.png`, 글꼴 사용 조건과 쓰지 않는 `guide-3-which-side.jpg`, `clack-6.wav`, `land-1.wav`, `land-2.wav`를 뺐다. 폴더 구조는 앱 안에서 사라지므로 파일 이름이 겹치면 안 된다.

## 그림

| 파일 | 내용 | 크기 | 용량 | 모델 | 프롬프트 |
|---|---|---|---|---|---|
| `Images/Board/floor-night.jpg` | 놀이 화면 배경. 달빛과 촛불이 비치는 대청마루 | 1440×2560 | 362 KB | N-3.0 | floor-night |
| `Images/Board/mat.png` | 둥근 멍석, 투명 배경 | 1200×1200 | 2.8 MB | Seedream 5.5 | mat |
| `Images/Board/sheet-night.png` | 글과 말판의 바탕. 가장자리에 금박이 남은 쪽빛 한지, 투명 배경 | 1200×1200 | 3.3 MB | N-3.0 | sheet-night |
| `Images/Board/indigo.jpg` | 목록 뒤의 쪽빛 한지 | 1080×1920 | 296 KB | N-3.0 | indigo |
| `Images/Board/station-small.png` | 보통 자리. 금 고리에 별을 얹었다 | 384×384 | 229 KB | N-3.0 | ring, star |
| `Images/Board/station-corner.png` | 모퉁이 자리 | 384×384 | 296 KB | N-3.0 | corner |
| `Images/Board/station-pole.png` | 한가운데 자리, 북극성 | 512×512 | 711 KB | N-3.0 | pole-star |
| `Images/Board/star.png` | 하늘의 별 하나 | 128×128 | 33 KB | N-3.0 | star |
| `Images/Board/gold-line.png` | 별과 별 사이의 금선 | 1024×16 | 47 KB | N-3.0 | gold-line |
| `Images/Pieces/piece-tiger.png` | 호랑이, 빨강 | 512×512 | 440 KB | N-3.0 | pieces |
| `Images/Pieces/piece-magpie.png` | 까치, 파랑 | 512×512 | 390 KB | N-3.0 | pieces |
| `Images/Pieces/piece-rabbit.png` | 토끼, 노랑 | 512×512 | 372 KB | N-3.0 | pieces |
| `Images/Pieces/piece-turtle.png` | 거북, 검정 | 512×512 | 397 KB | N-3.0 | pieces |
| `Images/Screens/victory-night.jpg` | 승리 화면. 아래 1/3이 글자 자리 | 1440×2560 | 572 KB | N-3.0 | victory-night |
| `Images/Screens/home-night.jpg` | 첫 화면의 산과 호랑이. 북두칠성은 앱이 얹는다 | 1440×1440 | 411 KB | N-3.0 | home-night |
| `YutPot/Fortune/Fortune.xcassets`의 `fortune-night.jpg` | 윷점 화면과 공유 이미지. 가운데가 글자 자리 | 1440×2560 | 496 KB | N-3.0 | fortune-night |
| `Images/Guide/guide-1-connect.jpg` | 꺼내서 연결하기 | 1200×1200 | 275 KB | N-3.0 | guide-1 |
| `Images/Guide/guide-2-setting.jpg` | 자동으로 착용 감지 끄기. 줄은 비어 있고 글자는 앱이 얹는다 | 1200×1200 | 277 KB | N-3.0 | guide-2 |
| `Images/Guide/guide-3-which-side.jpg` | 어느 쪽인지 흔들어 보기 | 1200×1200 | 268 KB | N-3.0 | guide-3 |
| `Images/Guide/guide-4-toss.jpg` | 두 쪽을 함께 베개 위로 살짝 던지기 | 1200×1200 | 301 KB | N-3.0 | guide-4 |
| `Images/Guide/guide-shake-iphone.jpg` | iPhone 흔들기 | 1200×1200 | 294 KB | N-3.0 | guide-shake |
| `Images/Guide/bud-left.png` | 왼쪽 이어폰. 데이터를 보낼 때 앱이 움직인다 | 480×583 | 261 KB | N-3.0 | buds |
| `Images/Guide/bud-right.png` | 오른쪽 이어폰 | 480×583 | 264 KB | N-3.0 | buds |
| `AppIcon/AppIcon.icon/Assets/layer-1-background.png` | 아이콘 배경, 쪽빛 한지 | 1024×1024 | 1.4 MB | Seedream 5.5 | icon-bg |
| `AppIcon/AppIcon.icon/Assets/layer-2-tiger.png` | 아이콘 호랑이 얼굴 | 1024×1024 | 919 KB | N-3.0 | icon-tiger |
| `AppIcon/AppIcon.icon/Assets/layer-3-yut.png` | 아이콘 윷가락 | 1024×1024 | 175 KB | N-3.0 | icon-yut |
| `AppIcon/icon-flat-1024.png` | 세 층을 합친 한 장, 투명도 없음 | 1024×1024 | 1.7 MB | 합성 | icon-bg, icon-tiger, icon-yut |

아이콘은 `AppIcon.icon`을 Xcode 프로젝트에 그대로 넣어 쓴다. 어두운 모양과 틴트 모양에서는 한지 층을 숨긴다. Icon Composer 도구로 기본, 다크, 틴트, 투명 모양을 모두 뽑아 60 px에서 확인했다.

## 3D 모델

모두 미터 단위, +Y가 위, 원점은 크기 상자의 중심이다. 실제 물건 크기라서 장면에 맞춰 키워 써도 된다. 재질은 바탕색 텍스처 2048×2048 한 장과 고정된 거칠기 값이다.

| 파일 | 크기 (m, x×y×z) | 삼각형 | 용량 | 축과 면 |
|---|---|---|---|---|
| `Models/yut-stick.usdz` | 0.200 × 0.0243 × 0.0318 | 6,000 | 1.1 MB | 길이 X, 둥근 면 +Y, 평평한 면 −Y |
| `Models/yut-stick-back.usdz` | 위와 같음 (같은 메시) | 6,000 | 1.1 MB | 평평한 면 가운데에 빽도 표시(동그라미와 점) |
| `Models/dice.usdz` | 0.020 × 0.020 × 0.020 | 9,000 | 1.5 MB | +Z 1, −Z 6, −X 2, +X 5, +Y 3, −Y 4 |
| `Models/juryeonggu.usdz` | 0.0461 × 0.0461 × 0.0461 | 7,156 | 939 KB | 사각형 6면은 축 방향, 육각형 8면은 대각선 방향 |

`Models/faces.json`에 면마다 바깥 방향, 중심, 글자의 위쪽 방향이 있다. 결과를 읽을 때와 주령구에 글자를 얹을 때 쓴다. 충돌 모양도 여기 있는 값으로 만든다. 윷가락과 주령구는 `collisionPoints`를 `ShapeResource.generateConvex(from:)`에 넣고, 주사위는 한 변 0.02인 `generateBox`를 쓴다. 윷가락은 앱에서 보이는 모델과 충돌 모양을 함께 72% 두께로 눌러 쓴다(티켓 06). 주령구의 충돌 모양은 열네 면이 고르게 나오도록 육각 면을 0.7 mm 더 깊게 깎아 쓴다(티켓 11). 보이는 메시를 그대로 넣으면 RealityKit이 점을 줄이면서 모서리가 최대 0.3 mm 깎인다. 주령구의 글자는 실물의 전개도대로 놓았다. 전개도와 좌우 확인은 `.scratch/yutpot/research.md`의 '글자의 자리'에 있다.

### 만든 방법

- **윷가락**: Seed3D 3.0, 图生 3D, medium, smooth, detailed. 옆(X 표시 없음), 위(둥근 면), 아래(평평한 면) 세 그림을 넣었다. 길이 방향으로 1.6% 휜 바닥을 곧게 펴고 평평한 면을 한 평면에 맞춘 뒤 50만 개 삼각형을 줄였다.
- **빽도 윷가락**: 같은 메시. 표시가 있는 그림에서 표시 부분만 평평한 면에 입혔다.
- **주사위**: Seed3D 3.0, medium, smooth, detailed. 눈 1~6 그림 여섯 장을 앞 1, 뒤 6, 왼쪽 2, 오른쪽 5, 위 3, 아래 4로 넣었다. 구멍은 모델에 실제로 파여 있다. 나온 텍스처가 너무 어두워 넣었던 그림을 같은 면에 다시 입혔다.
- **주령구**: Seed3D 3.0, high, smooth, standard. 정면 그림 한 장을 여섯 방향에 모두 넣었다. 나온 모양은 14면이 거의 맞았지만 모서리 4곳이 얇게 깎이고 육각형이 약 2도 기울었다. 꼭짓점을 14개 평면에 맞춰 옮겨 바로잡고, 비율은 기록된 면 넓이(사각형 6.25 cm², 육각형 6.265 cm²)에 맞췄다. 꼭짓점 이동은 높이의 평균 3.5%, 최대 11.7%다.

## 소리

효과음은 WAV 44.1 kHz 16비트, 음악은 AAC 160 kbps CAF 48 kHz다. 조용한 앞부분을 잘라 첫 소리가 대개 20 ms(가장 늦은 `land-2`는 36 ms) 안에 난다. 피크는 −2.7 dBTP 이하라서 찢어지지 않는다.

| 파일 | 쓰임 | 길이 | 피크 dBTP | 용량 | 원본 |
|---|---|---|---|---|---|
| `Sounds/clack-1.wav` | 나무 부딪힘 | 0.09 s | -2.8 | 8 KB | knocks-1 |
| `Sounds/clack-2.wav` | 나무 부딪힘 | 0.08 s | -3.0 | 7 KB | knocks-1 |
| `Sounds/clack-3.wav` | 나무 부딪힘 | 0.09 s | -2.7 | 8 KB | knocks-1 |
| `Sounds/clack-4.wav` | 나무 부딪힘, 낮음 | 0.17 s | -2.9 | 15 KB | clack-a |
| `Sounds/clack-5.wav` | 나무 부딪힘, 밝음 | 0.13 s | -2.9 | 11 KB | clack-h |
| `Sounds/clack-6.wav` | 나무 부딪힘, 잔튐 있음 | 0.67 s | -3.0 | 59 KB | knocks-2 |
| `Sounds/mat-1.wav` | 멍석에 떨어짐 | 0.88 s | -4.0 | 78 KB | knocks-3 |
| `Sounds/mat-2.wav` | 멍석에 떨어짐 | 0.52 s | -4.0 | 46 KB | knocks-3 |
| `Sounds/land-1.wav` | 윷 여러 개 착지 | 1.44 s | -2.8 | 127 KB | land-1 |
| `Sounds/land-2.wav` | 윷 여러 개 착지, 짧음 | 0.46 s | -3.0 | 41 KB | sticks-land-1 |
| `Sounds/throw-1.wav` | 던지기 | 0.35 s | -8.0 | 31 KB | throw-1 |
| `Sounds/throw-2.wav` | 던지기 | 0.29 s | -8.0 | 26 KB | throw-2 |
| `Sounds/capture.wav` | 말 잡기, 꽹과리 | 1.36 s | -4.0 | 120 KB | capture-1 |
| `Sounds/win.wav` | 승리, 사물놀이 | 4.68 s | -2.8 | 825 KB | win-1 |
| `Sounds/dice-1.wav` | 주사위 | 0.80 s | -3.9 | 71 KB | dice-land-1 |
| `Sounds/dice-2.wav` | 주사위 | 0.60 s | -4.0 | 53 KB | dice-land-2 |
| `Sounds/juryeonggu-1.wav` | 주령구 구르기 | 2.09 s | -3.0 | 184 KB | bigdice-1 |
| `Sounds/chime.wav` | 윷이 멈출 때, 풍경 | 2.8 s | -3.5 (샘플) | 247 KB | chime |
| `Sounds/jing.wav` | 이겼을 때, 징 | 4.7 s | -3.5 (샘플) | 415 KB | jing |
| `Sounds/bgm.caf` | 배경 음악, 반복 | 64.01 s | -6.1 | 1.3 MB | bgm |

`bgm.caf`는 처음부터 끝까지 그대로 반복한다. 90초 곡에서 가락이 되풀이되는 두 지점(10.5초와 74.5초)을 찾아 1.2초 겹쳐 이었다. 평균 음량은 −19.6 LUFS다. `AVAudioFile`처럼 앞뒤 여분 표본을 처리하는 방식으로 재생해야 틈이 없다.

## 프롬프트

### 그림 (即梦)

**floor** (Seedream 5.5, 9:16, 2K)

> Seamless flat texture photo of a Korean hanok daecheong floor (urimulmaru) seen from exactly above with no perspective: short dark pine boards fitted at right angles between long beams, hand-planed, warm brown, soft even light, faint shadow of a Korean lattice door in one upper corner. Nothing on the floor. Not a Japanese floor. No text.

**mat** (Seedream 5.5, 1:1, 2K, 투명 배경)

> One round Korean meongseok straw mat seen from exactly above with no perspective, perfectly circular, hand-woven from thick twisted rice straw in a visible spiral, natural golden straw colour, soft even light. Isolated on a transparent background, no shadow, no text.

**hanji** (Seedream 5.5, 1:1, 2K, 투명 배경)

> One sheet of thick aged Korean hanji paper seen from exactly above, warm cream colour, visible mulberry fibres, softly torn deckled edges, completely blank, evenly lit. No writing, no lines, no drawing, no shadow.

**ring-small** (Seedream 5.5, 1:1, 2K, 투명 배경)

> A single perfectly centred circle painted with one confident stroke of black Korean ink brush, dry brush texture, even medium thickness, empty inside. Isolated on a transparent background, nothing else, no text.

**ring-large** (Seedream 5.5, 1:1, 2K, 투명 배경)

> A single perfectly centred thick circle painted with black Korean ink brush, with a small solid round dot of cinnabar red mineral pigment exactly in the middle, dry brush texture. Isolated on a transparent background, nothing else, no text.

**ink-line** (Seedream 5.5, 21:9, 2K, 투명 배경)

> A single perfectly straight horizontal stroke of black Korean ink brush spanning the full width, even medium thickness, light dry brush texture at both ends. Isolated on a transparent background, nothing else, no text.

**pieces** (N-3.0, 1:1, 2K)

> Using the painting style of the reference, draw four round wooden game tokens seen from exactly above in a neat two by two grid with wide equal gaps. Each has a thin dark wood rim and a flat hanji disc in one solid obangsaek colour with one Joseon minhwa animal large and centred: top left a friendly red-orange tiger on red, top right a black and white magpie on blue, bottom left a white rabbit on yellow, bottom right a green turtle on black. Bold simple shapes that stay readable at very small size, few background details. Plain flat white background, no shadows, no text.

**victory** (Seedream 5.5, 9:16, 2K)

> Korean Joseon folk painting in the authentic kkachi horangi (hojakdo) minhwa tradition, by an anonymous village painter: a goofy, cross-eyed, grinning tiger with big round yellow eyes, a clumsy fat body and a playfully curled tail sits proudly under one simple pine branch, a cheeky magpie on the branch laughing with it. Naive flat perspective, bold simple outlines, flat mineral pigments, humorous and warm. Plain aged hanji background with only a small red sun, no landscape, no mountains, no swirling clouds. Large calm empty area in the lower third. Not Chinese landscape painting, not realistic, no necklace, no text, no seal.

**fortune** (N-3.0, 9:16, 2K)

> Use the reference only for its painting style: authentic Korean Joseon minhwa folk painting on plain aged hanji. New Year fortune scene for a phone screen: in the top quarter, a persimmon branch with a few orange persimmons, one cheerful Korean magpie sitting on it, a red sun at the left and a pale yellow moon at the right. At the bottom edge, two embroidered Korean bokjumeoni lucky silk pouches with tasselled knotted cords (one red, one blue) and a small white rabbit looking up at the sky. The whole middle half of the picture is empty hanji paper for text. No tiger, no mountains, no clouds, no waves, no cranes, no text, no letters on the pouches, no seal.

**guide-1** (N-3.0, 1:1, 2K)

> Use the reference only for its painting style: authentic Korean Joseon minhwa folk painting, bold simple black ink outlines, flat mineral pigments, naive and warm. Clean instructional picture for a phone app, one clear idea, large subject centred, plain warm cream hanji paper background with nothing else on it. Any arm wears a Korean hanbok sleeve with saekdong stripes (red, yellow, blue, green, white bands) and a white cuff. Not Japanese, not Chinese. No tiger, no bird, no tree, no sun, no text, no letters, no numbers, no logo, no seal. Picture: two hands taking a pair of small white wireless earbuds with short stems out of an open small rounded white charging case, next to an upright smartphone with a blank plain screen; three small curved ink lines pass from the earbuds to the phone to show they are connected.

**guide-2** (N-3.0, 1:1, 2K)

> Use the reference only for its painting style: authentic Korean Joseon minhwa folk painting, bold simple black ink outlines, flat mineral pigments, naive and warm. Clean instructional picture for a phone app, one clear idea, large subject centred, plain warm cream hanji paper background with nothing else on it. Any arm wears a Korean hanbok sleeve with saekdong stripes (red, yellow, blue, green, white bands) and a white cuff. Not Japanese, not Chinese. No tiger, no bird, no tree, no sun, no text, no letters, no numbers, no logo, no seal. Picture: one large upright smartphone seen from the front. Its screen shows a very simple settings list of four plain rounded rows without any writing; the second row is highlighted in yellow and has one toggle switch that is turned OFF: grey track, white round knob on the LEFT end. An index finger points at that switch. One small white wireless earbud with a short stem rests beside the phone.

**guide-3** (N-3.0, 1:1, 2K)

> Use the reference only for its painting style: authentic Korean Joseon minhwa folk painting, bold simple black ink outlines, flat mineral pigments, naive and warm. Clean instructional picture for a phone app, one clear idea, large subject centred, plain warm cream hanji paper background with nothing else on it. Any arm wears a Korean hanbok sleeve with saekdong stripes (red, yellow, blue, green, white bands) and a white cuff. Not Japanese, not Chinese. No tiger, no bird, no tree, no sun, no text, no letters, no numbers, no logo, no seal. Picture: one hand holding a single small white wireless earbud with a short stem between thumb and index finger and gently shaking it from side to side; two pairs of simple curved ink motion lines on the left and right of the earbud.

**guide-4** (N-3.0, 1:1, 2K, 처음 만든 한쪽 그림을 참고 그림으로)

> Keep the reference picture exactly the same: same Korean hanbok sleeve with saekdong stripes, same open hand, same cushion and quilt, same hanji paper, same ink outlines and colours. Only one change: instead of one earbud there are exactly TWO small white wireless earbuds with short stems, a left one and a right one, falling together side by side and slightly turned, just above the pillow, each with its own short low dotted ink arc coming from the open palm. No other earbuds, no text, no logo, no seal.

**guide-shake** (N-3.0, 1:1, 2K)

> Use the reference only for its painting style: authentic Korean Joseon minhwa folk painting, bold simple black ink outlines, flat mineral pigments, naive and warm. Clean instructional picture for a phone app, one clear idea, large subject centred, plain warm cream hanji paper background with nothing else on it. Any arm wears a Korean hanbok sleeve with saekdong stripes (red, yellow, blue, green, white bands) and a white cuff. Not Japanese, not Chinese. No tiger, no bird, no tree, no sun, no text, no letters, no numbers, no logo, no seal. Picture: one hand firmly holding an upright smartphone with a blank plain screen and shaking it from side to side; bold simple curved ink motion lines on both sides of the phone. No earbuds.

**buds** (N-3.0, 16:9, 2K, 투명 배경)

> Use the reference only for its painting style: bold black ink outlines and flat mineral pigments. A pair of small white wireless in-ear earbuds with short stems, seen from the front, standing upright side by side with a wide gap: the left one and the right one are exact mirror images of each other, ear tips facing inward to the middle. Isolated on a transparent background, no shadow, no text, no letters, no hands, nothing else.

**icon-bg** (Seedream 5.5, 1:1, 2K)

> Flat full-frame texture of thick Korean hanji paper dyed in one solid deep obangsaek red mineral pigment, subtle mulberry fibres, very even colour and light, edge to edge, no border, no drawing, no text, no shadow.

**icon-tiger** (N-3.0, 1:1, 2K, 투명 배경)

> Using the painting style and the tiger of the reference, draw only the front-facing head of the same goofy Korean minhwa folk tiger, perfectly symmetrical, very big round yellow eyes slightly crossed, bold black stripes, thick simple black ink outline, flat orange and white pigments, wide closed grinning mouth line low on the face. Extremely simple bold shapes that stay readable at tiny size. Isolated on a transparent background, centred, no body, no text, no shadow, nothing else.

**icon-yut** (N-3.0, 16:9, 2K, 투명 배경)

> Draw the wooden Korean yut stick of the second picture in the painting style of the first picture: thick simple black ink outline, flat pale cream wood colour with only a few brown brush lines, three bold black X marks in the middle. Same horizontal position and same tapered rounded shape. Extremely simple and bold so that it stays readable at tiny size. Isolated on a transparent background, no tiger, no text, no shadow, nothing else.

**stick-top** (N-3.0, 16:9, 2K, 3D용 그림)

> Keep exactly the same wooden yut stick material as the reference: pale birch wood and birch bark with three burnt X marks. The stick is a true half-cylinder, a log split lengthwise in half: its cross-section is a half circle, twice as wide as it is high, with gently tapered ends. Orthographic product view, stick lying horizontally and filling the width, even soft light, plain white background, no shadow, no text. View from directly above the rounded bark side. Only bark and the three X marks are visible, no flat wood face.

**stick-bottom** (N-3.0, 16:9, 2K, 3D용 그림)

> Keep exactly the same wooden yut stick material as the reference: pale birch wood and birch bark with three burnt X marks. The stick is a true half-cylinder, a log split lengthwise in half: its cross-section is a half circle, twice as wide as it is high, with gently tapered ends. Orthographic product view, stick lying horizontally and filling the width, even soft light, plain white background, no shadow, no text. View from directly above the flat split side. Only the completely flat pale wood face is visible, no bark and no X marks.

**stick-side** (N-3.0, 16:9, 2K, 3D용 그림)

> Keep exactly the same wooden yut stick material as the reference: pale birch wood and birch bark with three burnt X marks. The stick is a true half-cylinder, a log split lengthwise in half: its cross-section is a half circle, twice as wide as it is high, with gently tapered ends. Orthographic product view, stick lying horizontally and filling the width, even soft light, plain white background, no shadow, no text. View exactly from the side at table height, flat face down on the table: a straight flat bottom edge and a low domed bark profile on top.

**stick-side-plain** (N-3.0, 16:9, 2K, 3D용 그림)

> Keep the reference exactly the same: same stick, same side view, same size and position, same birch bark, same straight flat bottom edge, same plain white background. Remove the three burnt X marks completely and continue the plain birch bark there. No X marks, no marks, no text.

**stick-bottom-back (빽도)** (N-3.0, 16:9, 2K, 3D용 그림)

> Keep the reference exactly the same: same stick, same position, same size, same flat pale wood face, same plain white background. Only add one mark burnt into the exact middle of the flat wood face with a hot iron: a single bold dark brown ring with a solid dot in its centre, about two thirds as wide as the stick is high, with slight scorching around the edge. No other marks, no X marks, no text.

**dice-1** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly ONE pip, larger than usual and stained cinnabar red, in the exact centre.

**dice-2** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly TWO pips, one near the top left corner and one near the bottom right corner.

**dice-3** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly THREE pips on one diagonal line: top left, exact centre, bottom right.

**dice-4** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly FOUR pips, one near each corner, nothing in the middle.

**dice-5** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly FIVE pips: one near each corner and one in the exact centre.

**dice-6** (N-3.0, 1:1, 2K, 3D용 그림)

> One face of a wooden six-sided game die, photographed straight on with no perspective and filling the whole square frame edge to edge: smooth hand-planed pale Korean birch wood with fine grain, even soft light, no background visible, no border, no shadow, no text. The pips are perfectly round shallow drilled holes stained dark walnut brown, crisp and all the same size. There are exactly SIX pips in two vertical columns of three, left column and right column, nothing in the middle.

**juryeonggu** (N-3.0, 1:1, 2K, 3D용 그림. 여섯 방향에 넣기 전에 45도 돌려 사각형이 마름모로 보이게 했다)

> Studio product photo for 3D modelling of a truncated octahedron carved from solid dark oak: a 14-faced solid. It has exactly two kinds of faces: six squares and eight hexagons. Every square face is surrounded on all four sides by hexagons, and two squares never touch each other. At every corner exactly one square and two hexagons meet. There are no octagons, no triangles and no rectangles. View: one square face turned slightly toward the camera with its four neighbouring hexagons clearly visible. Crisp flat faces, thin slightly rounded edges, all edges the same length, blank faces without carving, text or marks. Whole object visible and centred, even soft light, plain white background.

참고 그림: 안내, 윷점, 아이콘 호랑이, 이어폰은 승리 화면 그림을 화풍 참고로 넣었다. 빽도 그림은 윷가락 아래 그림을, 아이콘 윷가락은 아이콘 호랑이와 윷가락 위 그림을 넣었다.

### 효과음 (ElevenLabs, eleven_text_to_sound_v2)

- **knocks-1** (6초, prompt_influence 0.6): Two thick birch wood sticks struck together, separate single hard clacks with about half a second of silence between each, dry close-mic foley, no reverb, no music
- **clack-a** (1.0초, prompt_influence 0.6): wooden stick hits wooden stick, single sharp clack, dry, close mic
- **clack-h** (1.0초, prompt_influence 0.6): light wooden chopstick tick, single, dry close mic
- **knocks-2** (6초, prompt_influence 0.6): Wooden yut sticks dropped one at a time onto a wooden floor, separate single knocks with silence in between, dry close-mic foley, no reverb, no music
- **knocks-3** (6초, prompt_influence 0.6): Wooden sticks dropped one at a time onto a straw mat, separate soft muted woody thuds with silence in between, dry close-mic foley, no reverb, no music
- **land-1** (2.5초, prompt_influence 0.6): A handful of four short heavy wooden sticks thrown onto a wooden floor, clattering tumble then stop, dry close-mic foley, no reverb
- **sticks-land-1** (1.6초, prompt_influence 0.55): Dry close-up studio recording, no reverb, no music, no voice, silent background. Four short wooden yut sticks tossed together land on a straw mat and clatter for a moment, then stop.
- **throw-1** (0.8초, prompt_influence 0.55): Dry close-up studio recording, no reverb, no music, no voice, silent background. Short light whoosh of a hand tossing small wooden sticks into the air, soft fabric sleeve movement, no impact.
- **throw-2** (0.8초, prompt_influence 0.55): Dry close-up studio recording, no reverb, no music, no voice, silent background. Short light whoosh of a hand tossing small wooden sticks into the air, soft fabric sleeve movement, no impact.
- **capture-1** (1.4초, prompt_influence 0.55): Playful board game capture sound: a wooden game token knocks another token away, followed by one quick bright hit on a small Korean kkwaenggwari gong. Dry, short, no voice, no melody.
- **win-1** (5초, prompt_influence 0.55): Short joyful Korean samulnori victory flourish: janggu and buk drum roll, bright kkwaenggwari gong accents, ending on one resonant jing gong hit that fades out completely. No voice, no crowd.
- **dice-land-1** (1.3초, prompt_influence 0.55): Dry close-up studio recording, no reverb, no music, no voice, silent background. One small wooden die rolls a few tumbles on a wooden table and stops.
- **dice-land-2** (1.3초, prompt_influence 0.55): Dry close-up studio recording, no reverb, no music, no voice, silent background. One small wooden die rolls a few tumbles on a wooden table and stops.
- **bigdice-1** (2.5초, prompt_influence 0.6): Heavy solid wooden ball with flat faces tumbling and coming to rest on a wooden table, dry close-mic foley

### 음악 (ElevenLabs, music_v2, 90초, 연주만)

> Calm, warm background music for a Korean family board game on New Year's Day. Traditional Korean instruments only: gentle gayageum plucking a simple pentatonic gyemyeonjo-free, bright pyeongjo melody, soft daegeum bamboo flute long tones, light janggu keeping a slow relaxed semachi 9/8 jangdan. Sparse, quiet, steady dynamics from start to finish, no intro, no build-up, no ending, no crescendo, suitable for looping. Not Japanese koto, not Chinese guzheng or erhu, no synth, no drums kit, no vocals.

## 달밤 그림의 프롬프트 (2026-12-25)

모두 N-3.0, 2K. 처음 시안(쪽빛 종이에 금선으로 그린 첫 화면, 달빛이 드는 대청마루)을 참고 그림으로 썼다.

**home-night**

> Same painting style, same indigo paper, same gold line tiger, pine, five mountain peaks, waterfalls, red sun at the left and white full moon at the right as the reference, recomposed as a wide header picture: the scene fills only the middle band of the square; the upper 40 percent is completely empty deep indigo sky without any stars, constellations or clouds; the lowest 15 percent dissolves softly into plain empty indigo paper. The tiger sits clearly visible in the middle right. Style: Goryeo dynasty Korean illuminated sutra painting (gamji geumni): deep indigo-dyed mulberry paper, drawn only in fine lines of real gold with a little silver ink, solemn, quiet, mystical. Authentic Korean, not Japanese, not Chinese. No text, no letters, no characters, no numbers, no seal.

**indigo**

> Flat full-frame texture of one sheet of thick Korean hanji mulberry paper dyed very deep indigo blue, subtle long fibres, perfectly even colour and light edge to edge, no vignette, no drawing, no gold, no border, no text, no shadow.

**sheet-night**

> One square sheet of thick Korean hanji mulberry paper dyed very deep indigo blue, seen straight from above, lying flat, all four edges softly hand-torn with pale fibres and a very thin worn line of gold leaf along the torn edge. The surface inside is plain and perfectly even, no drawing, no text. The sheet fills the frame almost to the borders. Isolated on a transparent background, no shadow.

**ring**

> One single perfectly round thin ring hand-painted with real gold ink by a fine brush, slightly uneven worn gold line, with one tiny bright gold dot star exactly in its centre. Empty inside otherwise. The ring fills 90 percent of the frame, exactly centred. Isolated on a transparent background, no paper, no glow, no shadow, no text.

**corner**

> Two concentric perfectly round rings hand-painted with real gold ink by a fine brush, the outer ring bold, the inner ring thin and close to it, slightly uneven worn gold, with one small eight-petalled gold lotus flower exactly in the centre, plain and simple. The outer ring fills 92 percent of the frame, exactly centred. Isolated on a transparent background, no paper, no glow, no shadow, no text.

**pole-star**

> A radiant round medallion for the pole star, hand-painted with real gold ink and a little silver by a fine brush: a bold outer ring, many very fine short rays between the outer ring and a thin inner ring, and one bright round gold star disc exactly in the centre. Korean Goryeo style, simple, readable when very small, perfectly symmetrical, exactly centred, fills 92 percent of the frame. Isolated on a transparent background, no paper, no shadow, no text.

**gold-line**

> One single straight horizontal brush line of real gold ink, thin and even with slightly worn edges, running through the exact middle of the frame from the left side to the right side, same thickness everywhere. Isolated on a transparent background, nothing else, no glow, no shadow, no text.

**star**

> One single small round star as drawn on old Korean star charts: a solid round dot of real gold leaf with a soft faint gold halo, exactly centred, the dot takes 45 percent of the frame width. No rays, no points. Isolated on a transparent background, nothing else, no text.

**floor-night**

> Keep the reference exactly: same old dark polished hanok floorboards, same cool moonlight pattern through the lattice door, same small brass candle holder with a lit candle at the upper left, same thin wisp of incense smoke, same view from above. Remove the straw mat and all the wooden sticks completely, so the floor is empty and continues naturally. No text.

**victory-night**

> Same painting style, same indigo paper and gold lines as the reference. New picture for the end of a won game: a joyful grinning Korean folk tiger sitting upright, large in the middle of the upper two thirds, its fur in gold and warm orange, big round friendly eyes; a cheerful Korean magpie on a pine branch at the upper left, a big silver full moon behind the tiger, fine gold auspicious clouds and scattered tiny gold petals. The lowest third is completely empty plain indigo paper. Style: Goryeo dynasty Korean illuminated sutra painting (gamji geumni): deep indigo-dyed mulberry paper, drawn only in fine lines of real gold with a little silver ink, solemn, quiet, mystical. Authentic Korean, not Japanese, not Chinese. No text, no letters, no characters, no numbers, no seal.

**fortune-night**

> Same painting style, same indigo paper and gold lines as the reference. New Year fortune scene: in the top third a persimmon branch in gold line with a few softly orange persimmons and one cheerful Korean magpie on it, a red sun at the left and a silver full moon at the right. At the very bottom edge two embroidered Korean bokjumeoni lucky silk pouches with tasselled knotted cords drawn in gold with a little red and blue, and a small silver-white rabbit looking up. The whole middle half is completely empty plain even indigo paper. Style: Goryeo dynasty Korean illuminated sutra painting (gamji geumni): deep indigo-dyed mulberry paper, drawn only in fine lines of real gold with a little silver ink, solemn, quiet, mystical. Authentic Korean, not Japanese, not Chinese. No text, no letters, no characters, no numbers, no seal.

**icon-tiger (밤)**

> Only the front-facing head of a goofy friendly Korean minhwa folk tiger drawn in bold simple lines of bright real gold, perfectly symmetrical, very big round eyes filled with pale gold, bold gold stripes, fur between the lines warm orange, wide closed grin. Extremely simple bold shapes that stay readable at tiny size. Isolated on a transparent background, centred, no body, no text, no shadow, nothing else.

## 글꼴

화면 제목과 서가의 글에만 쓴다. 한 낱말 안에서 글꼴이 섞이지 않도록 언어마다 그 언어의 글자를 모두 가진 글꼴을 쓴다. 모두 SIL Open Font License 1.1이고, 조건은 같은 폴더의 `*-OFL.txt`에 있다.

| 파일 | 언어 |
|---|---|
| `YeonSung-Regular.ttf` 배달의민족 연성체 | 한국어, 영어, 인도네시아어 |
| `Charm-Bold.ttf` | 스페인어, 프랑스어, 독일어, 베트남어 |
| `YujiSyuku-Regular.ttf` | 일본어 |
| `MaShanZheng-Regular.ttf` | 중국어 간체 |
| `LXGWWenKaiTC-Bold.ttf` | 중국어 번체 |

간체 글꼴에서는 숫자도 뺐다. 4가 9처럼 보여서 숫자는 시스템 글꼴로 나온다. 일본어와 중국어 글꼴은 앱의 글에 나오는 글자만 남겼다(`pyftsubset --text-file`). **그 언어의 글을 고쳐 새 글자가 생기면 원본 글꼴에서 다시 잘라야 한다.** 그러지 않으면 그 글자만 시스템 글꼴로 나온다. 원본은 Google Fonts에 있다.

## 서가와 그림자극 (2026-12-25)

모두 N-3.0, 2K. `Images/Library`에 책장, 책 표지 네 색, 무대가 있고, `Images/Puppets`에 인형이 있다(720×720 HEIC, 투명 배경). 인형은 여러 책이 나눠 쓴다. 어느 장면에 무엇이 나오는지는 `YutPot/Library/Book.swift`에 있다.

**shelf**

> Straight frontal view of an empty Korean Joseon chaekgado bookshelf seen exactly from the front with no perspective: dark indigo lacquered wooden shelf filling the whole frame edge to edge, exactly four horizontal shelf boards evenly spaced, thin gold line ornament along the front edge of every board and of the two side posts, the back wall of the shelf is very deep indigo hanji paper, softly lit by warm candlelight from the left. Completely empty shelves, no books, no objects. No text, no letters.

**books**

> Four traditional Korean Joseon thread-bound books (seonjangbon), standing upright, front covers facing the viewer straight on, arranged in a two by two grid with wide empty gaps, all exactly the same size, portrait format: top left cover dyed indigo blue, top right cover cinnabar red, bottom left cover warm ochre yellow, bottom right cover pine green. Each cover has five stitches of thread along the RIGHT edge, a subtle embossed lattice pattern, and one long narrow blank cream paper title strip at the upper left, completely empty without any writing. Thin gold edges. Isolated on a transparent background, no shadow, no text, no letters.

**stage**

> The empty screen of a Korean shadow theatre at night, frontal view, filling the frame: one large sheet of handmade hanji mulberry paper lit from behind by a warm lantern, glowing amber in the middle and falling off to deep indigo blue darkness at all edges, visible long paper fibres; along the very bottom a low silhouette of layered cut-paper hills and grass in dark indigo; at the top left and right corners cut-paper clouds in dark indigo with thin gold edges. The middle is completely empty. No figures, no text.

**인형 공통**

> Korean traditional shadow play puppet made of cut translucent hanji mulberry paper and thin leather, seen from the side, delicate cut-out patterns through which warm light shines, dyed in deep obangsaek colours (indigo, cinnabar, ochre, pine green, ink black) with thin gold edges, visible jointed parts with small round rivets, handmade paper fibres. Authentic Korean folk style, not Chinese, not Japanese. Whole figure visible, isolated on a transparent background, no stick, no shadow, no text, no letters, no characters. Figure: …

| 인형 | Figure |
|---|---|
| `broom` | a worn old Korean straw hand broom standing upright. |
| `buddha` | a seated Korean Goryeo style Buddha drawn only in fine gold lines on dark indigo paper cut to the outline, calm, halo behind the head. |
| `carp` | a big leaping carp with curved body, mouth open towards the left. |
| `chime` | a small bronze Korean temple wind chime bell with a flat metal fish hanging below it on a chain. |
| `crane` | a white red-crowned crane flying with spread wings, facing left. |
| `dancer` | a Silla kingdom Korean noblewoman dancing with long flowing sleeves, one foot lifted, facing left. |
| `deer` | a Korean sika deer with antlers, head lowered as if to butt, facing right. |
| `die` | 앱의 3D 주령구를 찍은 그림을 본으로 다시 그렸다. "Keep exactly the same solid shape, edges, corners, viewing angle and outline as the reference: a die whose faces are only squares and hexagons. Redraw it as a Korean traditional shadow play puppet made of cut translucent hanji mulberry paper: every face a flat panel of dyed paper in deep obangsaek colours (indigo, cinnabar, ochre, pine green), each with a delicate cut-out Korean lattice pattern through which warm light shines, thin gold edges along all the edges of the die. No pentagons. No text, no letters, no characters." |
| `digger` | a modern Korean archaeologist in a sun hat kneeling and brushing the ground with a small brush, facing left. |
| `dog` | a lively Korean jindo-like village dog with curled tail walking to the right. |
| `dokkaebi` | a big friendly Korean dokkaebi goblin, man-shaped, wild shaggy hair, bare feet, simple Korean peasant clothes, no horns, no fangs, grinning, arms stretched out to wrestle, facing left. |
| `dragon` | a long Korean dragon with four clawed feet, flying in curves, mouth open towards the right. |
| `eave` | the upturned corner of a Korean temple roof with tiles and painted dancheong rafters, reaching in from the left. |
| `flame` | one single blue will-o-the-wisp flame, soft and teardrop shaped, glowing. |
| `goldbowl` | a small dish of liquid gold with a fine writing brush resting across it. |
| `gong` | a large Korean jing gong: one solid shallow round pan of hammered yellow bronze with a turned rim, seen from the front, perfectly plain surface with only soft hammer marks and two faint circles, no holes, no pattern, no flowers, hanging from a simple loop of white cotton cord. |
| `horse` | a galloping Korean horse with flying mane and saddle cloth, running to the right. |
| `lantern` | a Korean yeondeung lotus lantern for Buddha's Birthday: a round flower of many overlapping pale pink hanji paper petals with green paper leaves at its base, glowing softly from inside, hanging from one plain thin string. No knots, no tassels, no red ribs, no metal. |
| `laugher` | a round-bellied Silla kingdom Korean nobleman laughing out loud with his head thrown back, holding an empty bowl. |
| `magpie` | a Korean magpie, black and white with a long tail, wings half open, beak open, facing left. |
| `manseok` | a simple old Korean string puppet carved from plain pale unpainted wood: a bald monk with a kind round face, no hat, no crown, bare wooden body with round joints at shoulders, elbows, hips and knees, seen from the front, both hands beating on his chest, one knee raised high, four thin strings going straight up from hands and feet. |
| `monk` | a Korean Buddhist monk with shaved head in a grey robe and brown kasa sitting at a low plain wooden desk, writing with a fine brush in shining gold on a long scroll of very dark indigo blue paper that runs over the desk and hangs down in front, thin vertical gold ruled lines on the blue paper, facing left. The paper is dark blue, not white. |
| `moon` | a large full moon disc of glowing silver-white paper with soft cut cloud patterns, perfectly round. |
| `mother` | a Korean mother in hanbok kneeling with open arms and a small child running into her arms. |
| `mouse` | a small mouse sitting upright beside a heap of grain, holding a grain. |
| `oldbook` | 책 표지 그림(books)의 파란 책을 잘라 썼다. |
| `ox` | a strong brown Korean hanwoo ox with a rope through its nose walking to the right. |
| `peaks` | five mountain peaks in a row, the middle one tallest, two waterfalls between them, rows of scale-like waves at the bottom, symmetrical, in green and blue, without sun or moon. |
| `pig` | a round black Korean native pig walking to the right. |
| `pine` | an old twisted Korean red pine tree with layered cloud-like needle clusters. |
| `rice` | one tall sheaf of ripe golden rice bending with heavy ears. |
| `rock` | one broad natural granite rock slab standing upright with a large flat smooth empty face turned to the viewer, dark grey, irregular outline, a little grass at its foot. The flat face fills most of the picture. No bowl shape, no hollow, no carving. |
| `scholar` | a Korean Joseon scholar in a white durumagi coat and black gat hat kneeling, both hands raised in front of him with open palms, facing right. |
| `sheep` | a woolly horned sheep walking to the right, wool as cut spiral patterns. |
| `smith` | a Korean smith with rolled-up sleeves and headband swinging a long hammer high, facing right. |
| `soldier` | a Goryeo dynasty Korean foot soldier with helmet and spear marching to the right. |
| `star` | `Images/Board/star.png`와 같은 그림. |
| `stick` | 아이콘의 윷가락 그림을 잘라 썼다. |
| `sun` | a red sun disc of glowing cinnabar paper with a thin gold rim, perfectly round. |
| `sutra` | a long unrolled scroll of deep indigo paper with thin gold ruled lines and a gold lotus scroll border, no writing. |
| `throne` | an empty red and gold Joseon royal throne seen from the front, no person. |
| `thrower` | a cheerful Korean villager in white hanbok sitting on the ground, one arm swung high after throwing, facing right. |
| `tiger` | a funny Korean minhwa folk tiger sitting, crossed big round eyes and a silly grin, looking up, facing right. |
| `traveler` | a Korean Joseon traveler with a bundle on his back and a straw hat, arms stretched out to wrestle, facing right. |
