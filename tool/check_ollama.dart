// Optional smoke test using only the fictional text below and a local model.
import 'dart:io';

import 'package:diairy/ollama.dart';

Future<void> main() async {
  final draft = await ollamaDraft(
    transcript: '[친구] [오후 2:00] 내일도 산책하자!\n[나] [오후 2:01] 좋아, 내일도 같이 걸어 보자.',
    notes: '점심에 친구와 공원을 걸었다. 노란 은행잎이 예뻤다.',
    moodLabel: '좋음',
  );
  stdout.writeln(draft);
}
