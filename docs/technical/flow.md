# 현재 서비스 흐름

2026-11-26 코드 기준이다. 앱이 여는 화면은 B다. A 화면 코드는 남아 있지만 앱 진입에서는 열지 않는다.

문장을 보고 인증과 패널티 중 하나로 가는 분기는 아직 없다.

## 앱을 열 때

실행이 시작되면 카카오 토큰이 없으면 저장해 둔 서버 세션을 지운다. 카카오 토큰이 있으면 그 토큰으로 `POST login/`을 호출하고, 성공하면 목표 목록을 가져온다.

스플래시 동안 로그인 여부를 본다. 카카오 토큰이나 서버 세션이 있으면 로그인한 것으로 본다. 직전 단계에서 카카오 없는 세션은 이미 지워지므로, 앱을 다시 연 직후의 로그인 상태는 카카오가 있는 경우다.

```mermaid
flowchart TD
  launch[앱 실행] --> kakao{카카오 토큰}
  kakao -->|없음| clear[서버 세션 삭제]
  kakao -->|있음| serverLogin["POST login/ 후 목표 동기화"]
  clear --> splash[스플래시]
  serverLogin --> splash
  splash --> seen{온보딩을 봤는가}
  seen -->|아니오| intro[다짐 설명]
  intro --> benefits[진행 카드 네 개]
  benefits --> allow[알림 허용 안내]
  allow --> system[시스템 알림 허용 창]
  system --> photo{첫 사진 퀘스트}
  seen -->|예| photo
  photo -->|아직| object[앞의 물건 촬영]
  object --> reward[물건 설명과 칭찬]
  reward --> signed{로그인 상태}
  photo -->|끝| signed
  signed -->|예| home[홈]
  signed -->|아니오| entry[로그인 진입]
  home --> pledge{다짐 퀘스트}
  pledge -->|아직| registerQuest[한 줄 다짐 등록]
  registerQuest --> pledgeReward[등록 보상]
```

온보딩을 끝까지 보면 다음 실행부터는 건너뛴다. 로그인 상태여도 처음 한 번은 온보딩을 연다. 알림 창에서 거절해도 다음 화면으로 간다. 온보딩 다음, 또는 온보딩을 이미 본 뒤 사진 퀘스트가 남아 있으면 바로 앞의 물건을 찍게 한다. 그 보상은 물건 설명과 칭찬이다. 그 다음 홈에서 다짐을 한 줄 등록하면 등록 보상을 준다. 두 퀘스트를 끝내면 다시 묻지 않는다.

## 로그인

```mermaid
flowchart TD
  entry[로그인 진입] --> kakaoBtn[카카오로 계속]
  kakaoBtn --> kakaoSdk[카카오 SDK]
  kakaoSdk --> postLogin["POST login/"]
  postLogin --> home[홈]
```

목표 목록 동기화는 카카오 액세스 토큰이 있을 때만 `POST goals/list/`로 간다.

## 다짐 등록

홈에서 문장을 등록하면 항상 인증 방법을 먼저 고른다.

```mermaid
flowchart TD
  home[홈 다짐 입력] --> verify[인증 방법]
  verify --> gemini["Gemini가 시각과 방법 3개"]
  gemini --> pick[방법 하나 선택]
  pick --> penalty[패널티 선택]
  penalty --> save["POST goals/create/"]
  save --> local[서버 번호로 기기에 저장]
  local --> remind[시작 5분 전 알림 예약]
```

패널티는 네 가지다.

| 코드 | 화면 이름 | 막는 범위 |
| --- | --- | --- |
| `none` | 패널티 없음 | 앱을 막지 않음 |
| `youtube` | 유튜브 금지 | 유튜브 |
| `sns` | SNS 금지 | 유튜브, 인스타그램, 페이스북 |
| `communication` | 전화, 문자, 메신저만 허용 | 전화, 문자, 카카오톡 외 |

고른 코드는 서버 목표 행에 저장된다. 기기는 그 응답의 번호로 같은 행을 둔다. 이 저장만으로 안드로이드 통제 서비스가 켜지지는 않는다.

## 인증

목표 상세에서 인증하면 카메라로 사진을 찍는다. 인증 가능 시각이 아니면 사진을 묻지 않는다. 사진이 있으면 Gemini가 `pass`, `fail`, `unclear` 중 하나로 판정하고, `POST goals/verdict/`로 서버에 저장한 뒤 기기 행을 갱신한다. `pass`이면 유튜브 통제 중지를 호출한다.

## 통제

안드로이드에서 `applyPenalty`가 호출되면 패널티 코드를 기기에 저장하고 통제 서비스를 켠다. 이 호출은 A의 패널티 현황 화면에서 한다. 서비스는 사용 정보로 앞에 있는 앱을 보고, 막힌 앱이면 오버레이를 띄운 뒤 통제 화면을 연다. 사용 정보 접근이 없으면 설정 화면으로 보낸다.

iOS의 같은 채널은 유튜브 차단 요청에 `unsupported`를 돌려주고, `applyPenalty`는 처리하지 않는다. iOS에서는 네 가지 패널티 모두 다른 앱을 막지 못한다.

통제가 켜져 있어도, 목표의 시작·종료 시각으로 서비스를 자동으로 켜고 끄는 연결은 B 등록 흐름에 없다. 시각으로 어떤 코드가 지금 유효한지 계산하는 함수는 있고, A 패널티 현황이 그 값을 서비스에 넘길 수 있다.

## 서비스 호출

화면 이동과 별도로, 앱이 바깥 서비스와 주고받는 순서다. 로그인 토큰과 Gemini 호출은 서로 다른 키를 쓴다.

```mermaid
sequenceDiagram
  participant App as Flutter 앱
  participant Kakao as 카카오
  participant Server as Django 서버
  participant Gemini as Gemini

  App->>Kakao: 카카오톡 로그인, 실패하면 카카오계정
  Kakao-->>App: 액세스 토큰
  App->>Server: POST login/ 과 액세스 토큰
  Server->>Kakao: 토큰으로 회원 조회
  Kakao-->>Server: 회원 번호와 이메일
  Server-->>App: 세션 토큰
  App->>Server: POST goals/list/ 와 카카오 액세스 토큰
  Server-->>App: 그 계정의 목표

  App->>Gemini: 다짐 문장
  Gemini-->>App: 시작 시각, 종료 시각, 인증 방법 셋
  App->>Gemini: 사진, 다짐, 고른 인증 방법
  Gemini-->>App: pass, fail, unclear
```

카카오 액세스 토큰은 카카오 SDK가 기기에 저장한다. 서버는 그 토큰을 카카오에 확인해 회원을 찾고, 우리 세션 토큰을 만들어 앱에 준다.

목표 목록을 가져올 때 앱이 보내는 값은 세션 토큰이 아니라 카카오 액세스 토큰이다.

Gemini는 사용자 토큰을 받지 않는다. 앱에 들어 있는 `GEMINI_API_KEY`로 `gemini-3.5-flash-lite`를 호출한다. 첫 사진 퀘스트는 물건 사진이고, 등록 직후에는 다짐 문장, 상세 화면에서는 인증 사진을 보낸다.
