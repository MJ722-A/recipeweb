# 냉장고 파먹기 레시피 북 (RecipeWeb)

> **Flutter (Web) + Firebase + 공공데이터(식품안전나라 조리식품의 레시피 DB)** 기반의 개인화 레시피 탐색·식단 기록 웹 애플리케이션입니다.

- **배포 URL (GitHub Pages):** https://mj722-a.github.io/recipeweb/
- **GitHub 저장소:** https://github.com/MJ722-A/recipeweb

---

## 1. 프로젝트 주제

- **선정한 공공데이터 API:** 식품의약품안전처 `조리식품의 레시피 DB` (`COOKRCP01`)
- **서비스 기획 의도:**
  집에 남은 재료로 무엇을 만들지 고민할 때, 냉장고 속 재료 키워드 태그를 클릭하는 것만으로 바로 조리 가능한 레시피를 찾고, 영양성분·보유 재료 체크리스트·조리 순서를 확인할 수 있습니다. 또한 마음에 드는 레시피를 즐겨찾기하고 한줄 요리 메모·별점을 남기며, 주간/월간 식단 캘린더로 아침·점심·저녁 식단까지 기록·관리할 수 있는 실용적인 웹 서비스를 기획했습니다.

---

## 2. 기능 및 구성

### 필수 기본 기능: 회원 관리 (Firebase Authentication & Firestore)
- **회원가입 / 로그인:** 이메일 형식 ID, 비밀번호(6자 이상), **이름** 입력을 통한 회원가입 및 로그인
- **자동 인증 상태 관리:** `FirebaseAuth.instance.authStateChanges()` 스트림을 통해 로그인/로그아웃 화면 자동 전환

### 자율 선택 및 추가 구현 기능
1. **탐색 및 필터링 (냉장고 파먹기 빠른 태그):**
   - `계란`, `두부`, `닭가슴살`, `김치`, `돼지고기`, `양파`, `감자`, `대파`, `시금치`, `새우`, `참치`, `버섯` 등 12종 재료 태그 **다중 선택** 필터링
   - 메뉴명·재료 통합 키워드 검색 및 요리 종류(`전체`, `밥`, `국&찌개`, `반찬`, `일품`, `후식`) 필터링
2. **개인화 저장 (마이페이지 & 주간·월간 식단 캘린더):**
   - Firestore `users/{uid}/bookmarks` 컬렉션에 즐겨찾기 실시간 저장 및 삭제
   - **마이페이지 대시보드:** 즐겨찾기 수, 평균 열량(`kcal`), 요리 메모 수 요약
   - **주간 식단 달력 (`WeeklyMealPlanner`):** 일주일 달력 기반으로 날짜별 **아침·점심·저녁** 식단 기록 및 일일 총 섭취 열량 계산 (저장한 레시피 선택 또는 직접 메뉴명·열량 입력 지원)
   - **월간 식단 캘린더 (`MealCalendarPage`):** 주간 달력의 `전체보기`로 이동하며, 컴팩트한 월간 캘린더 타일에 해당 날짜 식단 중 랜덤 대표 이미지 1개를 표시해 한눈에 식단 기록을 확인
3. **사용자 기록 (한줄 요리 메모 & 별점 & 재료 체크리스트):**
   - 레시피 상세 페이지에서 재료 보유 여부를 체크하는 **보유 재료 체크리스트 (`보유 X / 전체 Y`)** 제공
   - Firestore `users/{uid}/notes` 컬렉션에 1~5점 별점과 한줄 요리 메모 작성·수정·삭제 지원
   - 상세 페이지 상단 `식단 추가` 버튼으로 원하는 날짜·끼니에 레시피를 바로 기록

### 화면 및 기술 구성
- **기술 스택:** Flutter (Web), Firebase Authentication, Cloud Firestore, 식품안전나라 Open API (`http`), GitHub Pages
- **폴더 구조:**
  - `lib/main.dart`: 앱 진입점 및 인증 상태 라우팅
  - `lib/firebase_options.dart`: Firebase 웹 설정
  - `lib/models/recipe.dart`: 레시피(`Recipe`), 요리 메모(`RecipeNote`), 식단 기록(`MealEntry`, `DailyMealLog`) 모델
  - `lib/services/recipe_api_service.dart`: 공공데이터 API 호출·검색·재시도·필터링 서비스
  - `lib/services/firebase_service.dart`: Auth 및 Firestore(즐겨찾기·메모·식단 기록) CRUD 서비스
  - `lib/widgets/recipe_image*.dart`: 웹 이미지 CORS 우회 렌더링 위젯
  - `lib/widgets/weekly_meal_planner.dart`: 주간 식단 달력 및 식단 입력/수정 다이얼로그 위젯
  - `lib/pages/`: `auth_page.dart`, `home_page.dart`, `detail_page.dart`, `my_page.dart`, `meal_calendar_page.dart`

