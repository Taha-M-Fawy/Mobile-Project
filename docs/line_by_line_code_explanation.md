# الشرح التفصيلي سطر بسطر لكل كود المشروع (`lib/`) + أسئلة المناقشة

هذا الملف يشرح **كل سطر وكل دالة وكل Widget** في جميع ملفات `lib/` مع أرقام السطور الفعلية، وفي نهايته **بنك أسئلة متوقعة من الدكتورة وإجاباتها**.

---

## 1. ملف `lib/main.dart` (نقطة البداية وإدارة الشاشات)

- **سطر 10 (`enum _Screen { home, game, history }`)**:
  - تعداد خاص (`private`) يحدد الشاشات الثلاثة في التطبيق.
- **سطور 12–16 (`main()`)**:
  - `WidgetsFlutterBinding.ensureInitialized();`: يضمن تهيئة Flutter Engine قبل استدعاء أي كود `async` مثل `SharedPreferences`.
  - `final MatchStorageService storage = await MatchStorageService.create();`: يفتح التخزين المحلي ويجهزه قبل رسم الواجهة.
  - `runApp(DuelBounceApp(storage: storage));`: يشغّل التطبيق ويمرر له `storage`.
- **سطور 18–25 (`DuelBounceApp`)**:
  - `StatefulWidget` يستقبل `storage` كـ `final`، لأن حالة الشاشة الحالية والنتائج تتغير أثناء التشغيل.
- **سطور 27–39 (`_DuelBounceAppState` + `initState`)**:
  - `_screen = _Screen.home`: يبدأ التطبيق من الشاشة الرئيسية.
  - `_activeMode = GameMode.solo` و `_aiDifficulty = AiDifficulty.medium`: القيم الافتراضية لوضع اللعب وصعوبة البوت.
  - في `initState()` نحمل `_matches` و `_bestScore` من `widget.storage`.
- **سطور 42–53 (`_recordMatch`)**:
  - تُستدعى عند انتهاء أي مباراة.
  - لو المباراة `solo` والسكور أعلى من `_bestScore` تحدثه فوراً.
  - تحفظ المباراة في `SharedPreferences` عبر `widget.storage.addMatch(match)`، وتتحقق من `if (!mounted) return;` قبل `setState`.
- **سطور 55–62 (`_clearHistory`)**:
  - تمسح سجل المباريات من `SharedPreferences` وتصفر `_matches = const []`.
- **سطور 64–70 (`_startGame`)**:
  - تغير `_activeMode` (و `_aiDifficulty` لو تم تمريره) وتنقل `_screen` إلى `_Screen.game`.
- **سطور 72–106 (`build`)**:
  - ترجع `MaterialApp` (`debugShowCheckedModeBanner: false`, `theme: AppTheme.darkTheme`).
  - `home` عبارة عن `Scaffold` خلفيته `AppColors.bg`، والـ `body` يستخدم `switch (_screen)` لعرض `HomeScreen` أو `GameScreen` أو `HistoryScreen`.

---

## 2. ملف `lib/theme/app_theme.dart` (الألوان، الخطوط، وزر الأيقونة)

- **سطور 4–28 (`AppColors`)**:
  - كلاس يحتوي على جميع ألوان التطبيق كـ `static const Color` (مثل `bg`, `bgDeep`, `surface`, `border`, `red`, `blue`, `purple`, `amber`, `text`, `muted`, `dimmed`).
  - `AppColors._();`: Constructor خاص يمنع إنشاء كائن (`instance`) من الكلاس لأنه مجرد حاوية ثوابت.
- **سطور 30–77 (`AppTheme`)**:
  - `display(...)`: يرجع `GoogleFonts.chakraPetch(...)` للعناوين والأرقام.
  - `sans(...)`: يرجع `GoogleFonts.spaceGrotesk(...)` للنصوص العادية.
  - `darkTheme`: يضبط `ThemeData(brightness: Brightness.dark, ...)` للتطبيق كله.
- **سطور 149–184 (`ArenaIconButton`)**:
  - `StatelessWidget` يبني زر أيقونة مربع `36x36` موحد باستخدام:
    - `Tooltip`: لعرض وصف الزر عند الوقوف عليه أو في الاختبارات (`find.byTooltip`).
    - `Material` + `InkWell`: لإعطاء تأثير الضغط (`ripple`) عند النقر.
    - `Container` بإطار `AppColors.border` و `Icon(icon, size: 19)`.

