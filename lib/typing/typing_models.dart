class TypingRecord {
  final String mode;
  final int wpm;
  final double accuracy;
  final int mistakes;
  final String timeLabel;

  const TypingRecord({
    required this.mode,
    required this.wpm,
    required this.accuracy,
    required this.mistakes,
    required this.timeLabel,
  });
}

class SscPassage {
  final String title;
  final String text;

  const SscPassage({required this.title, required this.text});
}
