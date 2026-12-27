import '../../../core/database/app_database.dart';
import '../domain/dictionary_repository.dart';
import '../domain/reader_word_selection.dart';
import '../domain/word_normalizer.dart';

String lookupVocabularyId(
  Book book,
  DictionaryEntry entry, {
  DictionarySense? sense,
}) =>
    '${book.id}:${sense?.id ?? entry.senses.firstOrNull?.id ?? normalizeWord(entry.word)}';

Future<void> saveLookupVocabulary({
  required AppDatabase database,
  required Book book,
  required Bite bite,
  required DictionaryEntry entry,
  required String word,
  required bool fromReading,
  ReaderWordSelection? selection,
  DictionarySense? sense,
}) async {
  final chosen = sense ?? entry.senses.firstOrNull;
  final selected = selection?.word ?? word;
  await database.saveVocabulary(
    id: lookupVocabularyId(book, entry, sense: chosen),
    word: selected,
    normalizedWord: normalizeWord(entry.word),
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
}
