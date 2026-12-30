/// Pure Dart domain models for travel intent parsing and confirmation (zero Flutter/Dio imports).
class ChatTurn {
  const ChatTurn({
    required this.role,
    required this.content,
    this.parsedIntent,
  });

  final String role; // 'user' | 'assistant'
  final String content;
  final TravelIntent? parsedIntent;

  Map<String, dynamic> toWire() => {'role': role, 'content': content};
}

class TravelIntent {
  const TravelIntent({
    this.destination,
    this.daysCount,
    this.startDate,
    this.companions,
    this.budget,
    this.rhythm,
    this.styles = const [],
    this.constraints = const [],
    this.inputSource = 'text',
    this.rawInput,
  });

  factory TravelIntent.fromJson(
    Map<String, dynamic> json, {
    String inputSource = 'text',
    String? rawInput,
  }) {
    return TravelIntent(
      destination: json['destination'] as String?,
      daysCount: json['days_count'] as int?,
      startDate: json['start_date'] as String?,
      companions: json['companions'] as String?,
      budget: json['budget'] as int?,
      rhythm: json['rhythm'] as String?,
      styles: (json['styles'] as List<dynamic>? ?? const []).cast<String>(),
      constraints: (json['constraints'] as List<dynamic>? ?? const []).cast<String>(),
      inputSource: inputSource,
      rawInput: rawInput,
    );
  }

  final String? destination;
  final int? daysCount;
  final String? startDate;
  final String? companions;
  final int? budget;
  final String? rhythm;
  final List<String> styles;
  final List<String> constraints;
  final String inputSource;
  final String? rawInput;

  bool get canSubmit =>
      (destination != null && destination!.trim().isNotEmpty) &&
      (daysCount != null && daysCount! >= 1 && daysCount! <= 10);

  TravelIntent copyWith({
    String? destination,
    int? daysCount,
    String? startDate,
    String? companions,
    int? budget,
    String? rhythm,
    List<String>? styles,
    List<String>? constraints,
    String? inputSource,
    String? rawInput,
  }) {
    return TravelIntent(
      destination: destination ?? this.destination,
      daysCount: daysCount ?? this.daysCount,
      startDate: startDate ?? this.startDate,
      companions: companions ?? this.companions,
      budget: budget ?? this.budget,
      rhythm: rhythm ?? this.rhythm,
      styles: styles ?? this.styles,
      constraints: constraints ?? this.constraints,
      inputSource: inputSource ?? this.inputSource,
      rawInput: rawInput ?? this.rawInput,
    );
  }

  Map<String, dynamic> toGenerateRequest() {
    return {
      'destination': destination?.trim() ?? '',
      'days_count': daysCount ?? 3,
      'start_date': startDate,
      'companions': companions ?? '情侣双人',
      'rhythm': rhythm ?? '松弛慢游',
      'budget': budget ?? 5000,
      'styles': styles,
      'constraints': constraints,
      'input_source': inputSource,
      'raw_input': rawInput,
    };
  }
}

class IntentParseResult {
  const IntentParseResult({
    required this.intent,
    required this.missing,
    this.followUp,
  });

  final TravelIntent intent;
  final List<String> missing;
  final String? followUp;
}

class SubmittedJob {
  const SubmittedJob({
    required this.jobId,
    required this.tripId,
  });

  final String jobId;
  final String tripId;
}
