// Adapted from fluent_ui 4.18.1, lib/src/controls/form/combo_box.dart.
// Upstream owns layout, scroll, keyboard and accessibility. This app-side
// copy only exists because upstream has no popup decoration or motion hook.
// Upstream LICENSE (BSD-3-Clause):
// Copyright 2020 Bruno D'Luka
//
// Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:
//
// 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
//
// 3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart' hide ComboBoxBuilder;
import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';

import '../brand.dart';
import '../pane_motion.dart';

const int managerChoiceOpenMs = 144;
const int managerChoiceCloseMs = 92;
const double _pickerHeight = 32;
const Duration _kComboBoxSearchDuration = Duration(milliseconds: 500);
const double _kMenuItemBottomPadding = 6;
const EdgeInsets _kMenuItemPadding = EdgeInsets.symmetric(horizontal: 12);
const EdgeInsetsGeometry _kAlignedButtonPadding = EdgeInsetsDirectional.only(
  start: 11,
  end: 15,
);
const EdgeInsetsDirectional _kListPadding = EdgeInsetsDirectional.only(
  top: _kMenuItemBottomPadding,
  bottom: _kMenuItemBottomPadding,
);

/// The default height of a combo box item.
const double _kComboBoxItemHeight = _pickerHeight + _kMenuItemBottomPadding;

/// A builder to customize combo box buttons.
///
/// Used by [ManagerComboBox.selectedItemBuilder].
typedef ComboBoxBuilder = List<Widget> Function(BuildContext context);

// Do not use the platform-specific default scroll configuration.
// ManagerComboBox menus should not overscroll or display an overscroll indicator.
class _ComboBoxScrollBehavior extends FluentScrollBehavior {
  const _ComboBoxScrollBehavior();