---

## 3. ملف `lib/models/match_record.dart` (نموذج بيانات المباراة)

- **سطور 1–18 (`enum GameMode`)**:
  - القيم: `solo`, `duo`, `vsAi`.
  - `label`: يرجع `'Solo'` أو `'Duo'` أو `'VS AI'`.
  - `fromString(String? value)`: يحول النص القادم من JSON إلى `GameMode` بأمان.
- **سطور 20–36 (`enum AiDifficulty`)**:
  - القيم: `easy`, `medium`, `hard` مع `label` و `fromString`.
- **سطور 38–57 (`MatchRecord`)**:
  - الحقول: `mode`, `score`, `date`, `difficulty`, `customModeLabel`, `duration`, `maxRally`, `timestamp`.
- **سطور 59–76 (Getters)**:
  - `displayModeLabel`: لو `vsAi` يرجع `'VS AI • Easy/Medium/Hard'`، وإلا يرجع `mode.label`.
  - `metadataSubtitle`: يجمع التاريخ والمدة وأعلى رالي بفاصل `' · '` (مثلاً `NOV 27 · 01:24 · 18 RALLY`).
  - `soloNumericScore`: يحول `score` إلى `int?` فقط في وضع `solo` لحساب `BEST SCORE`.
- **سطور 78–106 (`_parseInt` و `MatchRecord.fromJson`)**:
  - `_parseInt`: دالة مساعدة تحول `Object?` إلى `int?` سواء كان `int` أو `String`.
  - `fromJson`: يقرأ الـ `Map` ويعطي قيماً افتراضية لو أي حقل ناقص حتى لا يحدث Crash.
- **سطور 108–130 (`toJson`, `formatShortDate`, `formatDuration`)**:
  - `toJson`: يحول الكائن إلى `Map<String, Object?>` لحفظه كـ JSON.
  - `formatShortDate`: يحول `DateTime` إلى صيغة مثل `'NOV 27'`.
  - `formatDuration`: يحول `Duration` إلى صيغة `'MM:SS'`.

---

## 4. ملف `lib/services/match_storage_service.dart` (التخزين المحلي)

- **سطور 8–20**:
  - المفاتيح: `_matchesKey = 'duel_bounce_matches'` و `_bestScoreKey = 'duel_bounce_best_score'`.
  - `maxStoredMatches = 20`: أقصى عدد مباريات يتم حفظها.
  - `create()`: دالة `static Future` تجلب `SharedPreferences.getInstance()`.
- **سطور 22–47 (`loadMatches`)**:
  - يقرأ النص الخام `_prefs.getString(_matchesKey)`، يفكه بـ `jsonDecode`، يحول كل عنصر إلى `MatchRecord.fromJson`، ويرتب القائمة من الأحدث للأقدم حسب `timestamp`.
- **سطور 49–59 (`loadBestScore`)**:
  - يأخذ القيمة المحفوظة في `_bestScoreKey` ويقارنها بأعلى نتيجة `solo` موجودة في قائمة المباريات ويرجع الأكبر (`math.max`).
- **سطور 70–99 (`addMatch`)**:
  - يضيف المباراة الجديدة في أول القائمة، يرتبها من الأحدث للأقدم، يقصها عند `20` مباراة (`take(maxStoredMatches)`), ويحفظها بـ `jsonEncode`.
  - لو المباراة `solo` ونتيجتها أكبر من `previousBest` يحدث `_bestScoreKey`.
- **سطور 101–103 (`clearHistory`)**:
  - يحذف `_matchesKey` من `SharedPreferences`.

---

## 5. ملف `lib/widgets/arcade_button.dart` (زر اختيار وضع اللعب)

- **سطور 7–21 (`ArcadeButton`)**:
  - `StatelessWidget` يستقبل `mode`, `onPressed`, واختيارياً `title`, `subtitle`, `icon`.
- **سطور 24–45 (`build` + `switch (mode)`)**:
  - يستخدم Dart Record `(Color, String, String, IconData)` لتحديد لون الزر ونصه وأيقونته حسب `mode` (`solo` أحمر، `duo` أزرق، `vsAi` بنفسجي).
