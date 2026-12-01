# الدليل الشامل لمناقشة مشروع Duel Bounce (`simple_pong`)

هذا الملف معمول مخصوص عشان تدخل المناقشة مع الدكتورة وإنت فاهم **كل ملف، وكل كلاس، وكل Widget، وكل سطر** بيعمل إيه وليه مكتوب بالطريقة دي.

## ملخص سريع في 30 ثانية (Cheat Sheet)
| الملف | الدور باختصار |
| --- | --- |
| `main.dart` | تشغيل التطبيق، تحميل `SharedPreferences`، والتنقل بين الشاشات بـ `switch (_screen)` |
| `app_theme.dart` | الألوان (`AppColors`)، الخطوط (`AppTheme`)، وزر الأيقونة (`ArenaIconButton`) |
| `match_record.dart` | نموذج بيانات المباراة (`MatchRecord`) والتحويل من/إلى JSON |
| `match_storage_service.dart` | حفظ آخر 20 مباراة وأفضل نتيجة محلياً عبر `SharedPreferences` |
| `arcade_button.dart` | زر اختيار وضع اللعب (`PLAY SOLO`, `PLAY DUO`, `PLAY VS AI`) |
| `home_screen.dart` | الشاشة الرئيسية، اختيار الصعوبة، وعرض `BEST SCORE` |
| `game_screen.dart` | محرك اللعبة (`390x844`)، الفيزياء (`Ticker`)، اللمس المتعدد (`Listener`)، والـ AI |
| `history_screen.dart` | عرض قائمة المباريات بـ `ListView.separated` أو حالة الفراغ |

---

## الخريطة العامة للمشروع (Architecture)

المشروع متقسم تحت مجلد `lib/` بشكل نظيف (Clean Modular Structure):
1. **`lib/main.dart`**: نقطة البداية وإدارة التنقل بين الشاشات والحالة العامة.
2. **`lib/theme/app_theme.dart`**: الألوان، الخطوط، وزر الأيقونة الموحد.
3. **`lib/models/match_record.dart`**: شكل البيانات (Data Model) للمباراة الواحدة.
4. **`lib/services/match_storage_service.dart`**: حفظ واسترجاع البيانات محلياً باستخدام `SharedPreferences`.
5. **`lib/widgets/arcade_button.dart`**: زر اختيار وضع اللعب (`PLAY SOLO`, `PLAY DUO`, `PLAY VS AI`).
6. **`lib/screens/home_screen.dart`**: الشاشة الرئيسية.
7. **`lib/screens/game_screen.dart`**: شاشة اللعب ومحرك الفيزياء.
8. **`lib/screens/history_screen.dart`**: شاشة سجل المباريات السابقة.

---

## شرح كل ملف بالتفصيل (File by File)

### 1. ملف `lib/main.dart`
**وظيفته:** نقطة تشغيل التطبيق، تهيئة التخزين المحلي، والتنقل بين الشاشات الثلاثة.

- **`enum _Screen { home, game, history }`**:
  - بيحدد الشاشات المتاحة في التطبيق بدل ما نستخدم `Navigator.push`، وده بيخلي التنقل بسيط وسريع.
- **`main()`**:
  - `WidgetsFlutterBinding.ensureInitialized()`: سطر أساسي قبل أي كود `async` في `main` عشان يضمن إن Flutter جاهز يتعامل مع الـ Plugins زي `SharedPreferences`.
  - `await MatchStorageService.create()`: بيفتح التخزين المحلي قبل ما التطبيق يترسم عشان البيانات تكون جاهزة فوراً.
  - `runApp(DuelBounceApp(storage: storage))`: بيشغّل التطبيق.
- **`DuelBounceApp` (`StatefulWidget`)**:
  - شايل الحالة العامة للتطبيق:
    - `_screen`: الشاشة الحالية (بتبدأ بـ `_Screen.home`).
    - `_activeMode`: الوضع المختار (`solo`, `duo`, `vsAi`).
    - `_aiDifficulty`: صعوبة البوت (`easy`, `medium`, `hard`).
    - `_matches`: قائمة المباريات المحفوظة.
    - `_bestScore`: أعلى سكور في وضع Solo.
  - **`build()`**: بيرجع `MaterialApp` جواه `Scaffold`، والـ `body` بتاعه بيستخدم `switch (_screen)` عشان يعرض `HomeScreen` أو `GameScreen` أو `HistoryScreen`.

---

### 2. ملف `lib/theme/app_theme.dart`
**وظيفته:** توحيد شكل التطبيق (الألوان والخطوط) في مكان واحد.

- **`AppColors`**:
  - كلاس فيه كل ألوان التطبيق كـ `static const Color` (زي `bg`, `surface`, `border`, `red`, `blue`, `purple`, `muted`).
  - **ليه عملناه؟** عشان لو حبينا نغير لون، نغيره من مكان واحد بس مش من كل الشاشات.
