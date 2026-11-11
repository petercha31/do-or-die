class PenaltyOption {
  const PenaltyOption({
    required this.code,
    required this.title,
    required this.description,
  });

  final String code;
  final String title;
  final String description;
}

const penaltyOptions = <PenaltyOption>[
  PenaltyOption(
    code: 'none',
    title: '패널티 없음',
    description: '앱을 막지 않습니다',
  ),
  PenaltyOption(
    code: 'youtube',
    title: '유튜브 금지',
    description: '유튜브만 막습니다',
  ),
  PenaltyOption(
    code: 'sns',
    title: 'SNS 금지',
    description: '유튜브, 인스타그램, 페이스북을 막습니다',
  ),
  PenaltyOption(
    code: 'communication',
    title: '전화, 문자, 메신저만 허용',
    description: '전화, 문자, 카카오톡만 남기고 나머지를 막습니다',
  ),
];

PenaltyOption penaltyByCode(String code) {
  for (final option in penaltyOptions) {
    if (option.code == code) {
      return option;
    }
  }
  return penaltyOptions.first;
}
