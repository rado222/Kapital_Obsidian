import 'package:flutter_test/flutter_test.dart';
import 'package:kapital/app/theme/card_skins.dart';

void main() {
  tearDown(() {
    CardSkinCatalog.setDocumentsDirPath(null);
  });

  test('encodes custom skin paths inside card_skins portably', () {
    expect(
      CardSkinCatalog.encodeCustomFilePath(
        '/var/mobile/Containers/Data/Application/OLD-UUID/Documents/card_skins/hero_123.gif',
      ),
      'file:card_skins/hero_123.gif',
    );
    expect(
      CardSkinCatalog.encodeCustomFilePath(
        r'C:\Users\User\Documents\card_skins\custom_456.jpg',
      ),
      'file:card_skins/custom_456.jpg',
    );
    expect(
      CardSkinCatalog.encodeCustomFilePath('card_skins/hero_789.png'),
      'file:card_skins/hero_789.png',
    );
  });

  test('resolves portable relative skin paths and heals legacy iOS container paths',
      () {
    CardSkinCatalog.setDocumentsDirPath(
      '/var/mobile/Containers/Data/Application/NEW-UUID/Documents/',
    );

    expect(
      CardSkinCatalog.customFilePath('file:card_skins/hero_123.gif'),
      '/var/mobile/Containers/Data/Application/NEW-UUID/Documents/card_skins/hero_123.gif',
    );
    expect(
      CardSkinCatalog.customFilePath(
        'file:/var/mobile/Containers/Data/Application/OLD-UUID/Documents/card_skins/custom_42.jpg',
      ),
      '/var/mobile/Containers/Data/Application/NEW-UUID/Documents/card_skins/custom_42.jpg',
    );
    expect(
      CardSkinCatalog.isGifPath(
        CardSkinCatalog.customFilePath('file:card_skins/hero_123.gif'),
      ),
      isTrue,
    );
  });

  test('ignores built-in skin IDs and rejects traversal segments', () {
    CardSkinCatalog.setDocumentsDirPath('/app/docs');
    expect(CardSkinCatalog.customFilePath('naruto_kurama'), isNull);
    expect(CardSkinCatalog.byId('file:card_skins/hero_123.gif'), isNull);
    expect(
      CardSkinCatalog.encodeCustomFilePath('/app/docs/card_skins/../secret.db'),
      'file:/app/docs/card_skins/../secret.db',
    );
  });
}
