enum AppUi { a, b }

const controlRouteName = '/control';

/// 앱이 보여주는 화면. A는 숨기고 B만 연다.
class UiVersion {
  UiVersion._();

  static AppUi current = AppUi.b;

  /// 테스트는 저장소를 읽거나 쓰지 않는다.
  static var remember = true;

  static Future<void> load() async {
    current = AppUi.b;
  }

  static Future<void> select(AppUi ui) async {
    current = ui == AppUi.a ? AppUi.b : ui;
  }
}
