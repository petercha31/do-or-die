import 'dart:convert';

class ObjectSighting {
  const ObjectSighting({
    required this.name,
    required this.explain,
    required this.praise,
  });

  final String name;
  final String explain;
  final String praise;
}

ObjectSighting parseObjectSighting(String raw) {
  final decoded = jsonDecode(_stripJsonFence(raw));
  if (decoded is! Map) {
    throw const FormatException('물건 설명이 아닙니다');
  }
  final name = _read(decoded, const ['name', '이름']);
  final explain = _read(decoded, const ['explain', '설명']);
  final praise = _read(decoded, const ['praise', '칭찬']);
  if (name.isEmpty || explain.isEmpty || praise.isEmpty) {
    throw const FormatException('물건 설명이 없습니다');
  }
  return ObjectSighting(name: name, explain: explain, praise: praise);
}

String _stripJsonFence(String raw) {
  var text = raw.trim();
  if (!text.startsWith('```')) {
    return text;
  }
  final firstLineEnd = text.indexOf('\n');
  if (firstLineEnd == -1) {
    return text;
  }
  text = text.substring(firstLineEnd + 1);
  if (text.endsWith('```')) {
    text = text.substring(0, text.length - 3);
  }
  return text.trim();
}

String _read(Map<dynamic, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return '';
}
