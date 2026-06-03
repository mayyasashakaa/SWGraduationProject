# Apple Watch — Finesse

## الحالة

التطبيق يدعم **Apple Watch** كتطبيق مرافق (Companion):

- **iPhone:** Flutter (`Runner`)
- **Watch:** SwiftUI (`FinesseWatch`) — خطوات، ماء، سعرات، AI Coach
- **Backend:** `GET /api/watch/dashboard`, `GET /api/watch/coach-tip`

بعد تسجيل الدخول على الآيفون يُنسَخ التوكن تلقائياً إلى الساعة عبر App Group + WatchConnectivity.

## المتطلبات

- Mac مع **Xcode 15+**
- iPhone + Apple Watch (أو محاكي Apple Watch مع محاكي iPhone)
- Backend يعمل على المنفذ `5000`

## الإعداد في Xcode (مرة واحدة)

1. افتح `frontend/ios/Runner.xcworkspace` (أو `Runner.xcodeproj`).
2. اختر targets **Runner** و **FinesseWatch** → **Signing & Capabilities**:
   - Team مطور Apple
   - فعّل **App Groups**: `group.com.example.flutterApplication1.finesse`
3. في [Apple Developer](https://developer.apple.com) أنشئ App Group بنفس المعرف إن لزم.

## تشغيل Backend

```bash
cd backend
npm start
```

## تشغيل على المحاكي

1. شغّل السيرفر على الماك (`localhost:5000`).
2. من مجلد `frontend`:

```bash
flutter run
```

3. في Xcode: Scheme **Runner** → جهاز **iPhone 15** (مثلاً).
4. **Debug → Attach to Process** أو شغّل Scheme **FinesseWatch** على **Apple Watch Series 9 (45mm)** المقترن بنفس المحاكي.
5. سجّل دخولك في تطبيق الآيفون — يُزامَن التوكن مع الساعة.
6. على الساعة: اسحب بين الشاشات (Dashboard, Steps, Water, Calories, Coach).

> على المحاكي، `finesseApiBase()` يستخدم `http://10.0.2.2:5000` (للأندرويد). للآيفون/الساعة على **جهاز حقيقي** غيّر العنوان في `lib/services/auth_prefs.dart` إلى IP الماك على الشبكة، مثل `http://192.168.1.10:5000`.

## تشغيل على جهاز حقيقي

1. iPhone و Watch مقترنان ومحدّثان.
2. ثبّت تطبيق الآيفون من Xcode أو `flutter run` على الجهاز.
3. تأكد أن Backend reachable من iPhone (IP الشبكة، ليس `10.0.2.2`).
4. سجّل الدخول على الآيفون ثم افتح **Finesse** على الساعة.

## ماذا تعرض الساعة؟

| شاشة | المحتوى |
|------|---------|
| Dashboard | خطوات، أكواب ماء، سعرات، streak |
| Steps | تقدم الخطوات |
| Water | إضافة كوب (+250ml) → `POST /api/auth/addWater` |
| Calories | السعرات المسجلة اليوم |
| Coach | نصيحة قصيرة من AI |

## استكشاف الأخطاء

| المشكلة | الحل |
|---------|------|
| "Sign in on iPhone first" | سجّل دخولاً على الآيفون وأعد فتح تطبيق الساعة |
| بيانات تجريبية (Preview) | لا يوجد اتصال API — تحقق من السيرفر والـ IP |
| App Group لا يعمل | نفس Team + نفس group id على Runner و FinesseWatch |
| Build فاشل للساعة | Product → Clean، ثم Build target FinesseWatch |

## ملفات مهمة

- `ios/FinesseWatch/` — واجهة الساعة
- `ios/Runner/WatchSessionBridge.swift` — مزامنة التوكن
- `lib/services/watch_session_sync.dart` — استدعاء من Flutter
- `backend/routes/watchRoutes.js` — API الساعة
