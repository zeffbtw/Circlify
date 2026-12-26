import 'dart:math';

import 'package:circlify/circlify.dart';
import 'package:circlify/src/chart_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Circlify Widget', () {
    testWidgets('renders with empty items list', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(items: []),
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);
      // CustomPaint is used for rendering the chart
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('renders with single item', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(
              items: [
                CirclifyItem(id: 'a', color: Colors.red, value: 100),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);
    });

    testWidgets('renders with multiple items', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(
              items: [
                CirclifyItem(id: 'a', color: Colors.red, value: 30),
                CirclifyItem(id: 'b', color: Colors.green, value: 40),
                CirclifyItem(id: 'c', color: Colors.blue, value: 30),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);
    });

    testWidgets('applies custom segment width', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(
              segmentWidth: 50,
              items: [
                CirclifyItem(id: 'a', color: Colors.red, value: 100),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);
    });

    testWidgets('applies custom segment spacing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(
              segmentSpacing: 10,
              items: [
                CirclifyItem(id: 'a', color: Colors.red, value: 50),
                CirclifyItem(id: 'b', color: Colors.blue, value: 50),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);
    });

    testWidgets('updates when items change', (tester) async {
      final items = <CirclifyItem>[
        CirclifyItem(id: 'a', color: Colors.red, value: 100),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                width: 200,
                height: 200,
                child: Column(
                  children: [
                    Expanded(child: Circlify(items: items)),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          items.add(CirclifyItem(
                            id: 'b',
                            color: Colors.blue,
                            value: 100,
                          ));
                        });
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.byType(Circlify), findsOneWidget);

      // Tap add button
      await tester.tap(find.text('Add'));
      await tester.pump();

      // Animation should start
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(Circlify), findsOneWidget);
    });

    testWidgets('disposes properly when removed from tree', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Circlify(
              items: [
                CirclifyItem(id: 'a', color: Colors.red, value: 100),
              ],
            ),
          ),
        ),
      );

      // Replace with different widget
      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: Text('Replaced'),
          ),
        ),
      );

      expect(find.byType(Circlify), findsNothing);
      expect(find.text('Replaced'), findsOneWidget);
    });

    testWidgets('handles rapid item changes without crash', (tester) async {
      List<CirclifyItem> items = [
        CirclifyItem(id: 'a', color: Colors.red, value: 100),
      ];

      late StateSetter updateState;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              updateState = setState;
              return SizedBox(
                width: 200,
                height: 200,
                child: Circlify(items: items),
              );
            },
          ),
        ),
      );

      // Rapid changes
      updateState(() {
        items = [
          CirclifyItem(id: 'a', color: Colors.red, value: 50),
          CirclifyItem(id: 'b', color: Colors.blue, value: 50),
        ];
      });
      await tester.pump();

      updateState(() {
        items = [
          CirclifyItem(id: 'b', color: Colors.blue, value: 100),
        ];
      });
      await tester.pump();

      updateState(() {
        items = [
          CirclifyItem(id: 'c', color: Colors.green, value: 100),
        ];
      });
      await tester.pump();

      // Let animations complete
      await tester.pumpAndSettle();

      expect(find.byType(Circlify), findsOneWidget);
    });

  });

  group('Circlify item changes during animation', () {
    const halfway = Duration(milliseconds: 75);
    SegmentTapDetails? tapped;

    setUp(() => tapped = null);

    Future<void> pumpItems(WidgetTester tester, List<String> ids) {
      return tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: Circlify(
                items: [
                  for (final id in ids) CirclifyItem(id: id, color: Colors.red, value: 50),
                ],
                onSegmentTap: (details) => tapped = details,
              ),
            ),
          ),
        ),
      );
    }

    List<String> drawnIds(WidgetTester tester) {
      return tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<CircleChartPainter>()
          .single
          .items
          .map((item) => item.id)
          .toList();
    }

    /// Taps the ring [degrees] clockwise from the start of the first segment (the left side).
    Future<void> tapRing(WidgetTester tester, double degrees) {
      final radians = (degrees + 180) * pi / 180;
      final offset = Offset(cos(radians), sin(radians)) * 80;
      return tester.tapAt(tester.getCenter(find.byType(Circlify)) + offset);
    }

    testWidgets('keeps order when removals overlap', (tester) async {
      await pumpItems(tester, ['a', 'b']);
      await pumpItems(tester, ['a']);
      await tester.pump(halfway);
      await pumpItems(tester, []);
      expect(tester.takeException(), isNull);
      expect(drawnIds(tester), ['a', 'b']);

      await tester.pumpAndSettle();
      expect(drawnIds(tester), isEmpty);
    });

    testWidgets('keeps order when removing twice at the same index', (tester) async {
      await pumpItems(tester, ['a', 'b', 'c', 'd']);
      await pumpItems(tester, ['b', 'c', 'd']);
      await tester.pump(halfway);
      await pumpItems(tester, ['c', 'd']);
      expect(drawnIds(tester), ['a', 'b', 'c', 'd']);

      // The first removal is complete, the second one is still animating
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(drawnIds(tester), ['b', 'c', 'd']);

      await tester.pumpAndSettle();
      expect(drawnIds(tester), ['c', 'd']);
    });

    testWidgets('keeps order when removing several items at once', (tester) async {
      await pumpItems(tester, ['a', 'b', 'c', 'd', 'e']);
      await pumpItems(tester, ['b', 'e']);
      expect(drawnIds(tester), ['a', 'b', 'c', 'd', 'e']);

      await tester.pumpAndSettle();
      expect(drawnIds(tester), ['b', 'e']);
    });

    testWidgets('does not duplicate an item added back during its removal', (tester) async {
      await pumpItems(tester, ['a', 'b', 'c']);
      await pumpItems(tester, ['a', 'b']);
      await tester.pump(halfway);
      await pumpItems(tester, ['a', 'b', 'c']);
      expect(drawnIds(tester), ['a', 'b', 'c']);

      await tester.pumpAndSettle();
      expect(drawnIds(tester), ['a', 'b', 'c']);
    });

    testWidgets('reports taps by index in the current list', (tester) async {
      await pumpItems(tester, ['a', 'b']);
      await tapRing(tester, 90);
      expect(tapped?.item.id, 'a');
      expect(tapped?.index, 0);

      await pumpItems(tester, ['b']);
      await tester.pump(halfway);
      await tapRing(tester, 270);
      expect(tapped?.item.id, 'b');
      expect(tapped?.index, 0);
    });

    testWidgets('ignores taps on segments that are animating out', (tester) async {
      await pumpItems(tester, ['a', 'b']);
      await pumpItems(tester, ['b']);
      await tester.pump(halfway);
      await tapRing(tester, 10);
      expect(tapped, isNull);

      await tester.pumpAndSettle();
      await pumpItems(tester, []);
      await tester.pump(halfway);
      await tapRing(tester, 10);
      expect(tapped, isNull);
    });

    testWidgets('taps match the animated segment sizes', (tester) async {
      await pumpItems(tester, ['a', 'b']);
      await pumpItems(tester, ['b']);
      await tester.pump(const Duration(milliseconds: 130));

      // `a` has shrunk, so this point now belongs to `b`
      await tapRing(tester, 120);
      expect(tapped?.item.id, 'b');
    });
  });
}