  @override
  TargetPlatform getPlatform(BuildContext context) => defaultTargetPlatform;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

class _ComboBoxItemContainer extends StatelessWidget {
  const _ComboBoxItemContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final hasPadding = _ContainerWithoutPadding.of(context) == null;
    final states = HoverButton.maybeOf(context)?.states ?? <WidgetState>{};
    final foregroundColor = states.isDisabled
        ? theme.resources.textFillColorDisabled
        : states.isPressed
        ? theme.resources.textFillColorTertiary
        : states.isHovered
        ? theme.resources.textFillColorSecondary
        : theme.resources.textFillColorPrimary;
    final densityAdjustment = theme.visualDensity.baseSizeAdjustment.dy;
    final minimumHeight = math.max<double>(
      0,
      (hasPadding
              ? _kComboBoxItemHeight
              : _kComboBoxItemHeight - _kMenuItemBottomPadding) +
          densityAdjustment,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minimumHeight),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: foregroundColor),
          child: IconTheme.merge(
            data: IconThemeData(color: foregroundColor),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ContainerWithoutPadding extends InheritedWidget {
  const _ContainerWithoutPadding({required super.child});

  static _ContainerWithoutPadding? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ContainerWithoutPadding>();

  @override
  bool updateShouldNotify(_ContainerWithoutPadding oldWidget) => true;
}

/// An item in a menu created by a [ManagerComboBox].
///
/// The type `T` is the type of the value the entry represents. All the entries
/// in a given menu must represent values with consistent types.
class ManagerComboBoxItem<T> extends _ComboBoxItemContainer {
  /// Creates an item for a combo box menu.
  const ManagerComboBoxItem({
    required super.child,
    super.key,
    this.onTap,
    this.value,
    this.enabled = true,
    this.searchLabel,
  });

  /// Called when the combo box menu item is tapped.
  final VoidCallback? onTap;

  /// The value to return if the user selects this menu item.
  final T? value;

  /// Whether this item is enabled.
  final bool enabled;

  /// The text used by keyboard type-ahead search.
  ///
  /// This is useful when [child] is a custom widget. If it is null, a direct
  /// [Text] child is used when one is available.
  final String? searchLabel;
}

Rect _popupBounds(MediaQueryData media, Size size) {
  final safe = media.padding;
  // Keep a few pixels for the border and shadow, even at the window edge.
  final insetX = math.min(
    12.0,
    math.max(0.0, (size.width - safe.horizontal) / 4),
  );
  final insetY = math.min(
    12.0,
    math.max(0.0, (size.height - safe.vertical) / 4),
  );
  return Rect.fromLTRB(
    safe.left + insetX,
    safe.top + insetY,
    size.width - safe.right - insetX,
    size.height - safe.bottom - insetY,
  );
}

class _ComboBoxPopupLayout extends SingleChildLayoutDelegate {
  const _ComboBoxPopupLayout({
    required this.anchorRect,
    required this.bounds,
    required this.popupConstraints,
    required this.preferredWidth,
    required this.textDirection,
    required this.selectedIndex,
    required this.estimatedItemHeight,
    required this.scrollOffset,
  });

  final Rect anchorRect;
  final Rect bounds;
  final BoxConstraints? popupConstraints;
  final double preferredWidth;
  final TextDirection textDirection;
  final int? selectedIndex;
  final double estimatedItemHeight;
  final double scrollOffset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final availableWidth = math.max<double>(0, bounds.width);
    final availableHeight = math.max<double>(0, bounds.height);
    final requested = popupConstraints;
    final requestedMinWidth = requested?.minWidth ?? 0;
    final desiredWidth = math.max<double>(preferredWidth, requestedMinWidth);
    final maxWidth = math.min<double>(
      availableWidth,
      requested?.hasBoundedWidth ?? false
          ? math.min(requested!.maxWidth, desiredWidth)
          : desiredWidth,
    );
    final maxHeight = math.min<double>(
      availableHeight,
      requested?.hasBoundedHeight ?? false
          ? requested!.maxHeight
          : availableHeight,
    );
    final minWidth = math.min<double>(
      maxWidth,
      math.max<double>(
        requested?.minWidth ?? 0,
        math.min<double>(anchorRect.width, maxWidth),
      ),
    );
    final minHeight = math.min<double>(maxHeight, requested?.minHeight ?? 0);

    return BoxConstraints(
      minWidth: minWidth,
      maxWidth: maxWidth,
      minHeight: minHeight,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maximumLeft = math.max(bounds.left, bounds.right - childSize.width);
    final preferredLeft = textDirection == TextDirection.rtl
        ? anchorRect.right - childSize.width
        : anchorRect.left;
    final left = clampDouble(preferredLeft, bounds.left, maximumLeft);

    final double preferredTop;
    if (selectedIndex == null) {
      final below = anchorRect.bottom;
      final above = anchorRect.top - childSize.height;
      preferredTop =
          below + childSize.height <= bounds.bottom || below <= bounds.top
          ? below
          : above;
    } else {
      final selectedStart =
          _kListPadding.top +
          selectedIndex! * estimatedItemHeight -
          scrollOffset;
      final selectedCenter = selectedStart + estimatedItemHeight / 2;
      preferredTop = anchorRect.center.dy - selectedCenter;
    }

    final maximumTop = math.max(bounds.top, bounds.bottom - childSize.height);
    final top = clampDouble(preferredTop, bounds.top, maximumTop);
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_ComboBoxPopupLayout oldDelegate) {
    return anchorRect != oldDelegate.anchorRect ||
        bounds != oldDelegate.bounds ||
        popupConstraints != oldDelegate.popupConstraints ||
        preferredWidth != oldDelegate.preferredWidth ||
        textDirection != oldDelegate.textDirection ||
        selectedIndex != oldDelegate.selectedIndex ||
        estimatedItemHeight != oldDelegate.estimatedItemHeight ||
        scrollOffset != oldDelegate.scrollOffset;
  }
}

class _ComboBoxPopup<T> extends StatefulWidget {
  const _ComboBoxPopup({
    required this.items,
    required this.selectedIndex,
    required this.activeIndex,
    required this.openFromBelow,
    required this.keyboardActiveIndex,
    required this.itemPadding,
    required this.estimatedItemHeight,
    required this.style,
    required this.popupColor,
    required this.elevation,
    required this.animation,
    required this.scrollController,
    required this.anchorCenterGlobalY,
    required this.searchLabel,
    required this.onActiveChanged,
    required this.onSelected,
    super.key,
  });

  final List<ManagerComboBoxItem<T>> items;
  final int? selectedIndex;
  final int? activeIndex;
  final bool openFromBelow;
  final int? keyboardActiveIndex;
  final EdgeInsets itemPadding;
  final double estimatedItemHeight;
  final TextStyle style;
  final Color? popupColor;
  final int elevation;
  final AnimationController animation;
  final ScrollController scrollController;
  final double anchorCenterGlobalY;
  final String? Function(ManagerComboBoxItem<T>) searchLabel;
  final ValueChanged<int> onActiveChanged;
  final ValueChanged<int> onSelected;

  @override
  State<_ComboBoxPopup<T>> createState() => _ComboBoxPopupState<T>();
}

class _ComboBoxPopupState<T> extends State<_ComboBoxPopup<T>> {
  final GlobalKey _viewportKey = GlobalKey(
    debugLabel: 'ManagerComboBox popup viewport',
  );
  final GlobalKey _activeItemKey = GlobalKey(
    debugLabel: 'ManagerComboBox active item',
  );
  int _correctionAttempts = 0;
  late final CurvedAnimation _fade;
  late final CurvedAnimation _travel;

  @override
  void initState() {
    super.initState();
    _fade = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0, .78, curve: Curves.easeOutQuad),
      reverseCurve: Curves.easeOutQuad.flipped,
    );
    _travel = CurvedAnimation(
      parent: widget.animation,
      curve: MotionSpec.popover,
      reverseCurve: MotionSpec.retreat.flipped,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.animation.value < 1) {
        widget.animation.forward(from: 0);
      }
    });
    _scheduleCorrection();
  }

  @override
  void didUpdateWidget(covariant _ComboBoxPopup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchorCenterGlobalY != widget.anchorCenterGlobalY ||
        oldWidget.scrollController != widget.scrollController) {
      _scheduleCorrection();
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    _travel.dispose();
    super.dispose();
  }

  void ensureActiveVisible() => _scheduleCorrection();

  void _scheduleCorrection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.scrollController.hasClients) return;
      final itemContext = _activeItemKey.currentContext;
      final viewportContext = _viewportKey.currentContext;
      if (itemContext == null || viewportContext == null) {
        // ListView is lazy. Home/End and type-ahead can land on a row that
        // has not yet been built, so materialize it before measuring it.
        final index = widget.activeIndex;
        if (index != null && _correctionAttempts++ < 5) {
          final position = widget.scrollController.position;
          final guess = clampDouble(
            _kListPadding.top +
                index * widget.estimatedItemHeight -
                position.viewportDimension / 2,
            position.minScrollExtent,
            position.maxScrollExtent,
          );
          if ((position.pixels - guess).abs() > .5) {
            widget.scrollController.jumpTo(guess);
          }
          _scheduleCorrection();
          WidgetsBinding.instance.ensureVisualUpdate();
        }
        return;
      }
      _correctionAttempts = 0;
      final itemBox = itemContext.findRenderObject();
      final viewportBox = viewportContext.findRenderObject();
      if (itemBox is! RenderBox || viewportBox is! RenderBox) return;
      final itemTop = itemBox.localToGlobal(Offset.zero).dy;
      final itemCenter = itemTop + itemBox.size.height / 2;
      final viewportTop = viewportBox.localToGlobal(Offset.zero).dy;
      final viewportBottom = viewportTop + viewportBox.size.height;
      final desiredCenter = clampDouble(
        widget.anchorCenterGlobalY + _travelOffset(context).dy,
        viewportTop + itemBox.size.height / 2,
        viewportBottom - itemBox.size.height / 2,
      );
      final target = clampDouble(
        widget.scrollController.offset + itemCenter - desiredCenter,
        widget.scrollController.position.minScrollExtent,
        widget.scrollController.position.maxScrollExtent,
      );
      if ((target - widget.scrollController.offset).abs() > .5) {
        widget.scrollController.jumpTo(target);
      }
    });
  }

  Widget _buildItem(BuildContext context, int index) {
    final item = widget.items[index];
    final isActive = widget.activeIndex == index;
    final isSelected = widget.selectedIndex == index;
    final isKeyboardActive = widget.keyboardActiveIndex == index;
    final showSelectionIndicator = isSelected || isKeyboardActive;

    final semantics = Semantics(
      button: true,
      enabled: item.enabled,
      selected: isSelected,
      focused: isActive,
      label: widget.searchLabel(item),
      child: HoverButton(
        focusEnabled: false,
        actionsEnabled: false,
        onPointerEnter: item.enabled
            ? (_) => widget.onActiveChanged(index)
            : null,
        onPressed: item.enabled ? () => widget.onSelected(index) : null,
        builder: (context, states) {
          final theme = FluentTheme.of(context);
          final tokens = context.tokens;
          final visualStates = <WidgetState>{
            ...states,
            if (isActive) WidgetState.focused,
          };
          final isHighlighted =
              tokens.highContrast &&
              item.enabled &&
              (isActive || states.isHovered || states.isPressed);
          final background = tokens.highContrast
              ? (isHighlighted
                    ? tokens.captionNeutralHoverFill
                    : Colors.transparent)
              : ButtonThemeData.uncheckedInputColor(
                  theme,
                  visualStates,
                  transparentWhenNone: true,
                );
          final foregroundColor = !item.enabled
              ? theme.resources.textFillColorDisabled
              : isHighlighted
              ? tokens.captionNeutralHoverInk
              : isActive
              ? theme.resources.textFillColorPrimary
              : null;
          final pillColor = isHighlighted
              ? tokens.captionNeutralHoverInk
              : tokens.highContrast
              ? tokens.infoStroke
              : theme.accentColor == ModAvdBrand.accent
              ? ModAvdBrand.coral
              : theme.accentColor.defaultBrushFor(theme.brightness);
          return Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  padding: EdgeInsetsDirectional.only(
                    start: widget.itemPadding.left,
                    end: widget.itemPadding.right + (isSelected ? 24 : 0),
                  ),
                  child: DefaultTextStyle.merge(
                    style: widget.style.copyWith(color: foregroundColor),
                    child: IconTheme.merge(
                      data: IconThemeData(color: foregroundColor),
                      child: _ComboBoxItemContainer(child: item.child),
                    ),
                  ),
                ),
                if (showSelectionIndicator)
                  PositionedDirectional(
                    top: 0,
                    bottom: 0,
                    start: 0,
                    child: Center(
                      child: Container(
                        key: const ValueKey('combo-box-selection-indicator'),
                        width: 3,
                        height: states.isPressed ? 12 : 16,
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                    ),
                  ),
                if (isSelected)
                  PositionedDirectional(
                    end: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: WindowsIcon(
                        WindowsIcons.check_mark,
                        size: 10,
                        color: isHighlighted
                            ? tokens.captionNeutralHoverInk
                            : theme.resources.textFillColorPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    return KeyedSubtree(
      key: isActive ? _activeItemKey : null,
      child: KeyedSubtree(key: item.key, child: semantics),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final content = ScrollConfiguration(
      behavior: const _ComboBoxScrollBehavior(),
      child: ListView.builder(
        key: _viewportKey,
        controller: widget.scrollController,
        primary: false,
        shrinkWrap: true,
        padding: _kListPadding,
        itemCount: widget.items.length,
        itemBuilder: _buildItem,
      ),
    );
    final highContrast = tokens.highContrast;
    final stroke = tokens.flyoutStroke;
    const radius = BorderRadius.all(Radius.circular(8));
    final fill = highContrast
        ? tokens.flyoutFill
        : widget.popupColor ?? tokens.flyoutFill;
    final decorated = DecoratedBox(
      key: const ValueKey('manager-choice-surface'),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        boxShadow: highContrast || widget.elevation <= 0
            ? null
            : tokens.flyoutShadows,
      ),
      position: DecorationPosition.background,
      // Clip the list and its scrollbar, never the outer shadow.
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: stroke, width: tokens.strokeWidth),
          ),
          child: DefaultTextStyle.merge(style: widget.style, child: content),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _travel,
      child: decorated,
      builder: (context, child) => IgnorePointer(
        ignoring: widget.animation.status == AnimationStatus.reverse,
        child: Transform.translate(
          offset: _travelOffset(context),
          child: FadeTransition(
            key: const ValueKey('manager-choice-fade'),
            opacity: MotionSpec.reduced(context)
                ? const AlwaysStoppedAnimation(1.0)
                : _fade,
            child: child,
          ),
        ),
      ),
    );
  }

  Offset _travelOffset(BuildContext context) => MotionSpec.reduced(context)
      ? Offset.zero
      : Offset(0, (widget.openFromBelow ? 5 : -5) * (1 - _travel.value));
}

/// A combo box (also known as a drop-down list) lets the user select from a
/// list of items.
///
/// The popup is rendered in the nearest [Overlay] using [OverlayPortal]. This
/// keeps a popup attached to a dialog or nested overlay while it is open.
class ManagerComboBox<T> extends StatefulWidget {
  /// Creates a combo box button.
  const ManagerComboBox({
    required this.items,
    super.key,
    this.selectedItemBuilder,
    this.value,
    this.placeholder,
    this.disabledPlaceholder,
    this.onChanged,
    this.onTap,
    this.onOpen,
    this.onClose,
    this.elevation = 8,
    this.style,
    this.icon = const WindowsIcon(WindowsIcons.chevron_down),
    this.iconDisabledColor,
    this.iconEnabledColor,
    this.iconSize = 12.0,
    this.isExpanded = false,
    this.focusColor,
    this.focusNode,
    this.autofocus = false,
    this.popupColor,
    this.popupConstraints,
  });

  /// The list of items the user can select.
  final List<ManagerComboBoxItem<T>>? items;

  /// The value of the currently selected [ManagerComboBoxItem].
  final T? value;

  /// A placeholder displayed when no item is selected.
  final Widget? placeholder;

  /// A placeholder displayed when the combo box is disabled and empty.
  final Widget? disabledPlaceholder;

  /// Called when the user selects an item.
  final ValueChanged<T?>? onChanged;

  /// Called when the combo box control is tapped.
  final VoidCallback? onTap;

  /// Called once after the popup starts opening.
  final VoidCallback? onOpen;

  /// Called once after an opened popup finishes closing.
  final VoidCallback? onClose;

  /// The z-coordinate at which to place the popup when open.
  final int elevation;

  /// The text style used by the control and popup items.
  final TextStyle? style;

  /// The icon displayed at the end of the control.
  final Widget icon;

  /// The color of an icon when the control is disabled.
  final Color? iconDisabledColor;

  /// The color of an icon when the control is enabled.
  final Color? iconEnabledColor;

  /// The size used for the control icon.
  final double iconSize;

  /// Whether the control fills the width available to it.
  final bool isExpanded;

  /// The color used for the control's focused state.
  final Color? focusColor;

  /// The focus node used by the control.
  final FocusNode? focusNode;

  /// Whether the control requests focus when it is first built.
  final bool autofocus;

  /// The background color of the popup.
  final Color? popupColor;

  /// Optional popup size constraints.
  ///
  /// The constraints are intersected with the available overlay bounds. The
  /// popup can therefore never extend outside the application viewport.
  final BoxConstraints? popupConstraints;

  /// A builder for the selected control content.
  final ComboBoxBuilder? selectedItemBuilder;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('itemCount', items?.length ?? 0))
      ..add(
        ObjectFlagProperty<ComboBoxBuilder?>.has(
          'selectedItemBuilder',
          selectedItemBuilder,
        ),
      )
      ..add(ObjectFlagProperty<Widget?>.has('placeholder', placeholder))
      ..add(
        ObjectFlagProperty<Widget?>.has(
          'disabledPlaceholder',
          disabledPlaceholder,
        ),
      )
      ..add(
        FlagProperty(
          'enabled',
          value: onChanged != null,
          defaultValue: true,
          ifFalse: 'disabled',
        ),
      )
      ..add(IntProperty('elevation', elevation, defaultValue: 8))
      ..add(DoubleProperty('iconSize', iconSize, defaultValue: 12))
      ..add(
        FlagProperty(
          'isExpanded',
          value: isExpanded,
          defaultValue: false,
          ifTrue: 'expanded',
        ),
      )
      ..add(ObjectFlagProperty<FocusNode?>.has('focusNode', focusNode))
      ..add(
        FlagProperty(
          'autofocus',
          value: autofocus,
          defaultValue: false,
          ifTrue: 'autofocus',
        ),
      )
      ..add(
        ObjectFlagProperty<BoxConstraints?>.has(
          'popupConstraints',
          popupConstraints,
        ),
      );
  }

  @override
  State<ManagerComboBox<T>> createState() => ManagerComboBoxState<T>();
}

