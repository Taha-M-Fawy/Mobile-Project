# الدليل الشامل لمناقشة مشروع Duel Bounce (`simple_pong`)

هذا الملف معمول مخصوص عشان تدخل المناقشة مع الدكتورة وإنت فاهم **كل ملف، وكل كلاس، وكل Widget، وكل سطر** بيعمل إيه وليه مكتوب بالطريقة دي.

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
**وظيفته:** شاشة اللعب الفعلية وفيها محرك الفيزياء والتحكم.

- **نظام الإحداثيات (`390x844`)**:
  - اللعبة شغالة على أبعاد منطقية ثابتة (`390x844`)، وبتستخدم `FittedBox` أو `LayoutBuilder` عشان تتكبر أو تتصغر تلقائياً على أي شاشة من غير ما الفيزياء تتغير.
- **حركة الكرة والمضارب (Game Loop)**:
  - بتستخدم `Ticker` (أو `SingleTickerProviderStateMixin`) عشان تحدث مكان الكرة والمضارب في كل Frame (~60 مرة في الثانية).
  - بتحسب التصادم مع الجدران والمضارب، وبتزود سرعة الكرة تدريجياً مع كل ضربة.
- **التحكم (Controls)**:
  - **`Listener`**: مهم جداً في وضع **Duo** لأنه بيدعم اللمس المتعدد (Multi-touch)؛ أي لمسة في النص العلوي بتحرك مضرب اللاعب الأول، وأي لمسة في النص السفلي بتحرك مضرب اللاعب التاني في نفس الوقت!
  - **`KeyboardListener`**: للكمبيوتر والويب (`A`/`D` للاعب 1، والأسهم `←`/`→` للاعب 2، و `Space` للإيقاف/البدء).
- **الذكاء الاصطناعي (VS AI)**:
  - المضرب العلوي بيتتبع مكان الكرة الأفقي (`ballX`) بسرعة ورد فعل بيتغيروا حسب `AiDifficulty` (`easy`, `medium`, `hard`).
- **التصميم البسيط:** تم إزالة الشبكة الخلفية (المربعات)، وتأثيرات التوهج حول الكرة، والاهتزاز (HapticFeedback)، وأي أزرار صوت عشان الكود والتصميم يبقوا أبسط وأوضح ما يمكن.
- **شاشات الحالة (Overlays)**:
  - **Ready**: قبل بداية اللعب (`TAP TO START`).
  - **Paused**: لما تضغط إيقاف مؤقت.
  - **Game Over**: لما الماتش يخلص، بتعرض النتيجة وبتبعت `MatchRecord` لـ `onComplete` عشان يتحفظ.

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
