"""App Store 글 1.0. 실행하면 글자 수와 금지어를 검사하고 listing.json을 만든다.
이름 30, 부제 30, 프로모션 170, 키워드 100, 설명 4000자."""
import json, pathlib, re
T = {}
T["ko"] = dict(name="윷팟", subtitle="던져서 노는 달밤의 윷놀이",
keywords="윷,윷점,윷판,민속놀이,설날,명절,보드게임,전통놀이,주령구,도깨비,주사위,운세,가족게임,벌칙",
promo="보름달 뜬 한옥 마루에서 윷을 던져요. iPhone을 흔들거나 AirPods을 베개 위로 살짝 던져 보세요.",
description="""달밤의 한옥 마루, 촛불 아래에서 윷을 던져요. 말은 북극성을 가운데 둔 밤하늘 윷판 위를 걸어요.

던지는 방법은 세 가지
• iPhone을 흔들어요
• 버튼을 눌러요
• AirPods을 베개나 이불 위로 살짝 던져요 (AirPods 3 이후 모델, AirPods Pro)

윷놀이
• 도깨비(컴퓨터)와 홀로 겨루거나 iPhone 한 대로 2~4편이 둘러앉아 놀아요
• 잡기, 업기, 지름길에 빽도까지 있어요. 빽도는 끌 수 있어요
• 시간이 없을 때는 말 두 개로 빠른 판을 벌여요

놀이 보따리
• 윷만 따로 던지거나 주사위를 1~6개 굴려요
• 신라의 14면 주사위 주령구도 있어요. 술 대신 온 가족이 함께할 벌칙을 새로 지었어요

윷점
• 윷을 세 번 던져 예순네 가지 점괘 가운데 하나를 펼쳐요. 재미로 보는 운세예요

서가
• 책을 펼치면 한지 그림자극이 시작돼요. 윷판과 별, 도깨비, 까치와 호랑이, 일월오봉도 등 열한 가지 이야기에 출처를 함께 적었어요

로그인이 없고 인터넷 없이도 모두 할 수 있어요. 지난 판과 윷점은 iPhone에만 남고, 사용 기록은 허락할 때만 보내요.

AirPods은 꼭 푹신한 곳에, 한 뼘 높이에서 가볍게 던지세요. AirPods 없이도 모든 놀이를 할 수 있어요.

AirPods과 iPhone은 Apple Inc.의 상표예요.""")
T["en-US"] = dict(name="YutToss", subtitle="A moonlit Korean board game",
keywords="yutnori,yut,yoot,korea,dice,sticks,folk,family,fortune,dokkaebi,goblin,seollal,lunar new year,party",
promo="Throw the yut sticks on a moonlit wooden floor in old Korea. Shake your iPhone, or gently toss your AirPods onto a pillow.",
description="""Sit down by candlelight on the wooden floor of an old Korean house. Throw four yut sticks and walk your pieces across a night sky, around the pole star.

Yutnori is an old Korean game of throwing and chasing that families play at Lunar New Year. The rules take a minute to learn.

Three ways to throw
• Shake your iPhone
• Tap the button
• Gently toss your AirPods onto a pillow or blanket (AirPods 3 and later, and AirPods Pro)

Yutnori
• Play alone against a dokkaebi, a Korean goblin played by the computer, or gather 2 to 4 teams around one iPhone
• Catch rivals, ride together and take the shortcuts
• Short on time? Play with two pieces each

Bag of Games
• Throw the yut sticks on their own, or roll one to six dice
• Roll the juryeonggu, a 14-sided party die from the ancient kingdom of Silla. We wrote new dares for it that the whole family can do

Yut Fortune
• Throw three times and open one of 64 old sayings, just for fun

Bookshelf
• Open a book and a shadow play begins, with puppets of Korean paper. Eleven stories tell of the board and the stars, goblins, the magpie and the tiger, and each lists its sources

There is no login, and everything works offline. Your past games and fortunes stay on your iPhone. Usage data is sent only if you allow it.

Always toss AirPods onto something soft, from a hand's length above it. Every game also works without AirPods.

AirPods and iPhone are trademarks of Apple Inc.""")
T["ja"] = dict(name="YutToss", subtitle="月夜に遊ぶ韓国のボードゲーム",
keywords="ユンノリ,ユッノリ,ユッ,すごろく,伝統,昔遊び,正月,旧正月,サイコロ,占い,家族,パーティー,トッケビ,妖怪,影絵,民画",
promo="月明かりの韓屋の板の間でユッを投げましょう。iPhoneを振るか、AirPodsを枕の上にそっと投げてください。",
description="""月夜の韓屋、ろうそくの灯る板の間で、四本のユッを投げます。コマは北極星を囲む夜空の盤を歩きます。

ユンノリは、投げて追いかける韓国の昔ながらの遊びです。旧正月に家族で楽しみます。ルールは1分で覚えられます。

投げ方は三つ
• iPhoneを振る
• ボタンを押す
• AirPodsを枕や布団の上にそっと投げる（AirPods 3以降のモデル、AirPods Pro）

ユンノリ
• 韓国の昔話のいたずら者、トッケビ（コンピュータ）とひとりで勝負。iPhone 1台を囲んで2〜4チームでも遊べます
• 相手をつかまえ、仲間をおんぶし、近道を進みます
• 時間がないときは、コマ2個の短い勝負をどうぞ

あそびの包み
• ユッだけを投げたり、サイコロを1〜6個振ったりできます
• 新羅の14面サイコロ「酒令具」もあります。お酒のかわりに、家族みんなでできるお題を新しく作りました

ユッ占い
• 三回投げると、64の古いことばから一つが出ます。お楽しみの運だめしです

本棚
• 本を開くと、韓紙の影絵芝居が始まります。盤と星、トッケビ、カササギとトラなど11の物語に、出典を添えました

ログインはいりません。インターネットがなくても、すべて遊べます。これまでの勝負と占いはiPhoneの中だけに残り、使用データは許可したときだけ送ります。

AirPodsは必ずやわらかいものの上に、手のひらひとつ分の高さからそっと投げてください。AirPodsがなくても、すべての遊びができます。

AirPodsとiPhoneはApple Inc.の商標です。""")
T["zh-Hans"] = dict(name="YutToss", subtitle="月夜下的韩国传统棋盘游戏",
keywords="尤茨,掷柶,桌游,民俗,飞行棋,跑棋,春节,新年,骰子,家庭,聚会,鬼怪,影子戏,单机,离线",
promo="在月光下的韩屋木地板上掷尤茨。摇一摇 iPhone，或把 AirPods 轻轻抛到枕头上。",
description="""月夜的韩屋里点着蜡烛，你坐在木地板上掷出四根尤茨棒。棋子在夜空棋盘上绕着北极星前行。

尤茨是韩国的传统游戏，边掷边追，家家户户在春节时玩。规则一分钟就能学会。

三种掷法
• 摇一摇 iPhone
• 轻点按钮
• 把 AirPods 轻轻抛到枕头或被子上（AirPods 3 及后续机型、AirPods Pro）

尤茨
• 独自与鬼怪（Dokkaebi，韩国老故事里爱捣蛋的精怪，由电脑扮演）较量，或 2 到 4 队围坐在一台 iPhone 旁
• 抓对手、背同伴、抄近路
• 时间不多？每队用两枚棋子玩一局快的

游戏布包
• 只掷尤茨棒，或掷 1 到 6 颗骰子
• 还有新罗时代的十四面骰子“酒令具”。我们把喝酒换成了全家都能玩的新挑战

尤茨占卜
• 掷三次，翻开 64 句老话中的一句，仅供娱乐

书架
• 翻开书，韩纸影子戏就开演。棋盘与星星、鬼怪、喜鹊与老虎等 11 个故事，都附有出处

无需登录，没有网络也能玩全部内容。以往对局和占卜只留在 iPhone 上，使用数据只在你允许后才会发送。

请务必在柔软物品上方约一个手掌长的高度，轻轻抛下 AirPods。没有 AirPods 也能玩所有游戏。

AirPods 和 iPhone 是 Apple Inc. 的商标。""")
T["zh-Hant"] = dict(name="YutToss", subtitle="月夜下的韓國傳統桌遊",
keywords="擲柶,尤茨,棋盤遊戲,民俗,益智,骰子遊戲,春節,新年,過年,骰子,家庭,聚會,鬼怪,占卜,影子戲,離線",
promo="在月光下的韓屋木地板上擲柶。搖一搖 iPhone，或把 AirPods 輕輕拋到枕頭上。",
description="""月夜的韓屋裡點著蠟燭，你坐在木地板上擲出四根柶棒。棋子在夜空棋盤上繞著北極星前進。

擲柶是韓國的傳統遊戲，邊擲邊追，家家戶戶在春節時玩。規則一分鐘就能學會。

三種擲法
• 搖一搖 iPhone
• 點一下按鈕
• 把 AirPods 輕輕拋到枕頭或棉被上（AirPods 3 及後續機型、AirPods Pro）

擲柶
• 獨自與鬼怪（Dokkaebi，韓國老故事裡愛惡作劇的精怪，由電腦扮演）較量，或 2 到 4 隊圍坐在一部 iPhone 旁
• 抓對手、背同伴、走捷徑
• 時間不多？每隊用兩顆棋子玩一局快的

遊戲布包
• 只擲柶棒，或擲 1 到 6 顆骰子
• 還有新羅時代的十四面骰子「酒令具」。我們把喝酒換成了全家都能玩的新挑戰

擲柶占卜
• 擲三次，翻開 64 句老話中的一句，純屬好玩

書架
• 翻開書，韓紙影子戲就開演。棋盤與星星、鬼怪、喜鵲與老虎等 11 個故事，都附有出處

不必登入，沒有網路也能玩全部內容。過去的對局和占卜只留在 iPhone 上，使用資料只在你允許後才會傳送。

請務必在柔軟物品上方約一個手掌長的高度，輕輕拋下 AirPods。沒有 AirPods 也能玩所有遊戲。

AirPods 和 iPhone 是 Apple Inc. 的商標。""")
ES = """Siéntate a la luz de una vela en el suelo de madera de una antigua casa coreana. Lanza cuatro palitos de yut y lleva tus fichas por un cielo nocturno, alrededor de la estrella polar.

El yutnori es un viejo juego coreano de lanzar y perseguir. Se juega en familia en el Año Nuevo lunar y sus reglas se aprenden en un minuto.

Tres formas de lanzar
• Agita tu iPhone
• Toca el botón
• Lanza tus AirPods con suavidad sobre una almohada o una manta (AirPods 3 y posteriores, y AirPods Pro)

Yutnori
• Juega en solitario contra un dokkaebi, un duende coreano que maneja la máquina, o reúne de 2 a 4 equipos en torno a un iPhone
• Atrapa a tus rivales, lleva a los tuyos a cuestas y toma los atajos
• ¿Tienes poco tiempo? Juega con dos fichas por equipo

Saco de juegos
• Lanza solo los palitos de yut o entre uno y seis dados
• Prueba el juryeonggu, un dado de 14 caras del antiguo reino de Silla. Cambiamos los tragos por retos nuevos para toda la familia

Oráculo yut
• Lanza tres veces y descubre uno de los 64 viejos dichos, solo por diversión

Estantería
• Abre un libro y empieza una función de sombras con títeres de papel coreano. Once historias hablan del tablero y las estrellas, los duendes, la urraca y el tigre, y todas citan sus fuentes

No hace falta iniciar sesión y todo funciona sin conexión. Tus partidas y tus oráculos se quedan en tu iPhone. Los datos de uso solo se envían si lo permites.

Lanza siempre los AirPods sobre algo blando, a un palmo de altura. También puedes jugar a todo sin AirPods.

AirPods y iPhone son marcas comerciales de Apple Inc."""
T["es-ES"] = dict(name="YutToss", subtitle="Un juego coreano bajo la luna",
keywords="yutnori,yut,corea,juego de mesa,tablero,dados,familia,tradicional,oráculo,duende,fiesta,retos",
promo="Lanza los palitos de yut en una vieja casa coreana a la luz de la luna. Agita tu iPhone o lanza tus AirPods con suavidad sobre una almohada.", description=ES)
T["es-MX"] = dict(T["es-ES"], description=ES.replace("una almohada o una manta", "una almohada o una cobija"))
T["fr-FR"] = dict(name="YutToss", subtitle="Jeu coréen au clair de lune",
keywords="yutnori,yut,corée,nouvel an,jeu de société,plateau,dés,famille,tradition,oracle,lutin,soirée,défis",
promo="Lancez les bâtonnets de yut dans une vieille maison coréenne, au clair de lune. Secouez votre iPhone ou lancez vos AirPods en douceur sur un oreiller.",
description="""Installez-vous à la lueur d’une bougie sur le plancher d’une vieille maison coréenne. Lancez quatre bâtonnets de yut et faites avancer vos pions dans un ciel de nuit, autour de l’étoile polaire.

Le yutnori est un vieux jeu coréen de lancer et de poursuite. On y joue en famille au Nouvel An lunaire, et ses règles s’apprennent en une minute.

Trois façons de lancer
• Secouez votre iPhone
• Touchez le bouton
• Lancez vos AirPods en douceur sur un oreiller ou une couverture (AirPods 3 et modèles ultérieurs, AirPods Pro)

Yutnori
• Jouez en solo contre un dokkaebi, un lutin coréen joué par l’ordinateur, ou réunissez 2 à 4 équipes autour d’un iPhone
• Attrapez vos rivaux, laissez vos pions se porter l’un l’autre et prenez les raccourcis
• Peu de temps ? Jouez avec deux pions par équipe

Sac à jeux
• Lancez seulement les bâtonnets de yut, ou bien d’un à six dés
• Essayez le juryeonggu, un dé à 14 faces de l’ancien royaume de Silla. Nous avons remplacé l’alcool par de nouveaux défis pour toute la famille

Oracle du yut
• Lancez trois fois et découvrez l’un des 64 vieux dictons, juste pour s’amuser

Bibliothèque
• Ouvrez un livre et un spectacle d’ombres commence, avec des marionnettes en papier coréen. Onze histoires parlent du plateau et des étoiles, des lutins, de la pie et du tigre, et toutes citent leurs sources

Pas besoin de compte, et tout fonctionne hors ligne. Vos parties et vos oracles restent sur votre iPhone. Les données d’utilisation ne sont envoyées que si vous l’autorisez.

Lancez toujours les AirPods à environ 20 cm au-dessus d’une surface moelleuse. Tous les jeux marchent aussi sans AirPods.

AirPods et iPhone sont des marques d’Apple Inc.""")
T["de-DE"] = dict(name="YutToss", subtitle="Koreas Brettspiel im Mondlicht",
keywords="yutnori,yut,korea,koreanisch,gesellschaftsspiel,würfel,familie,tradition,orakel,kobold,party,neujahr",
promo="Wirf die Yut-Stäbe bei Mondlicht in einem alten koreanischen Haus. Schüttle dein iPhone oder wirf deine AirPods sanft auf ein Kissen.",
description="""Setz dich bei Kerzenlicht auf den Holzboden eines alten koreanischen Hauses. Wirf vier Yut-Stäbe und zieh mit deinen Figuren über einen Nachthimmel, rund um den Polarstern.

Yutnori ist ein altes koreanisches Spiel, bei dem man wirft und einander jagt. Familien spielen es zum Mondneujahr. Die Regeln lernst du in einer Minute.

Drei Arten zu werfen
• Schüttle dein iPhone
• Tipp auf die Taste
• Wirf deine AirPods sanft auf ein Kissen oder eine Decke (AirPods 3 und neuer, AirPods Pro)

Yutnori
• Spiel allein gegen einen Dokkaebi, einen koreanischen Kobold, den der Computer spielt, oder versammle 2 bis 4 Teams um ein iPhone
• Fang deine Gegner, nimm eigene Figuren huckepack und nutze die Abkürzungen
• Wenig Zeit? Spielt mit zwei Figuren pro Team

Spielebeutel
• Wirf nur die Yut-Stäbe oder einen bis sechs Würfel
• Probier das Juryeonggu, einen 14-seitigen Würfel aus dem alten Königreich Silla. Statt Alkohol gibt es neue Aufgaben für die ganze Familie

Yut-Orakel
• Wirf dreimal und schlag einen von 64 alten Sprüchen auf, nur zum Spaß

Bücherregal
• Schlag ein Buch auf, und ein Schattenspiel mit Puppen aus koreanischem Papier beginnt. Elf Geschichten erzählen vom Brett und den Sternen, von Kobolden, von Elster und Tiger, und jede nennt ihre Quellen

Du brauchst kein Konto, und alles läuft ohne Internet. Deine früheren Spiele und Orakel bleiben auf deinem iPhone. Nutzungsdaten werden nur gesendet, wenn du es erlaubst.

Wirf AirPods immer auf etwas Weiches, aus einer Handlänge Höhe. Alle Spiele gehen auch ohne AirPods.

AirPods und iPhone sind Marken von Apple Inc.""")
T["vi"] = dict(name="YutToss", subtitle="Cờ Hàn Quốc dưới ánh trăng",
keywords="yutnori,yut,board game,trò chơi dân gian,xúc xắc,gia đình,tết,bói,yêu tinh,thử thách,nhóm bạn",
promo="Tung thanh yut trên sàn gỗ ngôi nhà Hàn Quốc xưa dưới ánh trăng. Lắc iPhone hoặc tung nhẹ AirPods lên gối.",
description="""Ngồi bên ánh nến trên sàn gỗ của một ngôi nhà Hàn Quốc xưa. Tung bốn thanh yut rồi đưa quân cờ đi qua bầu trời đêm, quanh sao Bắc Cực.

Yutnori là trò chơi cổ của Hàn Quốc, vừa tung yut vừa đuổi bắt nhau. Các gia đình chơi vào dịp Tết Nguyên đán, và chỉ cần một phút là hiểu luật.

Ba cách tung
• Lắc iPhone
• Chạm vào nút
• Tung nhẹ AirPods lên gối hoặc chăn (AirPods 3 trở lên và AirPods Pro)

Yutnori
• Chơi một mình với dokkaebi, yêu tinh Hàn Quốc do máy điều khiển, hoặc quây quần 2 đến 4 đội quanh một chiếc iPhone
• Bắt quân đối thủ, cõng quân mình và đi đường tắt
• Ít thời gian? Mỗi đội chơi với hai quân

Túi trò chơi
• Chỉ tung thanh yut, hoặc gieo từ một đến sáu viên xúc xắc
• Thử juryeonggu, viên xúc xắc 14 mặt của vương quốc Silla cổ. Chúng tôi thay chuyện uống rượu bằng những thử thách mới cho cả nhà

Bói yut
• Tung ba lần và mở một trong 64 câu nói xưa, bói vui thôi nhé

Kệ sách
• Mở sách ra là vở rối bóng bằng giấy Hàn Quốc bắt đầu. Mười một câu chuyện kể về bàn cờ và những vì sao, yêu tinh, ác là và hổ, chuyện nào cũng ghi nguồn

Không cần đăng nhập, không có mạng vẫn chơi được tất cả. Các ván cũ và quẻ bói chỉ nằm trên iPhone của bạn. Dữ liệu sử dụng chỉ được gửi khi bạn cho phép.

Luôn tung AirPods lên chỗ mềm, từ độ cao khoảng một gang tay. Không có AirPods vẫn chơi được mọi trò.

AirPods và iPhone là nhãn hiệu của Apple Inc.""")
T["id"] = dict(name="YutToss", subtitle="Permainan Korea di bawah bulan",
keywords="yutnori,yut,board game,papan,tradisional,dadu,keluarga,ramalan,goblin,imlek,pesta,tantangan,dongeng",
promo="Lempar stik yut di lantai kayu rumah Korea kuno di bawah sinar bulan. Goyangkan iPhone, atau lempar pelan AirPods ke atas bantal.",
description="""Duduklah di bawah cahaya lilin di lantai kayu rumah Korea kuno. Lempar empat stik yut dan jalankan bidakmu melintasi langit malam, mengelilingi Bintang Utara.

Yutnori adalah permainan kuno Korea: melempar stik dan saling mengejar. Keluarga memainkannya saat Tahun Baru Imlek, dan aturannya bisa dipelajari dalam satu menit.

Tiga cara melempar
• Goyangkan iPhone
• Ketuk tombol
• Lempar pelan AirPods ke atas bantal atau selimut (AirPods 3 dan yang lebih baru, serta AirPods Pro)

Yutnori
• Main sendiri melawan dokkaebi, goblin Korea yang dimainkan komputer, atau kumpulkan 2 sampai 4 tim di sekitar satu iPhone
• Tangkap lawan, gendong bidak sendiri, dan ambil jalan pintas
• Waktunya sedikit? Main dengan dua bidak per tim

Kantong Mainan
• Lempar stik yut saja, atau gulirkan satu sampai enam dadu
• Coba juryeonggu, dadu 14 sisi dari kerajaan kuno Silla. Kami mengganti minum arak dengan tantangan baru untuk seluruh keluarga

Ramalan Yut
• Lempar tiga kali dan buka satu dari 64 pepatah lama, hanya untuk seru-seruan

Rak Buku
• Buka sebuah buku, dan teater bayangan dengan boneka kertas Korea dimulai. Sebelas cerita berkisah tentang papan dan bintang, goblin, murai dan harimau, lengkap dengan sumbernya

Tidak perlu login, dan semuanya bisa dimainkan tanpa internet. Riwayat permainan dan ramalanmu hanya tersimpan di iPhone. Data penggunaan hanya dikirim jika kamu mengizinkannya.

Selalu lempar AirPods ke atas benda empuk, dari ketinggian sejengkal. Semua permainan juga bisa dimainkan tanpa AirPods.

AirPods dan iPhone adalah merek dagang Apple Inc.""")
LIMITS = dict(name=30, subtitle=30, promo=170, keywords=100, description=4000)
AD = re.compile(r"광고|\bads?\b|広告|广告|廣告|anuncio|publicidad|publicité|\bpub\b|werbung|quảng cáo|iklan", re.I)
if __name__ == "__main__":
    bad = []
    for lang, texts in T.items():
        assert set(texts) == set(LIMITS), lang
        for key, text in texts.items():
            if len(text) > LIMITS[key]: bad.append((lang, key, len(text)))
            if AD.search(text): bad.append((lang, key, AD.search(text).group()))
            if re.search("[—–]", text): bad.append((lang, key, "dash"))
            if lang != "ko" and re.search("[가-힣]", text): bad.append((lang, key, "hangul"))
        words = texts["keywords"].split(",")
        if len(set(words)) != len(words): bad.append((lang, "keywords", "twice"))
        print(lang, {k: len(v) for k, v in texts.items()}, texts["description"].count("•"))
    print("문제:", bad or "없음")
    pathlib.Path(__file__).with_name("listing.json").write_text(json.dumps(T, ensure_ascii=False, indent=1) + "\n")