/// The state for a [ManagerComboBox].
class ManagerComboBoxState<T> extends State<ManagerComboBox<T>>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _overlayController = OverlayPortalController(
    debugLabel: 'ManagerComboBox popup',
  );
  final FocusScopeNode _popupScopeNode = FocusScopeNode(
    debugLabel: 'ManagerComboBox popup scope',
  );
  final FocusNode _popupFocusNode = FocusNode(
    debugLabel: 'ManagerComboBox popup focus',
  );
  final GlobalKey<_ComboBoxPopupState<T>> _popupKey = GlobalKey();
  final GlobalKey _controlKey = GlobalKey(
    debugLabel: 'ManagerComboBox control',
  );

  FocusNode? _internalNode;
  ScrollController? _scrollController;
  late final AnimationController _animationController;
  late int? _selectedIndex;
  int? _activeIndex;
  int? _popupAnchorIndex;
  double _popupAnchorScrollOffset = 0;
  Size? _popupItemSize;
  int? _keyboardActiveIndex;
  bool _isOpen = false;
  bool _isClosing = false;
  int _traverseOnClose = 0;
  bool _hasPrimaryFocus = false;
  String _searchBuffer = '';
  Timer? _searchTimer;

  /// The index of the selected item.
  int? get selectedIndex => _selectedIndex;

  /// The focus node for the combo box.
  FocusNode? get focusNode => widget.focusNode ?? _internalNode;

  /// Whether the combo box is enabled.
  bool get isEnabled =>
      widget.items != null &&
      widget.items!.isNotEmpty &&
      widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _selectedIndex = _findSelectedIndex();
    _internalNode = widget.focusNode == null ? _createFocusNode() : null;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: managerChoiceOpenMs),
      reverseDuration: const Duration(milliseconds: managerChoiceCloseMs),
    )..addStatusListener(_handleAnimationStatus);
    focusNode!.addListener(_handleFocusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _popupItemSize = null;
    _animationController
      ..duration = MotionSpec.time(context, managerChoiceOpenMs)
      ..reverseDuration = MotionSpec.time(context, managerChoiceCloseMs);
  }

  @override
  void didUpdateWidget(covariant ManagerComboBox<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items || oldWidget.style != widget.style) {
      _popupItemSize = null;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChanged);
      if (widget.focusNode == null) _internalNode ??= _createFocusNode();
      focusNode!.addListener(_handleFocusChanged);
    }
    _selectedIndex = _findSelectedIndex();
    if (!_isOpen) {
      _activeIndex = null;
      _keyboardActiveIndex = null;
    }
  }

  @override
  void dispose() {
    if (_overlayController.isShowing) _overlayController.hide();
    _searchTimer?.cancel();
    focusNode!.removeListener(_handleFocusChanged);
    _internalNode?.dispose();
    _popupFocusNode.dispose();
    _popupScopeNode.dispose();
    _scrollController?.dispose();
    _animationController
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  FocusNode _createFocusNode() =>
      FocusNode(debugLabel: '${widget.runtimeType}');

  int? _findSelectedIndex() {
    final items = widget.items;
    if (widget.value == null || items == null) return null;
    final index = items.indexWhere((item) => item.value == widget.value);
    return index < 0 ? null : index;
  }

  // Hover and keyboard changes rebuild the overlay. Keep only its dimensions,
  // never a native paragraph per option, and reapply the live anchor bounds.
  Size get _itemSize => _popupItemSize ??= _measureItems();

  Size _measureItems() {
    final style = widget.style ?? FluentTheme.of(context).typography.body!;
    final painter = TextPainter(
      text: TextSpan(text: 'M', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    try {
      painter.layout();
      final height = math.max(_kComboBoxItemHeight, painter.height);
      var width = 0.0;
      for (final item in widget.items!) {
        final child = item.child;
        if (child is! Text) continue;
        final text = child.data ?? child.textSpan?.toPlainText();
        if (text == null || text.isEmpty) continue;
        painter
          ..text = TextSpan(text: text, style: style)
          ..layout();
        width = math.max(
          width,
          painter.width + _kMenuItemPadding.horizontal + 12 + 24,
        );
      }
      return Size(width, height);
    } finally {
      painter.dispose();
    }
  }

  double _initialScrollOffset(BuildContext context, int? selectedIndex) {
    if (selectedIndex == null || widget.items == null) return 0;
    final box = _controlKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return selectedIndex * _itemSize.height;
    final globalAnchor = box.localToGlobal(Offset.zero) & box.size;
    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    final anchor = overlayBox == null
        ? globalAnchor
        : Rect.fromPoints(
            overlayBox.globalToLocal(globalAnchor.topLeft),
            overlayBox.globalToLocal(globalAnchor.bottomRight),
          );
    final media = MediaQuery.of(context);
    final overlaySize = overlayBox?.size ?? media.size;
    final bounds = _popupBounds(media, overlaySize);
    final estimate = _itemSize.height;
    final preferredHeight =
        _kListPadding.vertical + widget.items!.length * estimate;
    final maxHeight = widget.popupConstraints?.maxHeight ?? bounds.height;
    final height = math.min<double>(
      preferredHeight,
      math.min<double>(maxHeight, bounds.height),
    );
    final maximumTop = math.max(bounds.top, bounds.bottom - height);
    final popupTop = clampDouble(
      anchor.center.dy - height / 2,
      bounds.top,
      maximumTop,
    );
    final selectedStart = _kListPadding.top + selectedIndex * estimate;
    final selectedCenter = selectedStart + estimate / 2;
    final desiredSelectedCenter = anchor.center.dy - popupTop;
    final offset = selectedCenter - desiredSelectedCenter;
    final maximumOffset = math.max<double>(0, preferredHeight - height);
    return clampDouble(offset, 0, maximumOffset);
  }

  /// Opens the combo box popup.
  void openPopup() {
    if (!isEnabled) return;
    if (_isOpen) {
      if (_isClosing) {
        _isClosing = false;
        _traverseOnClose = 0;
        _animationController.forward();
      }
      return;
    }

    final items = widget.items!;
    _selectedIndex = _findSelectedIndex();
    _activeIndex = _selectedIndex != null && items[_selectedIndex!].enabled
        ? _selectedIndex
        : _firstEnabledIndex();
    _popupAnchorIndex = _activeIndex;
    _keyboardActiveIndex = null;
    _scrollController?.dispose();
    _popupAnchorScrollOffset = _initialScrollOffset(context, _activeIndex);
    _scrollController = ScrollController(
      initialScrollOffset: _popupAnchorScrollOffset,
      keepScrollOffset: false,
    );
    _isOpen = true;
    _isClosing = false;
    _overlayController.show();
    widget.onTap?.call();
    widget.onOpen?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isOpen && !_isClosing) {
        _popupScopeNode.requestFocus(_popupFocusNode);
      }
    });
  }

  /// Closes the combo box popup.
  ///
  /// If the popup is not open, this method does nothing.
  void closePopup() {
    if (!_isOpen || _isClosing) return;
    _isClosing = true;
    if (_animationController.isDismissed) {
      _handleAnimationStatus(AnimationStatus.dismissed);
    } else {
      _animationController.reverse();
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed || !_isClosing) return;
    _overlayController.hide();
    _isOpen = false;
    _isClosing = false;
    _scrollController?.dispose();
    _scrollController = null;
    _popupAnchorIndex = null;
    _popupAnchorScrollOffset = 0;
    _popupItemSize = null;
    widget.onClose?.call();
    final traversal = _traverseOnClose;
    _traverseOnClose = 0;
    if (!mounted) return;
    final node = focusNode;
    node?.requestFocus();
    if (traversal != 0) {
      // Traversal uses the focused child of the scope, so first restore the
      // opener and let Flutter flush focus instead of traversing from the popup.
      scheduleMicrotask(() {
        if (!mounted || _isOpen || node?.hasPrimaryFocus != true) return;
        if (traversal < 0) {
          node!.previousFocus();
        } else {
          node!.nextFocus();
        }
      });
    }
  }

  void _handleFocusChanged() {
    final hasFocus = focusNode?.hasPrimaryFocus ?? false;
    if (_hasPrimaryFocus != hasFocus && mounted) {
      setState(() => _hasPrimaryFocus = hasFocus);
    }
  }

  int? _firstEnabledIndex() {
    final items = widget.items;
    if (items == null) return null;
    for (var i = 0; i < items.length; i++) {
      if (items[i].enabled) return i;
    }
    return null;
  }

  int? _moveActive(int direction, {int? pageSize}) {
    final items = widget.items;
    if (items == null || items.isEmpty) return null;
    var index = _activeIndex ?? (direction < 0 ? items.length : -1);
    final step = pageSize ?? 1;
    for (var count = 0; count < step; count++) {
      var candidate = index + direction.sign;
      candidate = candidate.clamp(0, items.length - 1);
      while (candidate != index && !items[candidate].enabled) {
        final next = candidate + direction.sign;
        if (next < 0 || next >= items.length) break;
        candidate = next;
      }
      if (items[candidate].enabled) index = candidate;
    }
    if (index < 0 || index >= items.length || !items[index].enabled) {
      return _firstEnabledIndex();
    }
    return index;
  }

  void _setActiveIndex(
    int? index, {
    bool scrollIntoView = true,
    bool keyboard = false,
  }) {
    if (index == null || widget.items?[index].enabled != true) return;
    if (index == _activeIndex) {
      if (keyboard && _keyboardActiveIndex != index) {
        setState(() => _keyboardActiveIndex = index);
      }
      return;
    }
    setState(() {
      _activeIndex = index;
      if (keyboard) _keyboardActiveIndex = index;
    });
    if (scrollIntoView) {
      _popupKey.currentState?.ensureActiveVisible();
    }
  }

  void _handlePointerActiveChanged(int index) {
    _setActiveIndex(index, scrollIntoView: false);
  }

  void _selectIndex(int index) {
    final items = widget.items;
    if (items == null || !items[index].enabled) return;
    items[index].onTap?.call();
    _onChanged(items[index].value);
    closePopup();
  }

  void _onChanged(T? value) => widget.onChanged?.call(value);

  String? _searchLabel(ManagerComboBoxItem<T> item) {
    if (item.searchLabel != null) return item.searchLabel;
    final child = item.child;
    if (child is Text) return child.data ?? child.textSpan?.toPlainText();
    return null;
  }

  bool _handleTypeAhead(String input) {
    final items = widget.items;
    if (items == null || input.isEmpty) return false;
    final character = input.toLowerCase();
    if (_searchTimer?.isActive != true) {
      _searchBuffer = '';
    }
    if (_searchBuffer.isNotEmpty &&
        _searchBuffer.split('').every((value) => value == character)) {
      _searchBuffer = character;
    } else {
      _searchBuffer += character;
    }
    _searchTimer?.cancel();
    _searchTimer = Timer(_kComboBoxSearchDuration, () {
      _searchBuffer = '';
    });

    final start = (_isOpen ? _activeIndex : _selectedIndex) ?? -1;
    int? match;
    for (var offset = 1; offset <= items.length; offset++) {
      final index = (start + offset) % items.length;
      final label = _searchLabel(items[index]);
      if (items[index].enabled &&
          label != null &&
          label.toLowerCase().startsWith(_searchBuffer)) {
        match = index;
        break;
      }
    }
    if (match == null) return false;
    if (_isOpen) {
      _setActiveIndex(match, keyboard: true);
    } else {
      _onChanged(items[match].value);
    }
    return true;
  }

  KeyEventResult _handleClosedKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      openPopup();
      return KeyEventResult.handled;
    }
    final character = event.character;
    if (character != null && character.trim().isNotEmpty) {
      return _handleTypeAhead(character)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handlePopupKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_isClosing) return KeyEventResult.handled;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      closePopup();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      final active = _activeIndex;
      if (active != null) _selectIndex(active);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab) {
      _traverseOnClose = HardwareKeyboard.instance.isShiftPressed ? -1 : 1;
      closePopup();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      _setActiveIndex(
        _moveActive(key == LogicalKeyboardKey.arrowDown ? 1 : -1),
        keyboard: true,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _setActiveIndex(_firstEnabledIndex(), keyboard: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      final index = switch (widget.items) {
        final items? => items.lastIndexWhere((item) => item.enabled),
        _ => -1,
      };
      _setActiveIndex(index == -1 ? null : index, keyboard: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.pageUp) {
      final page = math.max(
        1,
        (_popupKey.currentContext?.size?.height ?? 200) ~/ 38,
      );
      _setActiveIndex(
        _moveActive(key == LogicalKeyboardKey.pageDown ? page : -page),
        keyboard: true,
      );
      return KeyEventResult.handled;
    }
    final character = event.character;
    if (character != null && character.trim().isNotEmpty) {
      return _handleTypeAhead(character)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  Color _iconColor(BuildContext context) {
    final resources = FluentTheme.of(context).resources;
    if (!isEnabled) {
      return widget.iconDisabledColor ?? resources.textFillColorDisabled;
    }
    if (widget.iconEnabledColor != null) return widget.iconEnabledColor!;
    final states = HoverButton.maybeOf(context)?.states ?? <WidgetState>{};
    return states.isPressed
        ? resources.textFillColorTertiary
        : resources.textFillColorSecondary;
  }

  String? _selectedSearchLabel() {
    final index = _selectedIndex;
    final items = widget.items;
    return index == null || items == null ? null : _searchLabel(items[index]);
  }

  Widget _buildPopup(BuildContext context, OverlayChildLayoutInfo info) {
    final items = widget.items;
    final controller = _scrollController;
    if (items == null || controller == null) return const SizedBox.shrink();
    final transform = info.childPaintTransform;
    final anchorRect = MatrixUtils.transformRect(
      transform,
      Offset.zero & info.childSize,
    );
    final media = MediaQuery.of(context);
    final bounds = _popupBounds(media, info.overlaySize);
    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    final anchorCenterGlobalY = overlayBox == null
        ? anchorRect.center.dy
        : overlayBox.localToGlobal(anchorRect.center).dy;
    final textDirection = Directionality.of(context);
    final style = widget.style ?? FluentTheme.of(context).typography.body!;
    final metrics = _itemSize;
    final estimate = metrics.height;
    final preferredWidth = math.max(anchorRect.width, metrics.width);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Semantics(
            label: FluentLocalizations.of(context).modalBarrierDismissLabel,
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: closePopup,
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _ComboBoxPopupLayout(
              anchorRect: anchorRect,
              bounds: bounds,
              popupConstraints: widget.popupConstraints,
              preferredWidth: preferredWidth,
              textDirection: textDirection,
              selectedIndex: _popupAnchorIndex,
              estimatedItemHeight: estimate,
              scrollOffset: _popupAnchorScrollOffset,
            ),
            child: FocusScope(
              node: _popupScopeNode,
              child: Focus(
                focusNode: _popupFocusNode,
                onKeyEvent: _handlePopupKey,
                // The popup does not scope a semantics route. On Windows,
                // scoping one makes opening the popup allocate about 1 GB
                // (#1364). Revisit once popups move to the windowing API.
                child: Semantics(
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: FluentLocalizations.of(context).dialogLabel,
                  child: _ComboBoxPopup<T>(
                    key: _popupKey,
                    items: items,
                    selectedIndex: _selectedIndex,
                    activeIndex: _activeIndex,
                    openFromBelow: anchorRect.center.dy > bounds.center.dy,
                    keyboardActiveIndex: _keyboardActiveIndex,
                    itemPadding: _kMenuItemPadding,
                    estimatedItemHeight: estimate,
                    style: style,
                    popupColor: widget.popupColor,
                    elevation: widget.elevation,
                    animation: _animationController,
                    scrollController: controller,
                    anchorCenterGlobalY: anchorCenterGlobalY,
                    searchLabel: _searchLabel,
                    onActiveChanged: _handlePointerActiveChanged,
                    onSelected: _selectIndex,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasFluentTheme(context));
    assert(debugCheckHasFluentLocalizations(context));
    assert(debugCheckHasDirectionality(context));

    final theme = FluentTheme.of(context);
    final textStyle = widget.style ?? theme.typography.body!;
    final index = _selectedIndex;
    final placeholder = isEnabled
        ? widget.placeholder
        : widget.disabledPlaceholder ?? widget.placeholder;
    final Widget innerItems;
    if (index != null) {
      final items = widget.selectedItemBuilder?.call(context) ?? widget.items!;
      innerItems = _ContainerWithoutPadding(child: items[index]);
    } else if (placeholder != null) {
      innerItems = _ContainerWithoutPadding(
        child: DefaultTextStyle.merge(
          style: textStyle.copyWith(
            color: isEnabled
                ? theme.resources.textFillColorSecondary
                : theme.resources.textFillColorDisabled,
          ),
          child: IgnorePointer(child: placeholder),
        ),
      );
    } else {
      innerItems = const SizedBox.shrink();
    }
    final minimumControlHeight = math.max<double>(
      0,
      _kComboBoxItemHeight -
          _kMenuItemBottomPadding +
          theme.visualDensity.baseSizeAdjustment.dy,
    );
    final result = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minimumControlHeight),
      child: DefaultTextStyle.merge(
        style: isEnabled
            ? textStyle
            : textStyle.copyWith(color: theme.resources.textFillColorDisabled),
        child: Padding(
          padding: _kAlignedButtonPadding.resolve(Directionality.of(context)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: widget.isExpanded
                ? MainAxisSize.max
                : MainAxisSize.min,
            children: [
              if (widget.isExpanded)
                Expanded(child: innerItems)
              else
                innerItems,
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: IconTheme.merge(
                  data: IconThemeData(
                    color: _iconColor(context),
                    size: widget.iconSize,
                  ),
                  child: widget.icon,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _handleClosedKey,
      child: Semantics(
        button: true,
        enabled: isEnabled,
        expanded: _isOpen,
        label: _selectedSearchLabel(),
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: _overlayController,
          overlayChildBuilder: _buildPopup,
          child: Button(
            key: _controlKey,
            onPressed: isEnabled ? openPopup : null,
            autofocus: widget.autofocus,
            focusNode: focusNode,
            style: ButtonStyle(
              padding: const WidgetStatePropertyAll(EdgeInsetsDirectional.zero),
              shape: context.tokens.highContrast
                  ? WidgetStateProperty.resolveWith(
                      (states) => RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(
                          color: states.isDisabled
                              ? theme.resources.textFillColorDisabled
                              : (states.isHovered || states.isPressed)
                              ? context.tokens.captionNeutralHoverFill
                              : context.tokens.cardStroke,
                          width: context.tokens.strokeWidth,
                        ),
                      ),
                    )
                  : null,
            ),
            child: result,
          ),
        ),
      ),
    );
  }
}
