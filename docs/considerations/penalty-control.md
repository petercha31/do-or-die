구글 플레이와 애플 앱스토어의 **공식 스토어 심사 통과 및 서비스 안정성**을 기준으로 할 때, 가장 추천하는 구현 방식은 다음과 같습니다.

---

### 1. Android: `UsageStatsManager` + `Foreground Service` + `SYSTEM_ALERT_WINDOW`

안드로이드 상용 앱에서는 **`AccessibilityService`(접근성)를 배제하고 `UsageStatsManager`(사용 정보 접근) 기반으로 설계하는 것이 정석**입니다.

* **접근성 서비스를 피해야 하는 이유:**
* 구글 플레이는 2022년 이후 장애인 보조 목적이 아닌 상용 앱(앱 잠금, 광고 차단 등)의 `AccessibilityService` 사용을 매우 엄격하게 단속하며 리젝(심사 거부) 또는 계정 정지 처분을 내립니다.


* **추천 아키텍처:**
1. **백그라운드 상주:** 시스템에 의해 프로세스가 종료되지 않도록 지속적인 알림(Ongoing Notification)을 띄우는 `Foreground Service`를 등록합니다.
2. **실행 감지 (`UsageStatsManager`):** 백그라운드 주기 루프(Coroutine/Handler)에서 `queryEvents()`를 호출해 포그라운드로 올라온 최신 패키지명을 체크합니다.
3. **차단 UI 표시 (`SYSTEM_ALERT_WINDOW`):** B 앱이 감지되는 순간 최상단 오버레이 윈도우(잠금/타이머/경고 뷰)를 띄워 터치 입력을 가로챕니다. 동시에 홈 인텐트(`CATEGORY_HOME`)를 발생시켜 B 앱을 백그라운드로 내려버리는 방식을 조합합니다.


* **상용화 시 주의점:**
* 시스템 설정 화면(`Settings.ACTION_USAGE_ACCESS_SETTINGS`, `Settings.ACTION_MANAGE_OVERLAY_PERMISSION`)으로 사용자를 직접 유도해 권한을 켜도록 만드는 정교한 Onboarding UX가 필수입니다.
* 주기적 폴링에 따른 배터리 소모를 줄이기 위해 감지 인터벌(예: 300ms~500ms)을 최적화해야 합니다.



---

### 2. iOS: 공식 `Screen Time API` (`FamilyControls` + `ManagedSettings`)

iOS 상용 앱에서는 **애플 공식 Screen Time API 외에 대안이 없습니다.** (웹뷰 우회, 프로파일 설치 등 비공식 편법은 100% 리젝 대상입니다.)

* **추천 아키텍처:**
1. **권한 인가 (`FamilyControls`):** 사용자가 Face ID/Touch ID 인증을 거쳐 제어할 앱 목록을 시스템 피커(`FamilyActivityPicker`)에서 선택하도록 합니다.
2. **OS 레벨 차단 (`ManagedSettings`):** 선택된 앱 토큰(`ApplicationToken`)을 `ManagedSettingsStore.shield.applications`에 등록합니다.
3. **커스텀 화면 (`ShieldConfigurationDataSource`):** 사용자가 차단된 B 앱을 실행했을 때 시스템 차단 화면에 나타날 아이콘, 타이틀, 해제 버튼 동작을 커스텀 익스텐션으로 구현합니다.


* **상용화 시 주의점:**
* **사전 승인 필수:** 개발 착수 전, 애플 개발자 포털에서 `FamilyControls Entitlement` 신청서를 제출해 승인을 받아야 실제 기기 빌드 및 스토어 심사가 가능합니다.
* **카테고리 제한:** 앱의 카테고리가 '디지털 웰빙', '집중력 향상(포커스 타이머)', '자녀 보호' 목적이어야 승인율이 높습니다.



---

### 3. 상용화 준비 핵심 체크리스트