- **سطور 47–85**:
  - `Material(color: color, borderRadius: ...)` + `InkWell(onTap: onPressed)` + `Container(height: 64)` بداخله `Row` فيه `Column` (العنوان والوصف) و `Icon`.

---

## 6. ملف `lib/screens/home_screen.dart` (الشاشة الرئيسية)

- **سطور 28–46**:
  - `SafeArea` -> `Center` -> `ConstrainedBox(maxWidth: 400)` -> `Column`.
  - الصف العلوي يحتوي على `ArenaIconButton` لفتح السجل (`onOpenHistory`).
- **سطور 47–106**:
  - `Expanded` -> `Center` -> `SingleChildScrollView` لمنع Overflow على الشاشات الصغيرة.
  - يعرض عنوان `DUEL` (أحمر) و `BOUNCE` (أزرق).
  - يعرض 3 أزرار `ArcadeButton` (`solo`, `duo`, `vsAi`).
  - يعرض `_DifficultySelector` (سطور 116–167): `Row` من 3 أزرار `EASY`, `MEDIUM`, `HARD` لتغيير `aiDifficulty`.
  - يعرض `_BestScoreRow` (سطور 169–215): كارت قابل للنقر يعرض `BEST SCORE` وقيمة `bestScore`.

---

## 7. ملف `lib/screens/history_screen.dart` (شاشة سجل المباريات)

- **سطور 20–46**:
  - `SafeArea` -> `ConstrainedBox(maxWidth: 420)` -> شريط علوي فيه زر الرجوع `ArenaIconButton(tooltip: 'Back home')` وعنوان `'Score History'`.
- **سطور 48–83**:
  - صف يعرض `'RECENT MATCHES'`، وعدد المباريات `'XX GAMES'`، وزر `'CLEAR'` (يظهر فقط لو القائمة غير فارغة).
- **سطور 85–95**:
  - لو `matches.isEmpty` يعرض `_EmptyHistory` (سطور 105–142: أيقونة + `'NO SCORES YET'` + زر `'PLAY NOW'`).
  - وإلا يعرض `ListView.separated` لبناء صفوف `_MatchRow` (سطور 144–200: شارة الوضع الملونة + `metadataSubtitle` + `match.score`).

---

## 8. ملف `lib/screens/game_screen.dart` (شاشة اللعب ومحرك الفيزياء)

- **سطور 11–21 (الثوابت والحالات)**:
  - `_arenaW = 390`, `_arenaH = 844`, `_paddleW = 92`, `_paddleH = 14`, `_ballRadius = 8`, `_winScore = 5`.
  - `enum _GameState { ready, playing, paused, gameOver }`.
- **سطور 41–92 (`_GameScreenState` + `initState` + `dispose`)**:
  - يرث `SingleTickerProviderStateMixin` لتشغيل `Ticker _ticker`.
  - في `initState` يبدأ الـ `Ticker` ويستدعي `_resetPositions()`.
  - في `dispose` يغلق `_ticker` و `_focusNode` لمنع تسريب الذاكرة (Memory Leak).
- **سطور 94–127 (`_resetPositions`, `_startMatch`, `_togglePause`)**:
  - `_resetPositions`: يضع المضارب والكرة في المنتصف ويعطي الكرة زاوية إطلاق عشوائية.
  - `_startMatch`: يصفر النتائج، يسجل وقت البداية `_matchStart`، ويحول الحالة إلى `_GameState.playing`.
- **سطور 129–142 (`_onTick`)**:
  - يُستدعى في كل Frame، يحسب فرق الوقت `dt` (محصور بين `0.0` و `0.05` ثانية)، وإذا كانت الحالة `playing` ينفذ `_updateKeyboard(dt)` و `_updateAi(dt)` و `_updateBall(dt)` داخل `setState`.
- **سطور 144–174 (`_updateKeyboard` و `_updateAi`)**:
  - `_updateKeyboard`: يحرك `_p2X` بالأسهم `←`/`→` و `_p1X` بمفاتيح `A`/`D` في وضع `Duo`.
  - `_updateAi`: يحرك مضرب البوت `_p1X` نحو `_ballX` بسرعة `210` (Easy) أو `310` (Medium) أو `420` (Hard).
