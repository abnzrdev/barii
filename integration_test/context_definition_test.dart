import 'dart:io';
import 'dart:ui' as ui;

import 'package:barii/app/barii_theme.dart';
import 'package:barii/core/database/app_database.dart';
import 'package:barii/features/dictionary/data/bundled_dictionary_pack.dart';
import 'package:barii/features/dictionary/data/sqlite_dictionary_repository.dart';
import 'package:barii/features/dictionary/presentation/dictionary_panel.dart';
import 'package:barii/features/library/data/book_import_service.dart';
import 'package:barii/features/reader/presentation/reader_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline contextual definition saves and expands on device', (
    tester,
  ) async {
    if (Platform.isWindows || Platform.isLinux) {
      await windowManager.ensureInitialized();
    }
    final storage = await Directory.systemTemp.createTemp(
      'barii-context-test-',
    );
    final database = AppDatabase.forTesting(
      NativeDatabase(File('${storage.path}/test.sqlite')),
    );
    addTearDown(() async {
      await binding.setSurfaceSize(null);
      await database.close();
      await storage.delete(recursive: true);
    });
    await database.ensurePreferences();
    await database.savePreferences(
      autoHideControls: false,
      fontSize: 26,
      lineHeight: 1.6,
      alignment: 'start',
      readingWidth: 680,
      pageMargin: 24,
      hapticsEnabled: false,
    );
    await ensureBundledDictionary(database, Directory('${storage.path}/packs'));
    final repository = SqliteDictionaryRepository(database);
    final fixture = File('${storage.path}/The Garden.txt');
    const text = 'The old garden was tranquil in the morning.';
    await fixture.writeAsString(text);
    final book = await BookImportService(
      database: database,
      storageDirectory: Directory('${storage.path}/books'),
    ).importFile(fixture.path);

    final screenshot = GlobalKey();
    Size? size;
    Widget app(ThemeData theme) => RepaintBoundary(
      key: screenshot,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(size: size),
          child: child!,
        ),
        home: ReaderScreen(
          database: database,
          book: book,
          dictionaryRepository: repository,
        ),
      ),
    );
    Future<void> capture(String name) async {
      final output = Platform.environment['BARII_EVIDENCE_DIR'];
      if (output == null) return;
      final boundary =
          screenshot.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await File(
          '$output/$name.png',
        ).writeAsBytes(bytes.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    }

    const start = 19;
    const end = 27;
    Future<void> lookup(PointerDeviceKind kind) async {
      final editable = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final word = editable
          .getBoxesForSelection(
            const TextSelection(baseOffset: start, extentOffset: end),
          )
          .first
          .toRect();
      final at = editable.localToGlobal(word.center);
      await tester.tapAt(at, kind: kind);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at, kind: kind);
      for (
        var i = 0;
        i < 60 && find.text('Save word').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
    }

    if (!Platform.isAndroid) {
      size = const Size(980, 660);
      await binding.setSurfaceSize(size);
    }
    await tester.pumpWidget(app(BariiTheme.light()));
    await tester.pumpAndSettle();
    expect(find.text(text), findsOneWidget);
    await capture('reader-before-lookup');
    await lookup(
      Platform.isAndroid ? PointerDeviceKind.touch : PointerDeviceKind.mouse,
    );
    expect(find.text('tranquil'), findsOneWidget);
    expect(find.textContaining('Source: '), findsOneWidget);
    await capture('dictionary-light');

    await tester.tap(find.text('Save word'));
    await tester.pumpAndSettle();
    final saved = (await database.vocabularyForBook(book.id)).single;
    expect(saved.word, 'tranquil');
    expect(saved.sourceOffset, start);
    expect(saved.endOffset, end);
    expect(saved.dictionarySourceName, isNotEmpty);
    expect(saved.definition, isNotEmpty);
    await tester.tap(find.text('Expand'));
    await tester.pumpAndSettle();
    expect(find.byType(DictionaryPanel), findsOneWidget);
    await tester.tap(find.byTooltip('Close dictionary'));
    await tester.pumpAndSettle();

    size = const Size(360, 620);
    await binding.setSurfaceSize(size);
    await tester.pumpWidget(app(BariiTheme.dark()));
    await tester.pumpAndSettle();
    await lookup(PointerDeviceKind.touch);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    await capture('dictionary-dark-narrow');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(text), findsOneWidget);
    expect(find.text('Saved'), findsNothing);
    expect(await database.highlightsForBite(saved.biteId!), isEmpty);
  });
}
