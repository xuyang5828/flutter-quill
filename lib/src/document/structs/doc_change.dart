import 'package:flutter/foundation.dart' show immutable;

import '../../../quill_delta.dart';
import '../document.dart';
import 'edit_operation.dart';

@immutable
class DocChange implements DocumentEditEvent {
  const DocChange(
    this.before,
    this.change,
    this.source, {
    this.after,
    this.operation,
    this.beforeRevision = -1,
    this.revision = -1,
  });

  /// Document state before [change].
  final Delta before;

  /// Change delta applied to the document.
  final Delta change;

  /// Document state after [change], when supplied by the document mutation path.
  final Delta? after;

  /// The source of this change.
  final ChangeSource source;

  /// Immutable command information captured when this mutation was applied.
  final EditOperation? operation;
  final int beforeRevision;
  @override
  final int revision;

  /// A local change without command metadata has an unknown business origin.
  EditOrigin get origin => operation?.origin ?? EditOrigin.unknown;
}