---

## 3. 트러블 슈팅

1. **웹 환경 이미지 CORS 및 Mixed Content 오류 해결**
   - **문제:** 공공데이터 API JSON 응답은 `Access-Control-Allow-Origin: *` 헤더를 제공하지만, 레시피 이미지 URL은 `http://`로 내려오며 이미지 서버에 CORS 헤더가 없어 Flutter Web 기본 렌더러(`Image.network`)에서 이미지가 로드되지 않았습니다.
   - **해결:** `Recipe.normalizeImageUrl()`에서 `http://`를 `https://`로 변환하고, 웹 환경(`dart.library.js_interop`)에서는 `HtmlElementView` 기반 `HTMLImageElement`(`<img>`)로 직접 렌더링하며 실패 시 대체 아이콘을 띄우도록 `RecipeImage` 위젯을 구현했습니다.

2. **식품안전나라 API 동시 접속 제한(`INFO-500`) 오류 해결**
   - **문제:** 메뉴명(`RCP_NM`)과 재료(`RCP_PARTS_DTLS`) 통합 검색을 위해 `Future.wait`로 두 요청을 병렬 호출했을 때, 동일 인증키 동시 접속 제한으로 `INFO-500 (현재 접속 중인 인증키입니다)` 오류가 발생했습니다.
   - **해결:** 병렬 호출을 순차 호출(`await` 후 `await`)로 변경해 동시 접속을 방지하고, `INFO-500` 응답 시 짧은 지연 후 최대 3회 자동 재시도(`_requestWithRetry`)하도록 개선했습니다.

3. **다중 파라미터 API 요청 시 XML 오류(`ERROR-300` / `FormatSyntaxError`) 해결**
   - **문제:** 검색어와 요리 종류(`RCP_PAT2`)를 함께 조회할 때 파라미터를 슬래시(`/`)로 연결하자 서버가 JSON 대신 XML 오류(`<result>...`)를 반환해 `FormatSyntaxError`가 발생했습니다.
   - **해결:** 첫 번째 파라미터 앞에만 `/`를 두고 추가 파라미터는 `&`로 연결(`/${params.join('&')}`)하도록 URL 생성 로직을 수정하고, XML 응답 시 안내 메시지를 출력하도록 예외 처리를 추가했습니다.

4. **GitHub Pages 배포 경로(`--base-href`) 및 UI 시인성 개선**
   - **문제:** GitHub Pages 서브 경로(`/recipeweb/`)에서 기본 루트 경로 빌드 시 리소스 404 오류가 발생하며, 기본 Material 3 `FilterChip`/`ChoiceChip` 대비가 낮아 흐릿해 보이는 문제가 있었습니다.
   - **해결:** `flutter build web --release --base-href "/recipeweb/"`와 `.nojekyll` 파일로 배포 경로를 맞추고, 칩 위젯의 텍스트·테두리 대비를 높여 시인성을 개선했습니다.

---

## 4. 회고
- **배운 점:** 공공데이터 API를 브라우저(Flutter Web)에서 직접 연동할 때는 JSON 응답의 CORS 허용 여부뿐 아니라 **이미지 서버의 CORS·HTTPS 지원 여부, 다중 파라미터 URL 구분자(`&`), 동시 요청 제한(`INFO-500`)**까지 실제 호출로 검증해야 함을 배웠습니다. 또한 보유 재료 체크리스트와 주간·월간 식단 캘린더를 연결하며 Firestore 실시간 상태 동기화와 데이터 모델링 경험을 쌓았습니다.
- **개선하고 싶은 부분:** 향후에는 사용자가 냉장고에 보유한 재료를 계정별로 영구 저장해 접속 시 맞춤 레시피를 자동 추천하는 기능과, 주간·월간 식단 기록을 바탕으로 탄수화물·단백질·지방·열량 변화를 한눈에 볼 수 있는 영양 통계 차트를 추가하고 싶습니다.

---
## 5. 화면 미리보기
**메인화면**
<img width="1912" height="777" alt="메인화면" src="https://github.com/user-attachments/assets/8924bdcb-3456-45de-af02-1506eabb839a" />
**마이페이지**
<img width="1066" height="857" alt="마이페이지" src="https://github.com/user-attachments/assets/a1b748c8-ed12-46a9-9262-80129c398978" />
**식단캘린더**
<img width="1062" height="777" alt="식단캘린더" src="https://github.com/user-attachments/assets/e36e2c89-96ba-405d-9143-ed981ae1ad8c" />
