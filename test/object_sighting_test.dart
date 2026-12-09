import 'package:do_or_die/services/gemini/object_sighting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('물건 설명 JSON을 읽는다', () {
    const raw = '''
```json
{"name":"머그컵","explain":"손잡이가 있는 잔입니다.","praise":"바로 앞에서 또렷하게 찍었어요."}
```
''';

    final sighting = parseObjectSighting(raw);

    expect(sighting.name, '머그컵');
    expect(sighting.explain, '손잡이가 있는 잔입니다.');
    expect(sighting.praise, '바로 앞에서 또렷하게 찍었어요.');
  });

  test('이름이나 칭찬이 없으면 거절한다', () {
    expect(
      () => parseObjectSighting('{"name":"컵","explain":"잔입니다.","praise":""}'),
      throwsFormatException,
    );
  });
}
