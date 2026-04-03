import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../editor.dart';

/// Builds the content of the magnifier lens (without positioning).
///
/// The lens content is positioned by the plugin using global Overlay coordinates.
typedef QuillMagnifierLensBuilder = Widget Function(MagnifierInfo magnifierInfo);

/// A configuration object for the Quill magnifier.
///
/// In general, most features of the magnifier can be configured by providing
/// a [magnifierBuilder] and setting the positioning parameters.
@immutable
class QuillMagnifierConfiguration {
  /// Constructs a [QuillMagnifierConfiguration].
  ///
  /// If [magnifierBuilder] is null, no magnifier will be shown.
  const QuillMagnifierConfiguration({
    this.magnifierBuilder,
    this.size = const Size(100, 45),
    this.aboveFocalPoint = -26,
    this.dragResistance = 10,
  });

  /// The builder callback that creates the widget that renders the magnifier lens.
  ///
  /// This builder should return only the lens content (e.g. [RawMagnifier] or
  /// [CustomMagnifier]), without any [Positioned] wrapper — the plugin handles
  /// global positioning via Overlay.
  ///
  /// If null, no magnifier will be shown.
  final QuillMagnifierLensBuilder? magnifierBuilder;

  /// The size of the magnifier lens.
  ///
  /// Defaults to Size(100, 45).
  final Size size;

  /// The vertical offset of the magnifier above the focal point.
  ///
  /// Positive values move the magnifier up from the focal point.
  ///
  /// Defaults to -26.
  final double aboveFocalPoint;

  /// The drag resistance factor for the magnifier position.
  ///
  /// Higher values make the magnifier position more stable during drag.
  ///
  /// Defaults to 10.
  final double dragResistance;

  /// A configuration that disables the magnifier.
  static const QuillMagnifierConfiguration disabled =
      QuillMagnifierConfiguration();
}

/// Computes the global top-left position of the magnifier lens.
///
/// This function uses the same positioning logic as [CustomTextMagnifier]:
/// the vertical position is a blend of the caret rect center and the gesture
/// position, controlled by [dragResistance]. When `caretRect` is zero
/// (no valid caret), falls back to `globalGesturePosition` adjusted by
/// `localDragFallback`.
Offset computeQuillMagnifierGlobalTopLeft(
  MagnifierInfo info, {
  required Size lensSize,
  required double aboveFocalPoint,
  required double dragResistance,
  Offset? localDragFallback,
}) {
  if (info.caretRect == Rect.zero) {
    // Fallback: use gesture position directly
    return Offset(
      info.globalGesturePosition.dx - lensSize.width / 2,
      info.globalGesturePosition.dy - (lensSize.height - aboveFocalPoint),
    );
  }

  final verticalCenterOfCurrentLine = info.caretRect.center.dy;
  final verticalPositionOfLens = math.max(
    verticalCenterOfCurrentLine,
    verticalCenterOfCurrentLine -
        (verticalCenterOfCurrentLine - info.globalGesturePosition.dy) /
            dragResistance,
  );

  return Offset(
    info.globalGesturePosition.dx - lensSize.width / 2,
    verticalPositionOfLens - (lensSize.height - aboveFocalPoint),
  );
}

/// Builds [MagnifierInfo] for the magnifier.
///
/// This is the shared logic for building magnifier info across different
/// call sites (editor gestures and selection handle drags).
MagnifierInfo buildMagnifierInfo(
  RenderEditor renderObject,
  TextPosition position,
  Offset globalGesturePosition,
) {
  final globalRenderEditableTopLeft = renderObject.localToGlobal(Offset.zero);
  final localCaretRect = renderObject.getLocalRectForCaret(position);

  final lineAtOffset = renderObject.getLineAtOffset(position);
  final positionAtEndOfLine = TextPosition(
    offset: lineAtOffset.extentOffset,
    affinity: TextAffinity.upstream,
  );
  final positionAtBeginningOfLine = TextPosition(
    offset: lineAtOffset.baseOffset,
  );

  final lineBoundaries = Rect.fromPoints(
    renderObject.getLocalRectForCaret(positionAtBeginningOfLine).topCenter,
    renderObject.getLocalRectForCaret(positionAtEndOfLine).bottomCenter,
  );

  return MagnifierInfo(
    fieldBounds: globalRenderEditableTopLeft & renderObject.size,
    globalGesturePosition: globalGesturePosition,
    caretRect: localCaretRect.shift(globalRenderEditableTopLeft),
    currentLineBoundaries: lineBoundaries.shift(globalRenderEditableTopLeft),
  );
}

/// Default lens content builder that returns a simple magnifier lens.
Widget defaultQuillMagnifierLensBuilder(MagnifierInfo magnifierInfo) {
  return const QuillMagnifierLens();
}

/// Default lens content for the magnifier (no positioning).
class QuillMagnifierLens extends StatelessWidget {
  const QuillMagnifierLens({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.hardEdge,
      child: RawMagnifier(
        decoration: MagnifierDecoration(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          shadows: const [
            BoxShadow(
              color: Colors.black26,
              spreadRadius: 2,
              blurRadius: 5,
              offset: Offset(3, 3), // changes position of shadow
            ),
          ],
        ),
        size: const Size(100, 45),
        focalPointOffset: const Offset(5, 55),
        magnificationScale: 1.3,
      ),
    );
  }
}
