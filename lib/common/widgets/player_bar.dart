/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:math' as math;

import 'package:PiliPlus/common/widgets/slotted_layout_helper.dart';
import 'package:flutter/rendering.dart' show BoxHitTestResult, TransformLayer;
import 'package:flutter/widgets.dart';

enum PlayerBarType { left, right, title }

class PlayerBar
    extends SlottedMultiChildRenderObjectWidget<PlayerBarType, RenderBox> {
  const PlayerBar({
    super.key,
    required this.left,
    required this.right,
    this.title,
  });

  final Widget left;
  final Widget right;
  final Widget? title;

  @override
  RenderPlayerBar createRenderObject(BuildContext context) {
    return RenderPlayerBar();
  }

  @override
  Widget? childForSlot(slot) => switch (slot) {
    .left => left,
    .right => right,
    .title => title,
  };

  @override
  Iterable<PlayerBarType> get slots => PlayerBarType.values;
}

class RenderPlayerBar extends RenderBox
    with
        SlottedContainerRenderObjectMixin<PlayerBarType, RenderBox>,
        SlottedLayoutMixin<PlayerBarType> {
  RenderBox get left => childForSlot(.left)!;
  RenderBox get right => childForSlot(.right)!;
  RenderBox? get title => childForSlot(.title);

  @override
  Iterable<PlayerBarType> get slots => PlayerBarType.values;

  Matrix4? _transform;

  @override
  void performLayout() {
    _transform = null;
    final maxWidth = constraints.maxWidth;

    // Measure the buttons and clock together. A title only gets the space left
    // between them, even if the buttons need to scale down on a narrow player.
    final c = constraints.copyWith(minWidth: 0, maxWidth: .infinity);
    final left = this.left..layout(c, parentUsesSize: true);
    final right = this.right..layout(c, parentUsesSize: true);
    final totalWidth = left.size.width + right.size.width;
    var height = math.max(left.size.height, right.size.height);

    final title = this.title;
    if (title != null) {
      title.layout(
        BoxConstraints(maxWidth: math.max(0, maxWidth - totalWidth)),
        parentUsesSize: true,
      );
      height = math.max(height, title.size.height);
      setOffset(
        title,
        Offset(left.size.width, (height - title.size.height) / 2),
      );
    }
    size = constraints.constrainDimensions(maxWidth, height);
    setOffset(left, Offset(0, (height - left.size.height) / 2));
    setOffset(
      right,
      Offset(
        math.max(maxWidth, totalWidth) - right.size.width,
        (height - right.size.height) / 2,
      ),
    );

    if (totalWidth > maxWidth) {
      final scale = maxWidth / totalWidth;
      _transform = Matrix4.identity()
        ..translateByDouble(0.0, height * (1 - scale) / 2, 0.0, 1.0)
        ..scaleByDouble(scale, scale, scale, 1.0);
    }
  }

  void defaultPaint(PaintingContext context, Offset offset) {
    for (final child in children) {
      context.paintChild(child, getOffset(child) + offset);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_transform != null) {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _transform!,
        defaultPaint,
        oldLayer: layer as TransformLayer?,
      );
    } else {
      defaultPaint(context, offset);
      layer = null;
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) {
        return super.hitTestChildren(result, position: position);
      },
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final Offset offset = getOffset(child);
    if (_transform != null) {
      transform.multiply(_transform!);
    }
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }
}
