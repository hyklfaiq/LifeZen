import 'package:flutter/material.dart';

import '../app/candy.dart';
import '../models/models.dart';

const subjectPalette = [
  Candy.sky,
  Candy.lilac,
  Candy.teal,
  Candy.mint,
  Candy.sun,
  Candy.tangerine,
  Candy.pink,
  Candy(Color(0xFF8FDDF2), Color(0xFF003846), Color(0xFF00687F)),
  Candy(Color(0xFFC8EB6B), Color(0xFF2B3A00), Color(0xFF546E00)),
  Candy(Color(0xFFA9B8FF), Color(0xFF141F5C), Color(0xFF3F51C1)),
  Candy(Color(0xFFF0A8F0), Color(0xFF450A4A), Color(0xFF93309B)),
  Candy(Color(0xFFFF9B8A), Color(0xFF4F1209), Color(0xFFB53A26)),
];

String subjectKeyForScheduleItem(ScheduleItem item) {
  final code = item.courseCode?.trim();
  if (code != null && code.isNotEmpty) return code.toUpperCase();
  final name = item.courseName?.trim();
  if (name != null && name.isNotEmpty) return name.toUpperCase();
  return item.title.trim().toUpperCase();
}

/// A colour for every subject, by [subjectKeyForScheduleItem].
///
/// A subject prefers the colour its name hashes to and moves to the next free
/// one if an older subject has it. Colours only repeat after all are used, and
/// adding a class never recolours the ones already there.
Map<String, Candy> subjectColors(List<ScheduleItem> schedule) {
  final colors = <String, Candy>{};
  for (final item in [...schedule]..sort((a, b) => a.id.compareTo(b.id))) {
    final key = subjectKeyForScheduleItem(item);
    if (colors.containsKey(key)) continue;
    var hash = 5381;
    for (final unit in key.codeUnits) {
      hash = ((hash << 5) + hash + unit) & 0x7fffffff;
    }
    var index = hash % subjectPalette.length;
    if (colors.length < subjectPalette.length) {
      while (colors.containsValue(subjectPalette[index])) {
        index = (index + 1) % subjectPalette.length;
      }
    }
    colors[key] = subjectPalette[index];
  }
  return colors;
}