- **`AppTheme`**:
  - `display(...)`: بيرجع خط `Chakra Petch` (خط هندسي للعناوين والأرقام).
  - `sans(...)`: بيرجع خط `Space Grotesk` (خط واضح للنصوص العادية).
  - `darkTheme`: بيضبط الثيم الغامق للتطبيق كله.
- **`ArenaIconButton` (`StatelessWidget`)**:
  - زر أيقونة مربع موحد بنستخدمه في الشريط العلوي (زي زر السجل، زر الرجوع، زر الإيقاف المؤقت).

---

### 3. ملف `lib/models/match_record.dart`
**وظيفته:** تعريف شكل بيانات المباراة وتحويلها من وإلى JSON.

- **`enum GameMode { solo, duo, vsAi }`**: يحدد نوع المباراة.
- **`enum AiDifficulty { easy, medium, hard }`**: يحدد مستوى صعوبة البوت.
- **`MatchRecord`**:
  - بيحفظ: `mode`, `difficulty`, `score`, `date`, `duration`, `maxRally`, `timestamp`.
  - **`toJson()`**: بيحول الكائن لـ `Map<String, Object?>` عشان نقدر نخزنه كـ JSON في `SharedPreferences`.
  - **`fromJson()`**: بياخد الـ JSON ويرجعه تاني لكائن `MatchRecord` باستخدام دالة مساعدة `_parseInt` لتحويل الأرقام بأمان، ومعمول بحيث لو في حقل ناقص أو بايظ ما يضربش Crash.

---

### 4. ملف `lib/services/match_storage_service.dart`
**وظيفته:** التعامل مع ذاكرة الهاتف (`SharedPreferences`) لحفظ سجل المباريات وأفضل نتيجة.

- **`MatchStorageService.create()`**: دالة `static` بتجيب نسخة من `SharedPreferences`.
- **`loadMatches()`**: بتقرأ قائمة المباريات المحفوظة كـ JSON String وتفكها لـ `List<MatchRecord>`، وترتبها من الأحدث للأقدم.
- **`addMatch(MatchRecord match)`**: بتضيف المباراة الجديدة، وبتقص القائمة عند حد أقصى **20 مباراة** (`maxStoredMatches = 20`) عشان ما تاخدش مساحة زيادة، ولو المباراة `solo` والسكور أعلى من `_bestScore` بتحدثه.
- **`loadBestScore()`**: بترجع أعلى سكور في وضع Solo.
- **`clearHistory()`**: بتمسح سجل المباريات.

---

### 5. ملف `lib/widgets/arcade_button.dart`
**وظيفته:** زر موحد وبسيط لاختيار وضع اللعب في الشاشة الرئيسية.

- **`ArcadeButton` (`StatelessWidget`)**:
  - بياخد `mode` و `onPressed` (واختيارياً `title`, `subtitle`, `icon`).
  - بيستخدم `switch (mode)` عشان يحدد اللون والنص والأيقونة لكل وضع:
    - `solo` -> أحمر + `PLAY SOLO`
    - `duo` -> أزرق + `PLAY DUO`
    - `vsAi` -> بنفسجي + `PLAY VS AI`
  - مبني بـ `Material` + `InkWell` (عشان تأثير الضغطة) + `Row` جواه `Column` (العنوان والوصف) و `Icon`.

---

### 6. ملف `lib/screens/home_screen.dart`
**وظيفته:** الشاشة الرئيسية اللي بيبدأ منها المستخدم.

- **أهم الـ Widgets جواها:**
  - `SafeArea`: بتحمي التصميم من النوتش (Notch) وشريط الحالة.
  - `ConstrainedBox(maxWidth: 400)`: بتخلي العرض أقصى حاجة 400px عشان الشكل يفضل متناسق على التابلت والويب.
  - `ArenaIconButton`: زر فتح شاشة السجل (`Open match history`).
  - `Text('DUEL')` و `Text('BOUNCE')`: عنوان اللعبة.
  - `ArcadeButton`: 3 أزرار لبدء `Solo` و `Duo` و `VS AI`.
  - أزرار اختيار الصعوبة (`EASY`, `MEDIUM`, `HARD`): بتغير `aiDifficulty`.
  - كارت `BEST SCORE`: بيعرض أعلى نتيجة محفوظة في وضع Solo.

---

### 7. ملف `lib/screens/history_screen.dart`
**وظيفته:** عرض سجل آخر 20 مباراة أو رسالة إن السجل فاضي.

- **أهم الـ Widgets جواها:**
  - الشريط العلوي: فيه `ArenaIconButton` للرجوع (`Back home`) وعنوان `Score History`.
  - شريط العنوان الفرعي: بيعرض `RECENT MATCHES` وعدد المباريات (`XX GAMES`) وزر `CLEAR` لمسح السجل.
  - `ListView.separated`: بتعرض المباريات في شكل قائمة منظمة بمسافات ثابتة، وكل عنصر بيتبني بـ `_MatchRow`.
  - `_EmptyHistory`: بتظهر لو `matches.isEmpty` وفيها أيقونة ورسالة `NO SCORES YET` وزرار `PLAY NOW`.

