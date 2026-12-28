/// Lesson difficulty tiers, matching the KeyNihon design spec's "andaime"
/// (scaffolding) ladder: guided -> scaffolded -> hinted -> pure recall.
///
/// The ladder repeats every [kBandSize] lessons after the first JLPT N5
/// block (lessons 1-10), so each new JLPT tier (N4, N3, ...) restarts the
/// learner at guided difficulty even though the vocabulary itself is
/// objectively harder.
enum LessonLevel { guided, scaffolded, hinted, pureRecall }

const int kFirstBandSize = 10;
const int kBandSize = 8;

LessonLevel levelForLesson(int lesson) {
  if (lesson <= kFirstBandSize) {
    if (lesson <= 2) return LessonLevel.guided;
    if (lesson <= 5) return LessonLevel.scaffolded;
    if (lesson <= 8) return LessonLevel.hinted;
    return LessonLevel.pureRecall;
  }
  final posInBand = (lesson - kFirstBandSize - 1) % kBandSize;
  if (posInBand <= 1) return LessonLevel.guided;
  if (posInBand <= 3) return LessonLevel.scaffolded;
  if (posInBand <= 5) return LessonLevel.hinted;
  return LessonLevel.pureRecall;
}

String levelLabelPt(LessonLevel level) {
  switch (level) {
    case LessonLevel.guided:
      return 'Descoberta guiada · romaji com dicas';
    case LessonLevel.scaffolded:
      return 'Scaffolding · hiragana';
    case LessonLevel.hinted:
      return 'Produção com pista · katakana';
    case LessonLevel.pureRecall:
      return 'Memória pura · revisão livre';
  }
}
