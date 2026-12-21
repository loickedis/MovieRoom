import 'package:flutter_test/flutter_test.dart';
import 'package:movie_room/main.dart';

void main() {
  testWidgets('affiche l’écran d’accueil', (tester) async {
    await tester.pumpWidget(const MovieRoomApp());

    expect(find.text('MovieRoom'), findsOneWidget);
    expect(find.text('Créer un salon'), findsOneWidget);
    expect(find.text('Rejoindre un salon'), findsOneWidget);
  });
}
