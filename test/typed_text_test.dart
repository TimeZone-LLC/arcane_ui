import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('should keep what is typed while the app holds the older text', () {
    final TypedText field = TypedText('a')..typed('ab');
    expect(field.takes('a'), isFalse);
    expect(field.takes('a'), isFalse);
  });

  test('should pass over the texts that the app is still catching up with', () {
    final TypedText field = TypedText('')
      ..typed('a')
      ..typed('ab')
      ..typed('abc');
    expect(field.takes('a'), isFalse);
    expect(field.takes('ab'), isFalse);
    expect(field.takes('ab'), isFalse);
    expect(field.takes('abc'), isFalse);
    // Now it has caught up, so an older text is a step back.
    expect(field.takes('ab'), isTrue);
  });

  test('should take what the app makes of a text at once', () {
    final TypedText field = TypedText('1')..typed('1 2');
    expect(field.takes('12'), isTrue);
  });

  test('should let a text that the app has refused wait for the reader', () {
    final TypedText field = TypedText('12')..typed('12x');
    expect(field.takes('12'), isFalse);
    field.settle();
    expect(field.takes('12'), isTrue);
  });

  test('should take a text from elsewhere', () {
    final TypedText field = TypedText('a')..typed('ab');
    expect(field.takes('Welcome'), isTrue);
    expect(field.takes('Welcome'), isTrue);
  });

  test('should take the text of the app once the reader has left', () {
    final TypedText field = TypedText('a')
      ..typed('ab')
      ..settle();
    expect(field.takes('a'), isTrue);
  });
}
