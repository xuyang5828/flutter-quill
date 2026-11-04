import 'package:flutter/services.dart';

import '../delta/delta_diff.dart';
import '../document/document.dart';
import '../document/structs/edit_operation.dart';

/// Classifies platform edit shapes without claiming that text proves human input.
class PlatformEditSession {
  Document? _document;
  int? _compositionId;

  /// Invalidates an unfinished session when a controller changes documents.
  void reset() {
    _document?.finishComposition(commit: false);
    _document = null;
    _compositionId = null;
  }

  /// Applies one platform callback and emits composition-only lifecycle changes.
  void apply(Document document, TextEditingValue before, TextEditingValue after,
      void Function(EditOperation) write) {
    if (!identical(_document, document)) {
      reset();
      _document = document;
    }
    if (_compositionId != document.compositionId) _compositionId = null;
    final wasComposing = _isComposing(before);
    final isComposing = _isComposing(after);
    final aligned = before.text == document.toPlainText();
    if (isComposing || _compositionId != null) {
      if (_compositionId == null) {
        // Attaching midway through composition has no trustworthy starting state.
        final origin = !aligned || wasComposing
            ? EditOrigin.unknown
            : classify(before, after);
        _compositionId = document.startComposition(origin);
      }
      final id = _compositionId!;
      document.edit<void>(EditOrigin.composingCandidate, write,
          compositionId: id);
      if (isComposing) {
        final offsetsMatch = after.text == document.toPlainText();
        document.updateComposition(id,
            start: offsetsMatch ? after.composing.start : null,
            end: offsetsMatch ? after.composing.end : null);
      } else {
        document.finishComposition(commit: aligned);
        _compositionId = null;
      }
      return;
    }
    document.edit<void>(
        aligned ? classify(before, after) : EditOrigin.unknown, write);
  }

  /// Checks an active composing range, excluding collapsed confirmation markers.
  bool _isComposing(TextEditingValue value) =>
      value.composing.isValid && !value.composing.isCollapsed;

  /// Uses the original selection and unchanged surroundings before consulting diff.
  EditOrigin classify(TextEditingValue before, TextEditingValue after) {
    final selection = before.selection;
    if (!selection.isValid || selection.end > before.text.length) {
      return EditOrigin.unknown;
    }
    if (before.text == after.text) return EditOrigin.unknown;
    final prefix = before.text.substring(0, selection.start);
    final suffix = before.text.substring(selection.end);
    final matchingOutside =
        after.text.length >= prefix.length + suffix.length &&
            after.text.startsWith(prefix) &&
            after.text.endsWith(suffix);
    if (matchingOutside) {
      final replacement = after.text
          .substring(prefix.length, after.text.length - suffix.length);
      if (!selection.isCollapsed) {
        return replacement.isEmpty
            ? EditOrigin.delete
            : EditOrigin.selectedInput;
      }
      if (replacement.isNotEmpty) return EditOrigin.input;
    }
    if (selection.isCollapsed) {
      final diff =
          getDiff(before.text, after.text, after.selection.extentOffset);
      if (diff.inserted.isEmpty &&
          diff.deleted.isNotEmpty &&
          (diff.start == selection.start ||
              diff.start + diff.deleted.length == selection.start)) {
        return EditOrigin.delete;
      }
    }
    return EditOrigin.platformReplacement;
  }
}
