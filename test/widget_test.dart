import 'package:flutter_test/flutter_test.dart';
import 'package:mini_chat_app/main.dart';

void main() {
  testWidgets('Mini Chat screen displays correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MiniChatApp());

    expect(find.text('Mini Chat'), findsOneWidget);
    expect(find.text('Type a message...'), findsOneWidget);
    expect(find.text('Good morning!'), findsOneWidget);
  });
}