- **سطور 176–248 (`_updateBall`, `_bounceOffPaddle`, `_onPointScored`)**:
  - يحرك الكرة، يعكس `_vx` عند الجدارين الجانبيين، يعكس `_vy` عند الجدار العلوي في `Solo`، ويفحص التصادم مع المضرب العلوي والسفلي.
  - `_bounceOffPaddle`: يزيد `_rally`، يزيد سرعة الكرة `+14` (حتى حد أقصى `760`)، ويحسب زاوية الارتداد حسب موضع اصطدام الكرة بالمضرب.
  - لو الكرة خرجت من الأعلى أو الأسفل: في `Solo` تنتهي المباراة، وفي `Duo`/`VS AI` تُحسب نقطة ويتم التحقق من الوصول لـ `_winScore = 5`.
- **سطور 250–288 (`_finishMatch` و `_handlePointer`)**:
  - `_finishMatch`: يغير الحالة إلى `gameOver` ويرسل `MatchRecord` عبر `widget.onComplete(...)`.
  - `_handlePointer`: يدعم اللمس المتعدد (Multi-touch)؛ يحفظ في `_pointers[pointerId]` هل اللمسة بدأت في النصف العلوي أم السفلي لتحريك `_p1X` و `_p2X` في نفس الوقت.
- **سطور 296–450 (`build`)**:
  - `KeyboardListener` -> `SafeArea` -> `Column` (الشريط العلوي + `Expanded` بداخله `FittedBox` يحوي `SizedBox(390x844)` و `Listener` و `Stack`).
  - داخل `Stack`: خط المنتصف، السكور، المضرب العلوي، المضرب السفلي، الكرة، وشاشات الحالة (`_buildReadyOverlay`, `_buildPausedOverlay`, `_buildGameOverOverlay`).

---

## 9. أسئلة متوقعة من الدكتورة وإجاباتها النموذجية

1. **س: ليه استخدمتم `Ticker` في `GameScreen` بدل `Timer.periodic`؟**
   - **ج:** لأن `Ticker` متزامن مع معدل تحديث الشاشة (VSync - 60fps أو 120fps)، فالحركة بتكون ناعمة جداً وما بتستهلكش موارد زيادة لما التطبيق يكون في الخلفية، وكمان بنحسب `dt` (Delta Time) عشان سرعة الكرة تفضل ثابتة على أي جهاز.
2. **س: إزاي بتضمنوا إن اللعبة تشتغل بنفس الأبعاد والفيزياء على شاشات بأحجام مختلفة؟**
   - **ج:** بنشتغل على إحداثيات منطقية ثابتة (`390x844`) في كل الحسابات، وبنستخدم `FittedBox(fit: BoxFit.contain)` حوالين `SizedBox(width: 390, height: 844)` عشان Flutter يكبّر أو يصغّر الملعب أوتوماتيكياً على قد الشاشة.
3. **س: ليه استخدمتم `Listener` بدل `GestureDetector` للتحكم في المضارب؟**
   - **ج:** لأن `GestureDetector` العادي بيتتبع لمسة واحدة بس بسهولة، أما في وضع `Duo` محتاجين لاعبين يلعبوا في نفس اللحظة على نفس الشاشة (Multi-touch)، و`Listener` بيدينا `e.pointer` (رقم كل صباع) فنقدر نحرك المضربين مع بعض.
4. **س: إيه فائدة `if (!mounted) return;` بعد `await` في `main.dart`؟**
   - **ج:** عشان نتأكد إن الـ `Widget` لسه موجود في شجرة الواجهة (Widget Tree) بعد ما العملية الـ `async` تخلص قبل ما نعمل `setState`، وبكده نمنع حدوث Error.
5. **س: ليه عملتم `dispose()` لـ `_ticker` و `_focusNode` في `GameScreen`؟**
   - **ج:** عشان نحرر الموارد من الذاكرة أول ما المستخدم يخرج من شاشة اللعب ونمنع أي Memory Leak.
6. **س: إزاي البيانات بتتحفظ محلياً من غير Database؟**
   - **ج:** بنحول كل `MatchRecord` إلى `Map` بدالة `toJson()` وبعدين إلى نص JSON بـ `jsonEncode()` ونخزنه في `SharedPreferences` تحت مفتاح `duel_bounce_matches` بحد أقصى 20 مباراة.
