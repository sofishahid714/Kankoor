import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kankor_pro/quiz_selection.dart';
import 'package:kankor_pro/sample_data.dart';

void main() {
  test('free practice selects at most five unique questions per subject', () {
    final selected = selectFreePracticeQuestions(
      createSampleQuestions(),
      random: Random(7),
    );

    expect(selected.keys, containsAll(createSampleQuestions().keys));
    for (final entry in selected.entries) {
      final available = createSampleQuestions()[entry.key]!;
      expect(
        entry.value.length,
        inInclusiveRange(min(3, available.length), min(5, available.length)),
      );
      expect(entry.value.length, lessThanOrEqualTo(available.length));
      expect(
        entry.value.map((question) => question.prompt).toSet().length,
        entry.value.length,
      );
    }
  });
}
