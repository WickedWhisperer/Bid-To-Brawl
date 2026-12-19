import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('glossy icon button invokes its callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlossyIconButton(
              icon: const Icon(Icons.add),
              onPressed: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.add));
    expect(tapped, isTrue);
  });
}
