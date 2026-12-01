import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Inclusive start and end date span used by [BitsCalendar] in range mode.
@immutable
class BitsDateRange {
  BitsDateRange({
    required DateTime start,
    required DateTime end,
  })  : start = DateTime(start.year, start.month, start.day),
        end = DateTime(end.year, end.month, end.day);

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BitsDateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

enum _CalendarView { days, months, years }

/// Interactive calendar date picker supporting:
/// - Day grid, clickable 12-Month grid, and clickable 12-Year decade grid
/// - Previous/next month AND quick previous/next year arrows
/// - Single-date and date-range selection with live hover range preview
/// - Today jump and optional Clear action
class BitsCalendar extends StatefulWidget {
  const BitsCalendar({
    super.key,
    this.selectedDate,
    this.onDateSelected,
    this.rangeSelection = false,
    this.selectedRange,
    this.onRangeSelected,
    this.onCleared,
    this.initialMonth,
    this.firstDate,
    this.lastDate,
    this.showTodayButton = true,
    this.showClearButton = false,
    this.width = 332,
  });

  final DateTime? selectedDate;
  final ValueChanged<DateTime>? onDateSelected;
  final bool rangeSelection;
  final BitsDateRange? selectedRange;
  final ValueChanged<BitsDateRange?>? onRangeSelected;
  final VoidCallback? onCleared;
  final DateTime? initialMonth;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool showTodayButton;
  final bool showClearButton;
  final double width;

  @override
  State<BitsCalendar> createState() => _BitsCalendarState();
}

class _BitsCalendarState extends State<BitsCalendar> {
  late DateTime _visibleMonth;
  late int _decadeStart;
  _CalendarView _view = _CalendarView.days;
  DateTime? _internalSelectedDate;
  BitsDateRange? _internalRange;
  DateTime? _pendingRangeStart;
  DateTime? _hoveredDate;
  int _slideDirection = 1;

  DateTime? get _effectiveSelectedDate => widget.selectedDate != null
      ? _dateOnly(widget.selectedDate!)
      : _internalSelectedDate;

  BitsDateRange? get _effectiveRange => widget.selectedRange ?? _internalRange;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialMonth ??
        widget.selectedDate ??
        widget.selectedRange?.start ??
        DateTime.now();
    _visibleMonth = DateTime(seed.year, seed.month);
    _decadeStart = (seed.year ~/ 12) * 12;
    _internalSelectedDate =
        widget.selectedDate != null ? _dateOnly(widget.selectedDate!) : null;
    _internalRange = widget.selectedRange;
  }

