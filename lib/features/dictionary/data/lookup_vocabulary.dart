import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/dictionary_repository.dart';
import '../domain/reader_word_selection.dart';
import '../domain/word_normalizer.dart';

VocabularyEntry? savedLookup(
  Iterable<VocabularyEntry> vocabulary,
  DictionaryEntry entry, {
  DictionarySense? sense,
}) {
  final chosen = sense ?? entry.senses.firstOrNull;
  final normalized = normalizeWord(entry.word);
  final matchingWords = vocabulary.where(
    (row) => row.normalizedWord == normalized,
  );
  return matchingWords
          .where(
            (row) =>
                row.dictionarySourceId == entry.sourceId &&
                row.dictionarySenseId == chosen?.id,
          )
          .firstOrNull ??
      (chosen == entry.senses.firstOrNull
          ? matchingWords
                .where(
                  (row) =>
                      row.dictionarySenseId == null &&
                      (row.dictionarySourceId == null ||
                          row.dictionarySourceId == entry.sourceId),
                )
                .firstOrNull
          : null);
}

Future<void> saveLookupVocabulary({
  required AppDatabase database,
  required Book book,
  required Bite bite,
  required DictionaryEntry entry,
  required String word,
  required bool fromReading,
  ReaderWordSelection? selection,
  DictionarySense? sense,
}) => database.transaction(() async {
  final chosen = sense ?? entry.senses.firstOrNull;
  final selected = selection?.word ?? word;
  final normalized = normalizeWord(entry.word);
  final existing = savedLookup(
    await database.vocabularyForBook(book.id),
    entry,
    sense: chosen,
  );
  final hasOccurrence =
      existing?.biteId != null ||
      existing?.sourceOffset != null ||
      existing?.canonicalLocator != null;
  if (hasOccurrence &&
      selection?.startOffset == null &&
      selection?.canonicalLocator == null) {
    return;
  }
  await database.saveVocabulary(
    id:
        existing?.id ??
        jsonEncode([book.id, entry.sourceId, chosen?.id, normalized]),
    word: selected,
    normalizedWord: normalized,
    definition: chosen?.definition ?? entry.definition,
    sourceSentence:
        selection?.context ??
        (fromReading ? sourceSentenceFor(bite.content, word) : ''),
    bookId: book.id,
    biteId: fromReading ? selection?.biteId ?? bite.id : null,
    dictionarySourceId: entry.sourceId,
    dictionarySourceName: chosen?.sourceName ?? entry.sourceName,
    partOfSpeech: chosen?.partOfSpeech ?? entry.partOfSpeech,
    pronunciation: entry.pronunciation,
    dictionaryEntryId: chosen?.entryId ?? entry.entryId,
    dictionarySenseId: chosen?.id,
    sourceOffset: selection?.startOffset,
    endOffset: selection?.endOffset,
    canonicalLocator: selection?.canonicalLocator,
    selectedText: selected,
    now: DateTime.now().toUtc(),
  );
});
