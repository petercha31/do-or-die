import '../../services/gemini/verification_options.dart';

class RegisteredGoal {
  const RegisteredGoal({
    required this.text,
    required this.verificationTitle,
    required this.responseJson,
    required this.startAt,
    required this.endAt,
    required this.penalty,
  });

  final String text;
  final String verificationTitle;
  final String responseJson;
  final DateTime startAt;
  final DateTime endAt;
  final String penalty;
}

class VerificationChoice {
  const VerificationChoice({
    required this.option,
    required this.startAt,
    required this.endAt,
  });

  final VerificationOption option;
  final DateTime startAt;
  final DateTime endAt;
}