---

### 8. ملف `lib/screens/game_screen.dart`
**وظيفته:** شاشة اللعب الفعلية، وفيها محرك الفيزياء، والتحكم، والذكاء الاصطناعي، وشاشات الحالة.

- **الثوابت المنطقية (Arena Constants):**
  - `_arenaW = 390` و `_arenaH = 844`: أبعاد الملعب الثابتة.
  - `_paddleW = 92` و `_paddleH = 14`: أبعاد المضرب.
  - `_ballRadius = 8`: نصف قطر الكرة.
  - `_winScore = 5`: عدد النقاط المطلوبة للفوز في وضع `Duo` و `VS AI`.
- **حالة اللعبة (`enum _GameState`):**
  - `ready` (قبل البدء)، `playing` (أثناء اللعب)، `paused` (إيقاف مؤقت)، `gameOver` (نهاية المباراة).
- **محرك الفيزياء (`_onTick` + `Ticker`):**
  - `SingleTickerProviderStateMixin` بيشغّل دالة `_onTick` في كل Frame (~60 مرة في الثانية) لحساب فرق الوقت `dt`.
  - `_updateBall(dt)`: بيحرك الكرة (`_ballX += _vx * dt`, `_ballY += _vy * dt`)، ويفحص التصادم مع الجدران الجانبية، والمضرب العلوي (أو الجدار العلوي في Solo)، والمضرب السفلي.
  - `_bounceOffPaddle`: بيزود عداد الرالي `_rally`، ويزود سرعة الكرة تدريجياً (`_ballSpeed + 14`)، ويحسب زاوية الارتداد حسب مكان خبطة الكرة على المضرب.
- **التحكم (Controls):**
  - **`Listener`**: يدعم اللمس المتعدد (Multi-touch) عبر خريطة `_pointers`؛ في وضع `Duo` اللمس في النصف العلوي يحرك `_p1X` وفي النصف السفلي يحرك `_p2X`.
  - **`KeyboardListener`**: يدعم الأسهم `←`/`→` للاعب الثاني، و `A`/`D` للاعب الأول في وضع `Duo`، و `Space` للبدء أو الإيقاف المؤقت.
- **الذكاء الاصطناعي (`_updateAi`):**
  - في وضع `VS AI`، المضرب العلوي بيتتبع `_ballX` بسرعة تتغير حسب الصعوبة: `Easy (210)`، `Medium (310)`، `Hard (420)`.
- **شاشات الحالة (`_buildReadyOverlay`, `_buildPausedOverlay`, `_buildGameOverOverlay`):**
  - بتظهر فوق الملعب داخل `Stack` حسب قيمة `_state`، وعند `gameOver` دالة `_finishMatch()` بتبعت `MatchRecord` لـ `onComplete` عشان يتحفظ في `SharedPreferences`.
- **التصميم البسيط:** تم إزالة كل الأنيميشن الزيادة (الشرار، ذيل الكرة، اهتزاز الشاشة، ومضات الجدران، الشبكة الخلفية) بحيث الكود يكون ~475 سطر فقط وواضح جداً.

---

## أسئلة متوقعة من الدكتورة وإجابات سريعة

1. **س: ليه استخدمتم `SharedPreferences` مش SQLite؟**
   - **ج:** لأن البيانات بسيطة (قائمة من 20 مباراة + رقم Best Score)، فـ `SharedPreferences` مع JSON أسرع وأخف ومش محتاج جداول وقواعد بيانات معقدة.
2. **س: إزاي وضع Duo بيشتغل اتنين في نفس الوقت على الموبايل؟**
   - **ج:** استخدمنا `Listener` بدل `GestureDetector` العادي عشان نقدر نتتبع أكتر من صباع (`pointer`) في نفس اللحظة، وبنقسم الشاشة نصين: النص اللي فوق للمضرب الأحمر واللي تحت للمضرب الأزرق.
3. **س: إيه الفرق بين `StatelessWidget` و `StatefulWidget` في مشروعكم؟**
   - **ج:** الشاشات الثابتة اللي بتعرض بيانات جاية لها بس (زي `HomeScreen` و `HistoryScreen` و `ArcadeButton`) معمولين `StatelessWidget`. أما `DuelBounceApp` و `GameScreen` معمولين `StatefulWidget` لأنهم بيغيروا الحالة (`setState`) باستمرار (تغيير الشاشة، حركة الكرة، السكور).
4. **س: إزاي بتضمنوا إن سرعة الكرة وحجم الملعب يبقوا نفس الحاجة على الموبايل الصغير والكبير؟**
   - **ج:** شغالين بنظام إحداثيات ثابت (`390x844`) في الفيزياء، وبعدين بنعمله Scale على قد شاشة الجهاز.