  @override
  void didUpdateWidget(covariant BitsCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != oldWidget.selectedDate) {
      _internalSelectedDate =
          widget.selectedDate != null ? _dateOnly(widget.selectedDate!) : null;
    }
    if (widget.selectedRange != oldWidget.selectedRange) {
      _internalRange = widget.selectedRange;
      _pendingRangeStart = null;
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isDateDisabled(DateTime day) {
    if (widget.firstDate != null &&
        day.isBefore(_dateOnly(widget.firstDate!))) {
      return true;
    }
    if (widget.lastDate != null && day.isAfter(_dateOnly(widget.lastDate!))) {
      return true;
    }
    return false;
  }

  bool _isMonthDisabled(int year, int month) {
    final first = DateTime(year, month, 1);
    final last = DateTime(year, month + 1, 0);
    if (widget.firstDate != null &&
        last.isBefore(_dateOnly(widget.firstDate!))) {
      return true;
    }
    if (widget.lastDate != null &&
        first.isAfter(_dateOnly(widget.lastDate!))) {
      return true;
    }
    return false;
  }

  bool _isYearDisabled(int year) {
    if (widget.firstDate != null && year < widget.firstDate!.year) return true;
    if (widget.lastDate != null && year > widget.lastDate!.year) return true;
    return false;
  }

  void _stepPrevious() {
    setState(() {
      _slideDirection = -1;
      switch (_view) {
        case _CalendarView.days:
          _visibleMonth =
              DateTime(_visibleMonth.year, _visibleMonth.month - 1);
        case _CalendarView.months:
          _visibleMonth =
              DateTime(_visibleMonth.year - 1, _visibleMonth.month);
        case _CalendarView.years:
          _decadeStart -= 12;
      }
    });
  }

  void _stepNext() {
    setState(() {
      _slideDirection = 1;
      switch (_view) {
        case _CalendarView.days:
          _visibleMonth =
              DateTime(_visibleMonth.year, _visibleMonth.month + 1);
        case _CalendarView.months:
          _visibleMonth =
              DateTime(_visibleMonth.year + 1, _visibleMonth.month);
        case _CalendarView.years:
          _decadeStart += 12;
      }
    });
  }

  void _stepYear(int delta) {
    setState(() {
      _slideDirection = delta >= 0 ? 1 : -1;
      _visibleMonth = DateTime(_visibleMonth.year + delta, _visibleMonth.month);
      _decadeStart = (_visibleMonth.year ~/ 12) * 12;
    });
  }

  void _jumpToToday() {
    final now = _dateOnly(DateTime.now());
    final targetMonth = DateTime(now.year, now.month);
    setState(() {
      _view = _CalendarView.days;
      _slideDirection = targetMonth.isBefore(_visibleMonth) ? -1 : 1;
      _visibleMonth = targetMonth;
      _decadeStart = (now.year ~/ 12) * 12;
    });
    if (!widget.rangeSelection && !_isDateDisabled(now)) {
      _handleDayTap(now);
    }
  }

  void _clearSelection() {
    setState(() {
      _internalSelectedDate = null;
      _internalRange = null;
      _pendingRangeStart = null;
    });
    if (widget.rangeSelection) {
      widget.onRangeSelected?.call(null);
    }
    widget.onCleared?.call();
  }

  void _handleDayTap(DateTime day) {
    if (_isDateDisabled(day)) return;
    final clean = _dateOnly(day);

    if (clean.month != _visibleMonth.month ||
        clean.year != _visibleMonth.year) {
      _slideDirection = clean.isBefore(_visibleMonth) ? -1 : 1;
      _visibleMonth = DateTime(clean.year, clean.month);
    }

    if (!widget.rangeSelection) {
      setState(() => _internalSelectedDate = clean);
      widget.onDateSelected?.call(clean);
      return;
    }

    if (_pendingRangeStart == null) {
      setState(() {
        _pendingRangeStart = clean;
        _internalRange = BitsDateRange(start: clean, end: clean);
      });
      widget.onRangeSelected?.call(BitsDateRange(start: clean, end: clean));
    } else {
      final start = _pendingRangeStart!;
      final range = clean.isBefore(start)
          ? BitsDateRange(start: clean, end: start)
          : BitsDateRange(start: start, end: clean);
      setState(() {
        _pendingRangeStart = null;
        _internalRange = range;
      });
      widget.onRangeSelected?.call(range);
    }
  }

  List<DateTime> _buildGridDays(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final leadingDays = firstOfMonth.weekday % 7;
    final gridStart = firstOfMonth.subtract(Duration(days: leadingDays));
    return List<DateTime>.generate(
      42,
      (index) => DateTime(
        gridStart.year,
        gridStart.month,
        gridStart.day + index,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Container(
      width: widget.width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(color: theme.border),
        boxShadow: theme.floatingShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(theme),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: switch (_view) {
              _CalendarView.days => _buildDaysBody(theme, disableAnimations),
              _CalendarView.months => _buildMonthsGrid(theme),
              _CalendarView.years => _buildYearsGrid(theme),
            },
          ),
          if (widget.showTodayButton || widget.showClearButton) ...[
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: theme.border),
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.showClearButton)
                  _HeaderTextButton(
                    label: theme.strings.clear,
                    muted: true,
                    onTap: _clearSelection,
                  ),
                const Spacer(),
                if (widget.showTodayButton)
                  _HeaderTextButton(
                    label: theme.strings.today,
                    accent: true,
                    onTap: _jumpToToday,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BitsThemeData theme) {
    final s = theme.strings;
    return Row(
      children: [
        if (_view == _CalendarView.days) ...[
          _CalendarNavIconButton(
            icon: Icons.keyboard_double_arrow_left_rounded,
            tooltip: s.previousYear,
            onTap: () => _stepYear(-1),
          ),
          const SizedBox(width: 4),
        ],
        _CalendarNavIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: switch (_view) {
            _CalendarView.days => s.previousMonth,
            _CalendarView.months => s.previousYear,
            _CalendarView.years => s.previousDecade,
          },
          onTap: _stepPrevious,
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: switch (_view) {
                  _CalendarView.days => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _HeaderTextButton(
                          label: s.monthNames[_visibleMonth.month - 1],
                          showChevron: true,
                          onTap: () =>
                              setState(() => _view = _CalendarView.months),
                        ),
                        const SizedBox(width: 2),
                        _HeaderTextButton(
                          label: '${_visibleMonth.year}',
                          showChevron: true,
                          onTap: () => setState(() {
                            _decadeStart = (_visibleMonth.year ~/ 12) * 12;
                            _view = _CalendarView.years;
                          }),
                        ),
                      ],
                    ),
                  _CalendarView.months => _HeaderTextButton(
                      label: '${_visibleMonth.year}',
                      showChevron: true,
                      onTap: () => setState(() {
                        _decadeStart = (_visibleMonth.year ~/ 12) * 12;
                        _view = _CalendarView.years;
                      }),
                    ),
                  _CalendarView.years => _HeaderTextButton(
                      label: '$_decadeStart – ${_decadeStart + 11}',
                      onTap: () => setState(() => _view = _CalendarView.days),
                    ),
                },
              ),
            ),
          ),
        ),
        _CalendarNavIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: switch (_view) {
            _CalendarView.days => s.nextMonth,
            _CalendarView.months => s.nextYear,
            _CalendarView.years => s.nextDecade,
          },
          onTap: _stepNext,
        ),
        if (_view == _CalendarView.days) ...[
          const SizedBox(width: 4),
          _CalendarNavIconButton(
            icon: Icons.keyboard_double_arrow_right_rounded,
            tooltip: s.nextYear,
            onTap: () => _stepYear(1),
          ),
        ],
      ],
    );
  }

  Widget _buildDaysBody(BitsThemeData theme, bool disableAnimations) {
    final today = _dateOnly(DateTime.now());
    final days = _buildGridDays(_visibleMonth);

    DateTime? rangeStart;
    DateTime? rangeEnd;
    if (widget.rangeSelection) {
      if (_pendingRangeStart != null && _hoveredDate != null) {
        if (_hoveredDate!.isBefore(_pendingRangeStart!)) {
          rangeStart = _hoveredDate;
          rangeEnd = _pendingRangeStart;
        } else {
          rangeStart = _pendingRangeStart;
          rangeEnd = _hoveredDate;
        }
      } else if (_pendingRangeStart != null) {
        rangeStart = _pendingRangeStart;
        rangeEnd = _pendingRangeStart;
      } else if (_effectiveRange != null) {
        rangeStart = _effectiveRange!.start;
        rangeEnd = _effectiveRange!.end;
      }
    }

    return Column(
      key: const ValueKey<String>('view-days'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: theme.strings.weekdays
              .map(
                (day) => Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) {
            if (disableAnimations) return child;
            final isIncoming = child.key ==
                ValueKey<String>(
                  '${_visibleMonth.year}-${_visibleMonth.month}',
                );
            final begin = Offset(
              isIncoming ? 0.06 * _slideDirection : -0.06 * _slideDirection,
              0,
            );
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: begin, end: Offset.zero)
                    .animate(anim),
                child: child,
              ),
            );
          },
          child: Column(
            key: ValueKey<String>(
              '${_visibleMonth.year}-${_visibleMonth.month}',
            ),
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(6, (weekIndex) {
              return Padding(
                padding: EdgeInsets.only(bottom: weekIndex == 5 ? 0 : 3),
                child: Row(
                  children: List<Widget>.generate(7, (weekdayIndex) {
                    final day = days[weekIndex * 7 + weekdayIndex];
                    final isCurrentMonth = day.month == _visibleMonth.month &&
                        day.year == _visibleMonth.year;
                    final isDisabled = _isDateDisabled(day);
                    final isToday = _isSameDay(day, today);
                    final isSelectedSingle = !widget.rangeSelection &&
                        _isSameDay(day, _effectiveSelectedDate);
                    final isRangeStart = widget.rangeSelection &&
                        _isSameDay(day, rangeStart);
                    final isRangeEnd =
                        widget.rangeSelection && _isSameDay(day, rangeEnd);
                    final isInRange = widget.rangeSelection &&
                        rangeStart != null &&
                        rangeEnd != null &&
                        day.isAfter(rangeStart) &&
                        day.isBefore(rangeEnd);

                    return Expanded(
                      child: _DayCell(
                        day: day,
                        isCurrentMonth: isCurrentMonth,
                        isDisabled: isDisabled,
                        isToday: isToday,
                        isSelected: isSelectedSingle,
                        isRangeStart: isRangeStart,
                        isRangeEnd: isRangeEnd,
                        isInRange: isInRange,
                        isHovered: _isSameDay(day, _hoveredDate),
                        onHoverChanged: (hovering) {
                          if (hovering) {
                            setState(() => _hoveredDate = day);
                          } else if (_isSameDay(_hoveredDate, day)) {
                            setState(() => _hoveredDate = null);
                          }
                        },
                        onTap: () => _handleDayTap(day),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthsGrid(BitsThemeData theme) {
    final now = DateTime.now();
    return Column(
      key: ValueKey<String>('view-months-${_visibleMonth.year}'),
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(4, (row) {
        return Padding(
          padding: EdgeInsets.only(bottom: row == 3 ? 0 : 8),
          child: Row(
            children: List<Widget>.generate(3, (col) {
              final month = row * 3 + col + 1;
              final isSelected = _visibleMonth.month == month;
              final isCurrent =
                  now.year == _visibleMonth.year && now.month == month;
              final disabled = _isMonthDisabled(_visibleMonth.year, month);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: col == 2 ? 0 : 8),
                  child: _PeriodCell(
                    label: theme.strings.monthShortNames[month - 1],
                    isSelected: isSelected,
                    isCurrent: isCurrent,
                    isDisabled: disabled,
                    onTap: () {
                      setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, month);
                        _view = _CalendarView.days;
                      });
                    },
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildYearsGrid(BitsThemeData theme) {
    final currentYear = DateTime.now().year;
    return Column(
      key: ValueKey<String>('view-years-$_decadeStart'),
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(4, (row) {
        return Padding(
          padding: EdgeInsets.only(bottom: row == 3 ? 0 : 8),
          child: Row(
            children: List<Widget>.generate(3, (col) {
              final year = _decadeStart + row * 3 + col;
              final isSelected = _visibleMonth.year == year;
              final isCurrent = year == currentYear;
              final disabled = _isYearDisabled(year);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: col == 2 ? 0 : 8),
                  child: _PeriodCell(
                    label: '$year',
                    isSelected: isSelected,
                    isCurrent: isCurrent,
                    isDisabled: disabled,
                    onTap: () {
                      setState(() {
                        _visibleMonth = DateTime(year, _visibleMonth.month);
                        _view = _CalendarView.months;
                      });
                    },
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

/// Anchored form-field trigger that opens [BitsCalendar] in a floating popover
/// with Esc & outside-tap dismissal, formatted display, and optional clear button.
class BitsDatePicker extends StatefulWidget {
  const BitsDatePicker({
    super.key,
    this.label,
    this.placeholder = 'Pick a date',
    this.value,
    this.onChanged,
    this.rangeSelection = false,
    this.selectedRange,
    this.onRangeChanged,
    this.firstDate,
    this.lastDate,
    this.clearable = true,
    this.enabled = true,
    this.dateFormatter,
  });

  final String? label;
  final String placeholder;
  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final bool rangeSelection;
  final BitsDateRange? selectedRange;
  final ValueChanged<BitsDateRange?>? onRangeChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool clearable;
  final bool enabled;
  final String Function(DateTime date)? dateFormatter;

  @override
  State<BitsDatePicker> createState() => _BitsDatePickerState();
}

class _BitsDatePickerState extends State<BitsDatePicker>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  late final AnimationController _animController;
  late final CurvedAnimation _curved;
  OverlayEntry? _entry;
  bool _isOpen = false;
  bool _hovered = false;
  bool _openUpward = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _curved = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _removeImmediate();
    _curved.dispose();
    _animController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    if (widget.dateFormatter != null) return widget.dateFormatter!(d);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  String? get _displayText {
    if (widget.rangeSelection) {
      final r = widget.selectedRange;
      if (r == null) return null;
      return '${_formatDate(r.start)}  →  ${_formatDate(r.end)}';
    }
    if (widget.value == null) return null;
    return _formatDate(widget.value!);
  }

  void _toggle() {
    if (!widget.enabled) return;
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    if (_isOpen) return;
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final screenH = MediaQuery.sizeOf(context).height;
    final spaceBelow = screenH - (pos.dy + box.size.height) - 16;
    final spaceAbove = pos.dy - 16;
    _openUpward = spaceBelow < 360 && spaceAbove > spaceBelow;

    final theme = BitsTheme.of(context);
    _isOpen = true;
    setState(() {});

    _entry = OverlayEntry(
      builder: (_) => BitsTheme(
        data: theme,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor:
                  _openUpward ? Alignment.topLeft : Alignment.bottomLeft,
              followerAnchor:
                  _openUpward ? Alignment.bottomLeft : Alignment.topLeft,
              offset: Offset(0, _openUpward ? -6 : 6),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): _close,
                },
                child: Focus(
                  autofocus: true,
                  child: FadeTransition(
                    opacity: _curved,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.0)
                          .animate(_curved),
                      alignment: _openUpward
                          ? Alignment.bottomLeft
                          : Alignment.topLeft,
                      child: Material(
                        type: MaterialType.transparency,
                        child: BitsCalendar(
                          selectedDate: widget.value,
                          rangeSelection: widget.rangeSelection,
                          selectedRange: widget.selectedRange,
                          firstDate: widget.firstDate,
                          lastDate: widget.lastDate,
                          showClearButton: widget.clearable,
                          onDateSelected: (d) {
                            widget.onChanged?.call(d);
                            _close();
                          },
                          onRangeSelected: (r) {
                            widget.onRangeChanged?.call(r);
                            if (r != null && r.start != r.end) {
                              _close();
                            }
                          },
                          onCleared: () {
                            if (widget.rangeSelection) {
                              widget.onRangeChanged?.call(null);
                            } else {
                              widget.onChanged?.call(null);
                            }
                            _close();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Overlay.of(context, rootOverlay: true).insert(_entry!);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0.0);
    }
  }

  Future<void> _close() async {
    if (!_isOpen) return;
    _isOpen = false;
    if (mounted) setState(() {});
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _animController.reverse();
    } else {
      _animController.value = 0.0;
    }
    _removeImmediate();
  }

  void _removeImmediate() {
    _entry?.remove();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final text = _displayText;
    final showClear = widget.clearable && widget.enabled && text != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 8),
        ],
        CompositedTransformTarget(
          link: _layerLink,
          child: MouseRegion(
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              key: _triggerKey,
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: _isOpen
                        ? theme.primary.withValues(alpha: 0.85)
                        : _hovered
                            ? theme.borderStrong
                            : theme.border,
                    width: _isOpen ? 1.25 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: _isOpen ? theme.primary : theme.mutedForeground,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        text ?? widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: text != null
                              ? theme.foreground
                              : theme.mutedForeground.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                    if (showClear)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (widget.rangeSelection) {
                            widget.onRangeChanged?.call(null);
                          } else {
                            widget.onChanged?.call(null);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: theme.mutedForeground,
                          ),
                        ),
                      )
                    else
                      Icon(
                        _isOpen
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: theme.mutedForeground,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isCurrentMonth,
    required this.isDisabled,
    required this.isToday,
    required this.isSelected,
    required this.isRangeStart,
    required this.isRangeEnd,
    required this.isInRange,
    required this.isHovered,
    required this.onHoverChanged,
    required this.onTap,
  });

  final DateTime day;
  final bool isCurrentMonth;
  final bool isDisabled;
  final bool isToday;
  final bool isSelected;
  final bool isRangeStart;
  final bool isRangeEnd;
  final bool isInRange;
  final bool isHovered;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final isEndpoint = isSelected || isRangeStart || isRangeEnd;

    Color textColor;
    if (isDisabled) {
      textColor = theme.mutedForeground.withValues(alpha: 0.28);
    } else if (isEndpoint) {
      textColor = theme.primaryForeground;
    } else if (!isCurrentMonth) {
      textColor = theme.mutedForeground.withValues(alpha: 0.45);
    } else if (isToday) {
      textColor = theme.primary;
    } else {
      textColor = theme.foreground;
    }

    final rangeFill = theme.primary.withValues(alpha: theme.isDark ? 0.16 : 0.10);

    return MouseRegion(
      cursor: isDisabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isDisabled ? null : onTap,
        child: SizedBox(
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isInRange)
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: rangeFill,
                  ),
                ),
              if (isRangeStart && !isRangeEnd)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: rangeFill,
                      ),
                    ),
                  ),
                ),
              if (isRangeEnd && !isRangeStart)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: rangeFill,
                      ),
                    ),
                  ),
                ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isEndpoint ? theme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(theme.radiusSm),
                  border: isToday && !isEndpoint
                      ? Border.all(
                          color: theme.primary.withValues(alpha: 0.7),
                          width: 1.25,
                        )
                      : isHovered && !isDisabled && !isEndpoint
                          ? Border.all(color: theme.borderStrong)
                          : null,
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 13,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: isEndpoint || isToday
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                    if (isToday && !isEndpoint)
                      Container(
                        margin: const EdgeInsets.only(top: 1),
                        width: 3.5,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: theme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodCell extends StatefulWidget {
  const _PeriodCell({
    required this.label,
    required this.isSelected,
    required this.isCurrent,
    required this.isDisabled,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isCurrent;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  State<_PeriodCell> createState() => _PeriodCellState();
}

class _PeriodCellState extends State<_PeriodCell> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor:
          widget.isDisabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.isDisabled ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 44,
          decoration: BoxDecoration(
            color: widget.isSelected
                ? theme.primary
                : theme.primary.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(
              color: widget.isSelected
                  ? theme.primary
                  : widget.isCurrent
                      ? theme.primary.withValues(alpha: 0.7)
                      : _hovered && !widget.isDisabled
                          ? theme.borderStrong
                          : theme.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: widget.isSelected || widget.isCurrent
                  ? FontWeight.w600
                  : FontWeight.w500,
              color: widget.isDisabled
                  ? theme.mutedForeground.withValues(alpha: 0.32)
                  : widget.isSelected
                      ? theme.primaryForeground
                      : _hovered
                          ? theme.foreground
                          : theme.foreground.withValues(alpha: 0.86),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderTextButton extends StatefulWidget {
  const _HeaderTextButton({
    required this.label,
    required this.onTap,
    this.showChevron = false,
    this.muted = false,
    this.accent = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool showChevron;
  final bool muted;
  final bool accent;

  @override
  State<_HeaderTextButton> createState() => _HeaderTextButtonState();
}

class _HeaderTextButtonState extends State<_HeaderTextButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.accent
        ? theme.primary
        : widget.muted
            ? theme.mutedForeground
            : theme.foreground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: widget.muted || widget.accent ? 12.5 : 14,
                  fontWeight: FontWeight.w600,
                  color: _hovered ? theme.primary : baseColor,
                ),
              ),
              if (widget.showChevron) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 15,
                  color: _hovered ? theme.primary : theme.mutedForeground,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarNavIconButton extends StatefulWidget {
  const _CalendarNavIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  State<_CalendarNavIconButton> createState() => _CalendarNavIconButtonState();
}

class _CalendarNavIconButtonState extends State<_CalendarNavIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    Widget btn = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(math.max(4, theme.radiusSm - 1)),
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            widget.icon,
            size: 16,
            color: _hovered ? theme.foreground : theme.mutedForeground,
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      btn = Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}
