import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_quill/src/rules/insert.dart';
import 'package:test/test.dart';

class _PrefixInsertRule extends InsertRule {
  const _PrefixInsertRule(this.prefix);

  final String prefix;

  @override
  Delta? applyRule(Document document, int index, {int? len, Object? data, Attribute? attribute}) {
    if (data is! String) return null;
    return Delta()
      ..retain(index + (len ?? 0))
      ..insert('$prefix$data');
  }
}

void main() {
  test('custom rules belong to their document, including all constructors', () {
    final first = Document();
    final second = Document.fromDelta(Delta()..insert('\n'));
    final third = Document.fromJson([
      {'insert': '\n'}
    ]);
    addTearDown(first.close);
    addTearDown(second.close);
    addTearDown(third.close);
    first.setCustomRules([const _PrefixInsertRule('A')]);
    second.setCustomRules([const _PrefixInsertRule('B')]);

    first.insert(0, 'x');
    second.insert(0, 'y');
    third.insert(0, 'z');

    expect(first.toPlainText(), 'Ax\n');
    expect(second.toPlainText(), 'By\n');
    expect(third.toPlainText(), 'z\n');
  });

  test('clearing one document rules preserves another document rules', () {
    final first = Document();
    final second = Document();
    addTearDown(first.close);
    addTearDown(second.close);
    first.setCustomRules([const _PrefixInsertRule('A')]);
    second.setCustomRules([const _PrefixInsertRule('B')]);
    first
      ..setCustomRules([])
      ..insert(0, 'x');
    second.insert(0, 'y');
    expect(first.toPlainText(), 'x\n');
    expect(second.toPlainText(), 'By\n');
  });

  test('registered rules do not retain a mutable caller list', () {
    final document = Document();
    addTearDown(document.close);
    final rules = [const _PrefixInsertRule('A')];
    document.setCustomRules(rules);
    rules.clear();
    document.insert(0, 'x');
    expect(document.toPlainText(), 'Ax\n');
  });
}