| 점검 항목 | Android | iOS |
| --- | --- | --- |
| **권장 기술 스택** | `UsageStatsManager` + Overlay Window | `Screen Time API` (`FamilyControls`) |
| **심사 리젝 방지 키워드** | 앱 카테고리를 "생산성/도구"로 등록, 접근성 권한 사용 배제 | "디지털 디톡스 / 스크린 타임 제어"로 Entitlement 사유 소명 |
| **차단 반응성** | 약 0.2~0.5초 딜레이 (앱 실행 직후 덮어씌움) | 0초 (OS 레벨에서 앱 실행 진입 자체를 봉쇄) |
| **개발 언어 권장** | **Kotlin 네이티브** (서비스/오버레이 라이프사이클 처리) | **Swift 네이티브** (DeviceActivity Extension 분리 빌드) |

Flutter 같은 크로스 플랫폼 프레임워크를 기반으로 하더라도, 앱 차단 코어 엔진(안드로이드 Foreground Service + 오버레이 / iOS Shield Extension)은 **각각 Kotlin과 Swift 네이티브 모듈로 작성하여 MethodChannel로 연동**하는 구조가 가장 안정적입니다.

---

### 4. 앱을 직접 켜지 않고 통제를 복귀시키는 방법

최근 앱에서 밀어 끄면 프로세스는 죽지만, 패키지는 멈춘 상태가 아니다. 이 상태에서는 알림·알람·주기 작업·포그라운드 서비스가 프로세스를 다시 깨울 수 있다.

설정 앱의 **강제 중지**는 다르다. 패키지를 멈춘 상태로 잠그고, 떠 있던 알림과 예약된 알람을 지운다. 사용자가 앱 아이콘으로 다시 열기 전에는 부팅 수신기, FCM, `WorkManager`, `AlarmManager`가 오지 않는다. 아래 세 방법도 그 버튼 이후에는 동작하지 않는다.

#### 1) 살아있는 알림 트리거에 편승

가장 단순한 방법이다. 알림을 띄우려고 `AlarmManager`의 `BroadcastReceiver.onReceive()`나 `FirebaseMessagingService.onMessageReceived()`가 호출되면, 프로세스가 백그라운드에서 잠깐 깨어난다. 그 블록에서 `UsageStatsManager`를 조회하거나 죽은 통제 서비스를 다시 시작하면, 알림이 울릴 때마다 통제도 같이 돌아온다.

실시간 폴링을 대체하지는 못한다. 알림이 없는 구간에는 감지 공백이 생긴다. 스와이프 종료 뒤에 이미 예약된 알림이 남아 있을 때 쓰는 복귀 갈고리다.

#### 2) `WorkManager` 주기 작업

실시간 감지가 아니라 일정 주기로 사용량을 볼 때 쓴다. `PeriodicWorkRequest`는 시스템의 `JobScheduler`가 돌리므로, 스와이프 종료로 프로세스가 죽어도 다음 주기에 OS가 프로세스를 살려 `UsageStatsManager`를 조회한다.

주기 작업의 최소 간격은 15분이다. 0.2~0.5초 안에 막힌 앱을 덮는 용도로는 부족하다.

#### 3) `Foreground Service` (`START_STICKY`)와 작업 제거 뒤의 단기 알람

실시간에 가깝게 감지하려면 서비스를 띄운다. `onStartCommand()`가 `START_STICKY`를 반환하면, 시스템이 프로세스를 죽인 뒤 서비스를 다시 만들 수 있다. 최근 앱에서 밀어 끌 때는 `onTaskRemoved()`에서 짧은 알람을 걸어 서비스를 다시 호출한다.

상용 스크린타임·앱 차단 앱은 이 폴링이 끊기는 것을 피하려고, OS가 프로세스 수명을 잡아 주는 `AccessibilityService`를 같이 두는 경우가 많다. 이 프로젝트는 1절의 심사 기준에 따라 접근성 서비스를 쓰지 않는다. 스와이프 종료와 재부팅 복귀는 포그라운드 서비스와 알람으로 처리한다.

**지금 구현**

* `PenaltyControlService`는 `START_STICKY`를 반환한다. 최근 앱에서 제거되거나 서비스가 죽을 때, 저장된 패널티가 `none`이 아니면 약 3초 뒤 알람으로 다시 시작한다.
* `PenaltyBootReceiver`는 재부팅과 앱 업데이트 뒤에 같은 조건으로 서비스를 켠다.
* 알림 트리거 편승과 `WorkManager` 주기 조회는 아직 없다. 상단의 "패널티 통제 중" 알림은 서비스가 살아있는 동안만 떠 있고, 눌러서 앱을 열지는 않는다.