7. **س: إيه الفرق بين `StatelessWidget` و `StatefulWidget` في مشروعكم؟**
   - **ج:** الشاشات الثابتة اللي بتعرض بيانات جاية لها من بره (زي `HomeScreen`, `HistoryScreen`, `ArcadeButton`, `ArenaIconButton`) هي `StatelessWidget`. أما `DuelBounceApp` و `GameScreen` فهي `StatefulWidget` لأن عندها حالة متغيرة (`_screen`, `_ballX`, `_ballY`, `_soloScore`) بتحتاج `setState`.


---

## 10. تكملة `lib/theme/app_theme.dart` (الرسامات المخصصة)
- **سطور 80–109 (`TechnicalGridPainter`)**:
  - يرث `CustomPainter` لرسم شبكة خطوط `24x24` بتدرج شفاف عمودي (`LinearGradient`).
  - `shouldRepaint` يرجع `false` لأن الشبكة ثابتة لا تتغير.
- **سطور 112–146 (`DashedLinePainter`)**:
  - يرسم خطاً متقطعاً أفقياً باستخدام حلقة `while (startX < size.width)` مع `dashWidth` و `dashSpace`.

---

## 11. تكملة `lib/screens/game_screen.dart` (شاشات الحالة والمضرب)
- **سطور 452–496 (`_buildReadyOverlay`)**:
  - `GestureDetector(onTap: _startMatch)` يغطي الشاشة بطبقة شفافة `Colors.black54`.
  - يعرض عنوان الوضع (`TOUCH TO SERVE` أو `FIRST TO DOMINATE` أو `BEAT THE BOT`)، ونص فرعي، وزر `ElevatedButton('START')`.
- **سطور 498–532 (`_buildPausedOverlay`)**:
  - يعرض كلمة `PAUSED` و3 أزرار: `RESUME` (يكمل اللعب)، `RESTART` (يعيد المباراة)، و `EXIT` (يرجع للرئيسية).
- **سطور 534–577 (`_buildGameOverOverlay`)**:
  - يعرض `GAME OVER`، والنتيجة (`SCORE: X` في Solo أو `YOU WIN! / P1 WINS!` في Duo/AI)، وزر `PLAY AGAIN` و `EXIT`.
- **سطور 580–596 (`_Paddle`)**:
  - `StatelessWidget` يرسم المضرب كـ `Container` بعرض `_paddleW = 92` وارتفاع `_paddleH = 14` وحواف دائرية `BorderRadius.circular(99)`.

---

## 12. ملف `lib/widgets/arena_emblem.dart`
- شعار متحرك مصغر (`86x114`) كان يُستخدم في الشاشة الرئيسية، ويحتوي على `AnimationController` لتحريك كرة صغيرة ذهاباً وإياباً بين مضربين.

---

## 13. ملف `pubspec.yaml` (إعدادات المشروع والمكتبات)
- **`name: simple_pong`**: اسم الحزمة البرمجية للتطبيق.
- **`dependencies`**:
  - `flutter`: إطار العمل الأساسي.
  - `google_fonts`: لتحميل واستخدام خطي `Chakra Petch` و `Space Grotesk`.
  - `shared_preferences`: لحفظ سجل المباريات وأفضل نتيجة محلياً على الجهاز.
- **`dev_dependencies`**:
  - `flutter_test`: لتشغيل اختبارات الواجهة والوحدة (`test/widget_test.dart`).

---

## 14. ملف `test/widget_test.dart` (الاختبارات الآلية)
- **`setUpAll`**: يعطل تحميل الخطوط من الإنترنت أثناء الاختبار (`GoogleFonts.config.allowRuntimeFetching = false`).
- **اختبارات `MatchRecord & MatchStorageService`**:
  - تتأكد من صحة `toJson()` و `fromJson()`، وترتيب المباريات من الأحدث للأقدم، والحد الأقصى (20 مباراة)، وحساب `bestScore`.
- **اختبار `DuelBounceApp UI`**:
  - يفتح التطبيق في بيئة اختبار وهمية (`SharedPreferences.setMockInitialValues({})`)، يختبر تغيير صعوبة البوت، التنقل بين `HomeScreen` و `HistoryScreen` و `GameScreen` في الأوضاع الثلاثة (`Solo`, `Duo`, `VS AI`).
