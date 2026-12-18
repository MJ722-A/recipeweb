# 냉장고 파먹기 레시피 북 (RecipeWeb)

> **Flutter (Web) + Firebase + 공공데이터(식품안전나라 조리식품의 레시피 DB)** 기반의 개인화 레시피 탐색·기록 웹 애플리케이션입니다.

- **배포 URL (GitHub Pages):** https://mj722-a.github.io/recipeweb/
- **GitHub 저장소:** https://github.com/MJ722-A/recipeweb

---

## 1. 프로젝트 주제

- **선정한 공공데이터 API:** 식품의약품안전처 `조리식품의 레시피 DB` (`COOKRCP01`)
- **서비스 기획 의도:**
  집에 남은 재료로 무엇을 만들지 고민할 때, 냉장고 속 재료 키워드 태그를 클릭하는 것만으로 바로 조리 가능한 레시피를 찾고, 영양성분·재료 체크리스트·조리 순서를 확인하며, 마음에 드는 레시피를 즐겨찾기하고 나만의 한줄 요리 메모와 별점을 기록할 수 있는 실용적인 웹 서비스를 기획했습니다.

---

## 2. 기능 및 구성

### 필수 기본 기능: 회원 관리 (Firebase Authentication & Firestore)
- **회원가입 / 로그인:** 이메일 형식 ID, 비밀번호(6자 이상), **이름** 입력을 통한 회원가입 및 로그인
- **자동 인증 상태 관리:** `FirebaseAuth.instance.authStateChanges()` 스트림을 통해 로그인/로그아웃 화면 자동 전환

### 자율 선택 기능
1. **탐색 및 필터링 (냉장고 파먹기 빠른 태그):**
   - `계란`, `두부`, `닭가슴살`, `김치`, `돼지고기`, `양파`, `감자`, `대파`, `시금치`, `새우`, `참치`, `버섯` 등 자주 쓰는 재료 태그를 **다중 선택**해 포함된 레시피 필터링
   - 메뉴명·재료 통합 키워드 검색 및 요리 종류(`밥`, `국&찌개`, `반찬`, `일품`, `후식`) 필터링
2. **개인화 저장 (즐겨찾기 & 마이페이지 & 주간 식단 달력):**
   - Firestore `users/{uid}/bookmarks` 컬렉션에 즐겨찾기 실시간 저장 및 삭제
   - 마이페이지에서 즐겨찾기 목록, 평균 열량(`kcal`) 요약 대시보드, **주간 달력 기반 아침·점심·저녁 식단 기록** 제공 (저장한 레시피 선택 또는 직접 메뉴 입력 지원)
3. **사용자 기록 (한줄 요리 메모 & 별점 & 재료 체크리스트):**
   - 레시피 상세 페이지에서 재료 보유 여부를 체크할 수 있는 **재료 체크리스트** 제공
   - Firestore `users/{uid}/notes` 컬렉션에 1~5점 별점과 한줄 요리 메모 작성·수정·삭제 지원

### 화면 및 기술 구성
- **기술 스택:** Flutter (Web), Firebase Authentication, Cloud Firestore, 식품안전나라 Open API (`http`), GitHub Pages
- **폴더 구조:**
  - `lib/main.dart`: 앱 진입점 및 인증 상태 라우팅
  - `lib/firebase_options.dart`: Firebase 웹 설정
  - `lib/models/recipe.dart`: 레시피 및 사용자 메모 모델
  - `lib/services/recipe_api_service.dart`: 공공데이터 API 호출·검색·필터링 서비스
  - `lib/services/firebase_service.dart`: Auth 및 Firestore CRUD 서비스
  - `lib/widgets/recipe_image*.dart`: 웹 이미지 CORS 우회 렌더링 위젯
  - `lib/pages/`: `auth_page.dart`, `home_page.dart`, `detail_page.dart`, `my_page.dart`

---

## 3. 트러블 슈팅

1. **웹 환경 이미지 CORS 및 Mixed Content 오류 해결**
   - **문제:** 공공데이터 API JSON 응답 자체는 `Access-Control-Allow-Origin: *` 헤더를 제공하지만, 레시피 이미지 URL은 `http://` 프로토콜로 내려오며 이미지 서버 응답에 CORS 헤더가 없어 Flutter Web 기본 렌더러(`Image.network`)에서 이미지가 로드되지 않는 문제가 발생했습니다.
   - **해결:**
     - `Recipe.normalizeImageUrl()`에서 `http://` URL을 `https://`로 변환하여 Mixed Content 차단을 방지했습니다.
     - 웹 환경(`dart.library.js_interop`)에서는 `HtmlElementView`와 `package:web`의 `HTMLImageElement`(`<img>`)로 직접 렌더링하고, 로드 실패 시 대체 UI가 보이도록 `RecipeImage` 위젯을 구현했습니다.

2. **메뉴명·재료 통합 검색 및 `INFO-500` 동시 접속 제한 오류 해결**
   - **문제:** 식품안전나라 API는 메뉴명(`RCP_NM`)과 재료(`RCP_PARTS_DTLS`) 파라미터가 분리되어 있어 단일 파라미터만 호출하면 검색 누락이 발생했습니다. 초기에는 `Future.wait`로 두 요청을 병렬 호출했으나, 동일 인증키 동시 요청 제한으로 `INFO-500 (현재 접속 중인 인증키입니다)` 오류가 발생했습니다.
   - **해결:** 병렬 호출을 순차 호출(`await` 후 `await`)로 변경해 동시 접속을 방지하고, `INFO-500` 응답 시 짧은 지연 후 자동 재시도(`_requestWithRetry`)하도록 개선했습니다. 또한 `RCP_SEQ` 기준으로 중복을 제거해 통합 검색 결과를 제공합니다.

3. **GitHub Pages 배포 경로(`--base-href`) 설정**
   - **문제:** GitHub Pages의 프로젝트 페이지 경로(`https://<username>.github.io/recipeweb/`)에서는 기본 루트(`/`) 기준으로 빌드하면 에셋 및 스크립트 경로가 404 오류가 발생합니다.
   - **해결:** `flutter build web --release --base-href "/recipeweb/"` 옵션을 적용해 서브 경로에서도 정상 동작하도록 빌드했습니다.

---

## 4. 회고
- 공공데이터 API를 웹 브라우저 환경(Flutter Web)에서 직접 호출할 때는 JSON API의 CORS 허용 여부뿐 아니라 **이미지 서버의 CORS 및 HTTPS 지원 여부**까지 함께 점검해야 한다는 점을 배웠습니다.
- 향후에는 즐겨찾기한 레시피를 요일별 식단표에 배치하거나, 냉장고에 보유한 재료를 계정별로 영구 저장해 앱 접속 시 자동으로 맞춤 레시피를 추천하는 기능으로 확장해 보고 싶습니다.
