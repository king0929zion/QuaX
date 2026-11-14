import 'package:flutter_test/flutter_test.dart';
import 'package:quax/halftone/schedule.dart';
import 'package:quax/main.dart' show upstreamVersionOf;
import 'package:quax/tweet/text_spacing.dart';

void main() {
  DateTime at(int hour, [int minute = 0]) => DateTime(2026, 11, 15, hour, minute);

  group('Scheduled dark mode', () {
    test('Should be dark across midnight, from 22:00 until 07:00', () {
      expect(isDarkScheduled(at(21, 59), 22, 7), isFalse);
      expect(isDarkScheduled(at(22), 22, 7), isTrue);
      expect(isDarkScheduled(at(0, 30), 22, 7), isTrue);
      expect(isDarkScheduled(at(6, 59), 22, 7), isTrue);
      expect(isDarkScheduled(at(7), 22, 7), isFalse);
      expect(isDarkScheduled(at(12), 22, 7), isFalse);
    });

    test('Should be dark within the day when the span does not cross midnight', () {
      expect(isDarkScheduled(at(12), 13, 15), isFalse);
      expect(isDarkScheduled(at(13), 13, 15), isTrue);
      expect(isDarkScheduled(at(15), 13, 15), isFalse);
    });

    test('Should never be dark when both hours are the same', () {
      for (var h = 0; h < 24; h++) {
        expect(isDarkScheduled(at(h), 8, 8), isFalse);
      }
    });

    test('Should change next at the closest of the two hours', () {
      expect(nextScheduleChange(at(12, 10), 22, 7), at(22));
      expect(nextScheduleChange(at(23), 22, 7), DateTime(2026, 11, 16, 7));
      expect(nextScheduleChange(at(22), 22, 7), DateTime(2026, 11, 16, 7), reason: 'A change at now is past');
    });

    test('Should label hours as a 24-hour clock', () {
      expect(scheduleHourLabel(7), '07:00');
      expect(scheduleHourLabel(22), '22:00');
    });
  });

  test('Should add to the line height by the chosen spacing', () {
    expect(tweetLineHeightDelta('compact'), lessThan(0));
    expect(tweetLineHeightDelta('standard'), 0);
    expect(tweetLineHeightDelta(null), 0);
    expect(tweetLineHeightDelta('relaxed'), greaterThan(0));
  });

  test('Should compare updates with the QuaX release a Halftone build is made from', () {
    expect(upstreamVersionOf('4.23.0+halftone.1'), '4.23.0');
    expect(upstreamVersionOf('4.23.0'), '4.23.0');
  });
}
