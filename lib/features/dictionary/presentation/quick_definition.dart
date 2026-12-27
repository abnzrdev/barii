import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/database/app_database.dart';
import '../data/lookup_vocabulary.dart';
import '../data/sqlite_dictionary_repository.dart';
import '../domain/dictionary_repository.dart';
import '../domain/reader_word_selection.dart';
import '../domain/word_normalizer.dart';

class QuickDefinition extends StatelessWidget {
  const QuickDefinition({
    super.key,
    required this.word,
    required this.bounds,
    required this.entry,
    required this.busy,
    required this.onExpand,
    required this.onEnter,
    required this.onExit,
  });
  final String word;
  final Rect bounds;
  final DictionaryEntry? entry;
  final bool busy;
  final VoidCallback onExpand;
  final VoidCallback onEnter;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final scheme = Theme.of(context).colorScheme;
    if (entry == null) {
      return Positioned(
        left: bounds.right.clamp(12, math.max(12, viewport.width - 20)),
        top: bounds.bottom.clamp(
          padding.top + 8,
          math.max(padding.top + 8, viewport.height - 20),
        ),
        child: Semantics(
          label: busy ? 'Looking up $word' : 'No offline definition for $word',
          child: Icon(
            Icons.circle,
            size: 7,
            color: busy ? scheme.outline : scheme.error,
          ),
        ),
      );
    }
    final width = math.min(340.0, viewport.width - 24);
    final height = math.min(220.0, viewport.height * .4);
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _DefinitionPlacement(
          bounds: bounds,
          padding: padding,
          width: width,
          maxHeight: height,
        ),
        child: MouseRegion(
          onEnter: (_) => onEnter(),
          onExit: (_) => onExit(),
          child: Material(
            elevation: 5,
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height),
              child: InkWell(
                onTap: onExpand,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry!.word,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Tooltip(
                            message: 'More meanings',
                            child: Icon(
                              Icons.open_in_full,
                              size: 17,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Flexible(
                        child: Text(
                          entry!.definition,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Places the measured card, including text scaling, rather than a guessed
/// maximum-height box. The full-size layout itself does not absorb pointer hits.
class _DefinitionPlacement extends SingleChildLayoutDelegate {
  const _DefinitionPlacement({
    required this.bounds,
    required this.padding,
    required this.width,
    required this.maxHeight,
  });
  final Rect bounds;
  final EdgeInsets padding;
  final double width;
  final double maxHeight;
  static const gap = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final above = bounds.top - padding.top - gap * 2;
    final below =
        constraints.maxHeight - padding.bottom - bounds.bottom - gap * 2;
    final safeWidth = math.max(
      0.0,
      constraints.maxWidth - padding.horizontal - gap * 2,
    );
    final safeHeight = math.max(
      0.0,
      constraints.maxHeight - padding.vertical - gap * 2,
    );
    return BoxConstraints(
      minWidth: math.min(width, safeWidth),
      maxWidth: math.min(width, safeWidth),
      maxHeight: math.min(
        safeHeight,
        math.max(above, below).clamp(0, maxHeight),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final topEdge = padding.top + gap;
    final bottomEdge = size.height - padding.bottom - gap;
    final above = bounds.top - gap - childSize.height;
    final top = (above >= topEdge ? above : bounds.bottom + gap).clamp(
      topEdge,
      math.max(topEdge, bottomEdge - childSize.height),
    );
    final left = (bounds.center.dx - childSize.width / 2).clamp(
      padding.left + 12,
      math.max(
        padding.left + 12,
        size.width - padding.right - childSize.width - 12,
      ),
    );
    return Offset(left.toDouble(), top.toDouble());
  }

  @override
  bool shouldRelayout(_DefinitionPlacement oldDelegate) =>
      oldDelegate.bounds != bounds ||
      oldDelegate.padding != padding ||
      oldDelegate.width != width ||
      oldDelegate.maxHeight != maxHeight;
}

Future<({DictionaryEntry? entry})?> showContextDefinition({
  required BuildContext context,
  required ThemeData theme,
  required ReaderWordSelection selection,
  required Rect bounds,
  required AppDatabase database,
  required Book book,
  required Bite bite,
  required DictionaryRepository repository,
  required Future<void> Function() onSaved,
}) {
  final viewport = MediaQuery.sizeOf(context);
  final padding = MediaQuery.paddingOf(context);
  final above = bounds.top - padding.top;
  final below = viewport.height - padding.bottom - bounds.bottom;
  final useSheet = viewport.width < 380 || math.max(above, below) < 230;
  Widget card(BuildContext context) => Theme(
    data: theme,
    child: _ContextDefinition(
      selection: selection,
      database: database,
      book: book,
      bite: bite,
      repository: repository,
      onSaved: onSaved,
    ),
  );
  if (useSheet) {
    return showModalBottomSheet<({DictionaryEntry? entry})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: theme.colorScheme.surface,
      constraints: BoxConstraints(
        maxWidth: 480,
        maxHeight: viewport.height * .72,
      ),
      builder: (context) => SafeArea(top: false, child: card(context)),
    );
  }
  return showGeneralDialog<({DictionaryEntry? entry})>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120),
    pageBuilder: (context, _, _) {
      final viewport = MediaQuery.sizeOf(context);
      final padding = MediaQuery.paddingOf(context);
      return CustomSingleChildLayout(
        delegate: _DefinitionPlacement(
          bounds: bounds,
          padding: padding,
          width: math.min(
            380.0,
            math.max(0.0, viewport.width - padding.horizontal - 24),
          ),
          maxHeight: math.min(420.0, viewport.height * .62),
        ),
        child: card(context),
      );
    },
  );
}

class _ContextDefinition extends StatefulWidget {
  const _ContextDefinition({
    required this.selection,
    required this.database,
    required this.book,
    required this.bite,
    required this.repository,
    required this.onSaved,
  });

  final ReaderWordSelection selection;
  final AppDatabase database;
  final Book book;
  final Bite bite;
  final DictionaryRepository repository;
  final Future<void> Function() onSaved;

  @override
  State<_ContextDefinition> createState() => _ContextDefinitionState();
}

class _ContextDefinitionState extends State<_ContextDefinition> {
  late final _lookup = _load();
  bool _saving = false;
  bool _saved = false;
  bool _saveFailed = false;

  Future<({DictionaryEntry? entry, bool available, bool saved})> _load() async {
    final selection = widget.selection;
    final repository = widget.repository;
    final entry = await repository.lookupEntry(
      selection.word,
      context: selection.context,
      contextOffset: selection.contextOffset,
    );
    if (entry == null) {
      final available =
          repository is! SqliteDictionaryRepository ||
          await repository.hasAvailableSources();
      return (entry: null, available: available, saved: false);
    }
    final entries = await widget.database.vocabularyForBook(widget.book.id);
    final id = lookupVocabularyId(widget.book, entry);
    return (
      entry: entry,
      available: true,
      saved: entries.any(
        (row) =>
            row.id == id ||
            (row.dictionarySenseId == null &&
                row.normalizedWord == normalizeWord(entry.word)),
      ),
    );
  }

  Future<void> _save(DictionaryEntry entry) async {
    if (_saving || _saved) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await saveLookupVocabulary(
        database: widget.database,
        book: widget.book,
        bite: widget.bite,
        entry: entry,
        word: widget.selection.word,
        fromReading: true,
        selection: widget.selection,
      );
      if (mounted) setState(() => _saved = true);
      await widget.onSaved();
    } catch (_) {
      if (mounted && !_saved) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    void close() => Navigator.of(context).pop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: 'Offline definition',
          explicitChildNodes: true,
          child: Material(
            elevation: 7,
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: FutureBuilder(
              future: _lookup,
              builder: (context, snapshot) {
                final result = snapshot.data;
                final entry = result?.entry;
                final saved = _saved || result?.saved == true;
                final sense = entry?.senses.firstOrNull;
                final part = sense?.partOfSpeech ?? entry?.partOfSpeech;
                final pronunciation = entry?.pronunciation;
                return SingleChildScrollView(
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Semantics(
                                header: true,
                                child: Text(
                                  entry?.word ?? widget.selection.word,
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close definition',
                            onPressed: close,
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      if (entry == null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            snapshot.hasError
                                ? 'Could not look up this word.'
                                : result == null
                                ? 'Looking up definition…'
                                : result.available
                                ? 'No offline definition found.'
                                : 'No offline dictionary source is available.',
                          ),
                        )
                      else ...[
                        if (pronunciation != null &&
                            pronunciation.trim().isNotEmpty)
                          Text(pronunciation, style: theme.textTheme.bodySmall),
                        if (part != null && part.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: scheme.surfaceContainerHighest,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                child: Text(
                                  part,
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            sense?.definition ?? entry.definition,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Source: ${sense?.sourceName ?? entry.sourceName}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (_saveFailed)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            'Could not save this word.',
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      const Divider(height: 17),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (entry != null)
                            TextButton.icon(
                              onPressed: saved || _saving
                                  ? null
                                  : () => _save(entry),
                              icon: Icon(
                                saved
                                    ? Icons.bookmark_added
                                    : Icons.bookmark_border,
                              ),
                              label: Text(
                                saved
                                    ? 'Saved'
                                    : _saving
                                    ? 'Saving…'
                                    : 'Save word',
                              ),
                            ),
                          TextButton.icon(
                            onPressed: result == null && !snapshot.hasError
                                ? null
                                : () =>
                                      Navigator.of(context).pop((entry: entry)),
                            icon: const Icon(Icons.north_east, size: 16),
                            label: const Text('Expand'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
