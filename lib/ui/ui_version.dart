enum AppUi { a, b, c, d }

const controlRouteName = '/control';

/// 앱이 여는 화면 트리. 바꾸려면 이 값을 고친다.
class UiVersion {
  UiVersion._();

  static const current = AppUi.d;
}
