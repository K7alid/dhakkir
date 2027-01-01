import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dhakkir/core/audio/audio_cubit.dart';
import 'package:dhakkir/features/adhkar/presentation/cubit/library_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/adhkar/domain/adhkar.dart';
import 'package:dhakkir/core/settings/text_size_slider.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/category_tile.dart';
import 'package:dhakkir/core/widgets/controls.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/counter_arch.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/dhikr_page.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/reader_finish.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/reader_parts.dart';
import 'package:dhakkir/features/adhkar/presentation/cubit/reader_cubit.dart';

Future<void> openReader(
  BuildContext context,
  AdhkarCategory category, {
  int start = 0,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ReaderScreen(category: category, start: start),
  ),
);

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.category, this.start = 0});

  final AdhkarCategory category;
  final int start;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final _cubit = ReaderCubit(widget.category, start: widget.start);
  ReaderState get _session => _cubit.state;
  late final _pages = PageController(initialPage: _session.index);
  late final AudioCubit _audio;
  Timer? _advance;

  @override
  void initState() {
    super.initState();
    _audio = context.read<AudioCubit>();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _silence();
    _pages.dispose();
    _cubit.close();
    super.dispose();
  }

  void _silence() {
    final on = _audio.state;
    if (on != null && widget.category.items.any((d) => d.audio == on)) {
      _audio.stop();
    }
  }

  void _count() {
    if (_session.atEnd || _advance != null) return;
    if (_session.isComplete(_session.index)) return _go(_session.index + 1);
    final last = _cubit.count();
    last ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    if (!last) return;
    // A breath, long enough to see the last stone light up.
    _advance = Timer(const Duration(milliseconds: 520), () {
      _advance = null;
      _go(_session.index + 1);
    });
  }

  void _go(int i) {
    if (i < 0 || i > _session.length) return;
    _advance?.cancel();
    _advance = null;
    if (MediaQuery.disableAnimationsOf(context) ||
        (i - _session.index).abs() > 1) {
      _pages.jumpToPage(i);
    } else {
      _pages.animateToPage(
        i,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _arrived(int i) {
    _advance?.cancel();
    _advance = null;
    _silence();
    _cubit.goTo(i);
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): _count,
        const SingleActivator(LogicalKeyboardKey.enter): _count,
        // Arabic pages turn to the left.
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _go(_session.index + 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _go(_session.index - 1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: BlocBuilder<ReaderCubit, ReaderState>(
              bloc: _cubit,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) =>
                    box.maxWidth >= 1000 ? _wide(context) : _narrow(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, {required bool wide}) {
    final t = Tokens.of(context);

    final fav = context.select(
      (LibraryCubit c) => c.state.favorites.contains(widget.category.id),
    );
    final left = _session.length - _session.completed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    widget.category.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uiText(16, weight: 600, color: t.ink),
                  ),
                ),
                Text(
                  !_session.atEnd
                      ? '${arDigits(_session.index + 1)} من ${arDigits(_session.length)}'
                      : left == 0
                      ? 'اكتملت'
                      : 'بقي ${arDhikrCount(left)}',
                  style: uiText(13, color: t.inkSoft),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: fav ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
            onPressed: () =>
                context.read<LibraryCubit>().toggleFavorite(widget.category.id),
            icon: Icon(
              fav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: fav ? t.primary : t.ink,
            ),
          ),
          if (!wide)
            IconButton(
              tooltip: 'حجم الخط',
              onPressed: () => showTextSize(context),
              icon: const Icon(Icons.format_size_rounded),
            ),
        ],
      ),
    );
  }

  Widget _paper({required bool wide}) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(
      context,
    ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
    child: PageView.builder(
      controller: _pages,
      onPageChanged: _arrived,
      itemCount: _session.length + 1,
      itemBuilder: (context, i) => i == _session.length
          ? ReaderFinish(
              session: _session,
              onResume: _go,
              onRestart: () {
                _cubit.restart();
                _pages.jumpToPage(0);
              },
            )
          : DhikrPage(
              dhikr: _session.category.items[i],
              onTap: _count,
              wide: wide,
            ),
    ),
  );

  Widget _counter(Size size) {
    final i = _session.index;
    return CounterArch(
      // A fresh arch per dhikr, so the count never runs backwards.
      key: ValueKey(i),
      total: _session.category.items[i].count,
      done: _session.done(i),
      onTap: _count,
      size: size,
    );
  }

  Widget _turn(int by) => IconButton(
    tooltip: by > 0 ? 'الذكر التالي' : 'الذكر السابق',
    onPressed: _session.index + by < 0 ? null : () => _go(_session.index + by),
    icon: Icon(
      by > 0 ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
      size: 28,
    ),
  );

  Widget _play(Dhikr d) => d.audio == null
      ? const SizedBox(width: 48, height: 48)
      : PlayButton(asset: d.audio!, label: 'استماع');

  Widget _narrow(BuildContext context) {
    final t = Tokens.of(context);
    final short = MediaQuery.sizeOf(context).height < 800;
    final fresh =
        !_session.atEnd &&
        _session.index == widget.start &&
        _session.done(_session.index) == 0;
    return Column(
      children: [
        _bar(context, wide: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: ReaderProgress(_session),
        ),
        Expanded(child: _paper(wide: false)),
        if (!_session.atEnd)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Measure(
              max: 480,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _play(_session.category.items[_session.index]),
                      const SizedBox(height: 14),
                      _turn(-1),
                    ],
                  ),
                  _counter(short ? const Size(188, 156) : const Size(236, 200)),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CopyButton(_session.category.items[_session.index]),
                      const SizedBox(height: 14),
                      _turn(1),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (!_session.atEnd)
          AnimatedOpacity(
            opacity: fresh ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: ExcludeSemantics(
                child: Text(
                  'المس أي مكان للعد',
                  style: uiText(13, color: t.inkSoft),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _wide(BuildContext context) {
    final t = Tokens.of(context);
    final d = _session.atEnd ? null : _session.category.items[_session.index];
    return Row(
      children: [
        SizedBox(
          width: 312,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bar(context, wide: true),
              const SizedBox(height: 8),
              Expanded(
                child: ReaderIndex(session: _session, onPick: _go),
              ),
            ],
          ),
        ),
        VerticalDivider(color: t.line, width: 1),
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 28, 40, 0),
                child: ReaderProgress(_session),
              ),
              Expanded(child: _paper(wide: true)),
            ],
          ),
        ),
        if (d != null)
          SizedBox(
            width: 316,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 8, 28),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  _counter(const Size(268, 290)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _turn(-1),
                      Text('مسافة للعد', style: uiText(13, color: t.inkSoft)),
                      _turn(1),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _play(d),
                      const SizedBox(width: 16),
                      CopyButton(d),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const TextSizeSlider(),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
