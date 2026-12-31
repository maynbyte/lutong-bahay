part of 'main.dart';

class Detail extends StatefulWidget {
  final Book book;
  final Dish dish;
  const Detail(this.book, this.dish, {super.key});
  @override
  State<Detail> createState() => _Detail();
}

class _Detail extends State<Detail> {
  late Dish d = widget.dish;
  late int servings = d.serves;
  final checked = <int>{};
  bool steps = false;

  Future<void> launchCookMode({int initialStep = 0}) async {
    final updated = await Navigator.push<Set<int>>(
      context,
      MaterialPageRoute(
        builder: (_) => Cooking(
          d,
          servings,
          initialStep: initialStep,
          initialChecked: checked,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        checked
          ..clear()
          ..addAll(updated);
      });
    }
  }

  Widget statTile(BuildContext c, IconData icon, String label, String value) {
    final p = Palette.of(c);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: p.soft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: p.accent),
                gap(4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.muted,
                    ),
                  ),
                ),
              ],
            ),
            gap(2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget multiplierChip(BuildContext c, String label, int target) {
    final p = Palette.of(c);
    final active = servings == target;
    return Expanded(
      child: Material(
        color: active ? p.accentSoft : p.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: active ? p.accent : p.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => servings = target),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(
              '$label ($target)',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: active ? p.accent : p.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final p = Palette.of(c);
    final book = widget.book;
    final source = d.source;
    final ratio = servings / d.serves;
    final halfServings = (d.serves / 2).round().clamp(1, 999);
    final doubleServings = (d.serves * 2).clamp(1, 999);
    final preppedFraction = d.ingredients.isEmpty
        ? 0.0
        : checked.length / d.ingredients.length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 225,
            pinned: true,
            stretch: true,
            automaticallyImplyLeading: false,
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            leadingWidth: 62,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Center(
                child: CircleAvatar(
                  backgroundColor: cream.withValues(alpha: 0.94),
                  child: const BackButton(color: ink),
                ),
              ),
            ),
            actions: [
              if (d.mine) ...[
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: cream.withValues(alpha: 0.94),
                    foregroundColor: ink,
                  ),
                  tooltip: 'Edit recipe',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () async {
                    final updated = await edit(context, book, d);
                    if (updated != null && mounted) {
                      setState(() {
                        d = updated;
                        servings = d.serves;
                        checked.clear();
                      });
                    }
                  },
                ),
                gap(4),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: cream.withValues(alpha: 0.94),
                    foregroundColor: ink,
                  ),
                  tooltip: 'Delete recipe',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    if (!await confirm(c, 'Delete recipe?', d.name, 'Delete') ||
                        !c.mounted) {
                      return;
                    }
                    if (await protect(
                          c,
                          () => book.change(() {
                            book.own.removeWhere((item) => item.id == d.id);
                            book.saved.remove(d.id);
                          }),
                        ) &&
                        c.mounted) {
                      Navigator.pop(c);
                    }
                  },
                ),
                gap(4),
              ],
              if (d.fromWeb) DownloadAction(book, d) else Heart(book, d),
              gap(12),
            ],
            flexibleSpace: LayoutBuilder(
              builder: (ctx, constraints) {
                final top = MediaQuery.paddingOf(ctx).top;
                final collapsed =
                    constraints.maxHeight <= kToolbarHeight + top + 24;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    FlexibleSpaceBar(
                      collapseMode: CollapseMode.parallax,
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          Photo(d),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x661a0e08),
                                  Colors.transparent,
                                  Color(0x331a0e08),
                                ],
                                stops: [0, 0.35, 1],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: -1,
                            child: Container(
                              height: 22,
                              decoration: BoxDecoration(
                                color: p.bg,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (collapsed)
                      Positioned(
                        left: 66,
                        right: d.mine || d.fromWeb ? 156 : 64,
                        bottom: 14,
                        child: Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: title(20).copyWith(color: p.text),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          d.cuisine,
                          d.group,
                          if (d.region.isNotEmpty) d.region,
                        ].join('  ·  ').toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: p.accent,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                      gap(4),
                      Text(d.name, style: title(29)),
                      if (d.fromWeb) ...[
                        gap(6),
                        ListenableBuilder(
                          listenable: book,
                          builder: (c, _) => Text(
                            book.downloaded(d.id) == null
                                ? 'Online preview · Open Recipe Corpus'
                                : 'Downloaded · Available offline',
                            style: TextStyle(
                              color: p.fresh,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Text(
                          'Check translated instructions and amounts before cooking.',
                        ),
                      ],
                      gap(10),
                      Row(
                        children: [
                          statTile(
                            c,
                            Icons.timer_outlined,
                            'Prep',
                            timeOf(d.prep),
                          ),
                          gap(8),
                          statTile(
                            c,
                            Icons.local_fire_department_outlined,
                            'Cook',
                            timeOf(d.cook),
                          ),
                          gap(8),
                          statTile(
                            c,
                            Icons.bar_chart_rounded,
                            'Difficulty',
                            d.level,
                          ),
                        ],
                      ),
                      gap(10),
                      // Servings scaler card with 1-tap multiplier chips
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(Icons.people_outline, color: p.accent),
                                gap(8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$servings ${d.unit}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (servings != d.serves)
                                        Text(
                                          'Scaled from ${d.serves} · approximate',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: p.muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (servings != d.serves)
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => servings = d.serves),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text('Reset'),
                                  ),
                                IconButton.filledTonal(
                                  style: IconButton.styleFrom(
                                    backgroundColor: p.soft,
                                    foregroundColor: p.text,
                                    minimumSize: const Size(34, 34),
                                  ),
                                  tooltip: 'Fewer servings',
                                  onPressed: servings > 1
                                      ? () => setState(() => servings--)
                                      : null,
                                  icon: const Icon(Icons.remove, size: 18),
                                ),
                                gap(4),
                                IconButton.filledTonal(
                                  style: IconButton.styleFrom(
                                    backgroundColor: p.soft,
                                    foregroundColor: p.text,
                                    minimumSize: const Size(34, 34),
                                  ),
                                  tooltip: 'More servings',
                                  onPressed: servings < 999
                                      ? () => setState(() => servings++)
                                      : null,
                                  icon: const Icon(Icons.add, size: 18),
                                ),
                              ],
                            ),
                            gap(8),
                            Row(
                              children: [
                                multiplierChip(c, '½×', halfServings),
                                gap(8),
                                multiplierChip(c, '1×', d.serves),
                                gap(8),
                                multiplierChip(c, '2×', doubleServings),
                              ],
                            ),
                          ],
                        ),
                      ),
                      gap(12),
                      // Segmented pill switcher for Ingredients vs Steps
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.soft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            for (final v in [false, true])
                              Expanded(
                                child: Material(
                                  color: steps == v
                                      ? p.card
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => setState(() => steps = v),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      child: Text(
                                        v
                                            ? 'Steps (${d.steps.length})'
                                            : 'Ingredients (${d.ingredients.length})',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: steps == v
                                              ? p.accent
                                              : p.muted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      gap(10),
                      if (steps)
                        Column(
                          children: [
                            for (final (i, item) in d.steps.indexed) ...[
                              _stepPreviewCard(c, i, item),
                              gap(10),
                            ],
                          ],
                        )
                      else ...[
                        // Prep progress bar
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${checked.length} of ${d.ingredients.length} prepped',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.muted,
                                ),
                              ),
                            ),
                            if (checked.isNotEmpty)
                              TextButton(
                                onPressed: () => setState(checked.clear),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                ),
                                child: const Text('Uncheck all'),
                              ),
                          ],
                        ),
                        gap(6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: preppedFraction,
                            minHeight: 6,
                            backgroundColor: p.soft,
                            color: p.fresh,
                          ),
                        ),
                        gap(12),
                        for (final (i, line) in d.ingredients.indexed) ...[
                          _ingredientRow(c, i, line, ratio),
                          gap(8),
                        ],
                      ],
                      gap(10),
                      // Attribution & Cooking Notes cards
                      if (d.fromWeb)
                        Card(
                          child: ExpansionTile(
                            leading: Icon(Icons.public, color: p.accent),
                            title: const Text('Source & license'),
                            subtitle: const Text(
                              'Open Recipe Corpus · CC BY-SA 4.0',
                            ),
                            childrenPadding: const EdgeInsets.all(16),
                            children: [
                              SelectableText(
                                d.credits,
                                style: TextStyle(color: p.muted, height: 1.5),
                              ),
                              if (d.photo.isNotEmpty)
                                const Text('AI illustration · CC0 1.0'),
                              TextButton.icon(
                                icon: const Icon(Icons.copy),
                                label: const Text('Copy source link'),
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: source),
                                  );
                                  if (c.mounted)
                                    message(c, 'Source link copied.');
                                },
                              ),
                            ],
                          ),
                        )
                      else if (source.isNotEmpty)
                        Material(
                          color: p.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: p.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Theme(
                            data: Theme.of(
                              c,
                            ).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 2,
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                14,
                                0,
                                14,
                                12,
                              ),
                              leading: Icon(
                                Icons.verified_outlined,
                                color: p.fresh,
                              ),
                              title: const Text(
                                'Source verified',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                Uri.parse(source).host.replaceFirst('www.', ''),
                                style: TextStyle(color: p.muted, fontSize: 12),
                              ),
                              children: [
                                Text(
                                  'The published reference documents this dish. This is a home adaptation with estimated times and an illustrative image.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.muted,
                                    height: 1.4,
                                  ),
                                ),
                                gap(10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: SelectableText(
                                    source,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                gap(6),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: source),
                                      );
                                      if (c.mounted) {
                                        message(c, 'Source copied');
                                      }
                                    },
                                    icon: const Icon(Icons.copy, size: 17),
                                    label: const Text('Copy source link'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.soft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            d.mine
                                ? 'My recipe · Stored on this device'
                                : 'Lutong Bahay · Home version',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.muted,
                            ),
                          ),
                        ),
                      if (!d.mine) ...[
                        gap(10),
                        Material(
                          color: p.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: p.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Theme(
                            data: Theme.of(
                              c,
                            ).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 2,
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                14,
                                0,
                                14,
                                14,
                              ),
                              leading: Icon(
                                Icons.thermostat_outlined,
                                color: p.accent,
                              ),
                              title: const Text(
                                'Cooking notes',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              children: [
                                Text(
                                  'Allow extra time for resting, chilling and marinating. Refrigerate marinades and discard any that touched raw meat. Use a food thermometer. Cook poultry to 74°C, ground beef or pork to 71°C and fish to 63°C. Whole beef and pork cuts need 63°C plus a 3-minute rest.\n\nReference · FoodSafety.gov, Safe Minimum Internal Temperatures',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.muted,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d.steps.length} steps',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      d.minutes < 0
                          ? 'Time unknown'
                          : '${timeOf(d.minutes)} total',
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                  ],
                ),
                gap(14),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start cooking'),
                    onPressed: () => launchCookMode(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ingredientRow(BuildContext c, int i, String line, double ratio) {
    final p = Palette.of(c);
    final done = checked.contains(i);
    final parts = splitAmount(line, ratio);
    return Material(
      color: done ? p.soft : p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        controlAffinity: ListTileControlAffinity.leading,
        checkboxShape: const CircleBorder(),
        activeColor: p.fresh,
        title: Text.rich(
          TextSpan(
            children: [
              if (parts.quantity.isNotEmpty)
                TextSpan(
                  text: parts.quantity,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: done ? p.muted : p.accent,
                  ),
                ),
              TextSpan(
                text: parts.rest,
                style: TextStyle(color: done ? p.muted : p.text),
              ),
            ],
            style: TextStyle(
              fontSize: 15,
              height: 1.35,
              decoration: done ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        value: done,
        onChanged: (v) => setState(() {
          if (v == true) {
            checked.add(i);
          } else {
            checked.remove(i);
          }
        }),
      ),
    );
  }

  Widget _stepPreviewCard(BuildContext c, int i, String item) {
    final p = Palette.of(c);
    final mins = stepMinutes(item);
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => launchCookMode(initialStep: i),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Step ${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: p.accent,
                      ),
                    ),
                  ),
                  if (mins != null) ...[
                    gap(8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.freshSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer_outlined, size: 13, color: p.fresh),
                          gap(4),
                          Text(
                            '${timeOf(mins)} timer',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.fresh,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Icon(Icons.play_circle_outline, size: 18, color: p.muted),
                ],
              ),
              gap(10),
              Text(item, style: const TextStyle(fontSize: 16, height: 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}

class Cooking extends StatefulWidget {
  final Dish d;
  final int servings;
  final int initialStep;
  final Set<int> initialChecked;
  const Cooking(
    this.d,
    this.servings, {
    this.initialStep = 0,
    this.initialChecked = const {},
    super.key,
  });
  @override
  State<Cooking> createState() => _Cooking();
}

class _Cooking extends State<Cooking> {
  Timer? ticker;
  DateTime? end;
  late int step = widget.initialStep.clamp(0, widget.d.steps.length - 1);
  late int seconds = _defaultSecondsFor(step);
  late final Set<int> checked = Set<int>.from(widget.initialChecked);
  late final PageController pages = PageController(initialPage: step);

  int _defaultSecondsFor(int index) {
    final detected = stepMinutes(widget.d.steps[index]);
    return (detected ?? 5) * 60;
  }

  @override
  void initState() {
    super.initState();
    local.invokeMethod('awake', true);
  }

  @override
  void dispose() {
    ticker?.cancel();
    pages.dispose();
    local.invokeMethod('awake', false);
    super.dispose();
  }

  void pause() {
    ticker?.cancel();
    end = null;
  }

  void toggle() {
    if (end != null) {
      setState(pause);
      return;
    }
    if (seconds == 0) seconds = _defaultSecondsFor(step);
    end = DateTime.now().add(Duration(seconds: seconds));
    setState(() {});
    ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = (end!.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      if (left <= 0) {
        pause();
        SystemSound.play(SystemSoundType.alert);
        if (mounted) message(context, 'Time’s up!');
      }
      if (left != seconds && mounted) {
        setState(() => seconds = left < 0 ? 0 : left);
      }
    });
  }

  void goToStep(int target) {
    if (target < 0 || target >= widget.d.steps.length) return;
    pages.animateToPage(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void openIngredientsSheet() {
    final d = widget.d;
    final ratio = widget.servings / d.serves;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = Palette.of(ctx);
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ingredients · ${widget.servings} ${d.unit}',
                          style: title(20),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.freshSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${checked.length}/${d.ingredients.length} prepped',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.fresh,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    itemCount: d.ingredients.length,
                    itemBuilder: (_, i) {
                      final done = checked.contains(i);
                      final parts = splitAmount(d.ingredients[i], ratio);
                      return CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        checkboxShape: const CircleBorder(),
                        activeColor: p.fresh,
                        value: done,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              checked.add(i);
                            } else {
                              checked.remove(i);
                            }
                          });
                          setSheetState(() {});
                        },
                        title: Text.rich(
                          TextSpan(
                            children: [
                              if (parts.quantity.isNotEmpty)
                                TextSpan(
                                  text: parts.quantity,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: done ? p.muted : p.accent,
                                  ),
                                ),
                              TextSpan(text: parts.rest),
                            ],
                            style: TextStyle(
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: done ? p.muted : p.text,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final p = Palette.of(c);
    final d = widget.d;
    final last = step == d.steps.length - 1;
    final detected = stepMinutes(d.steps[step]);
    final running = end != null;
    final timeDisplay =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) Navigator.pop(c, checked);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => Navigator.pop(c, checked)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wb_sunny_outlined, size: 12, color: p.fresh),
                  gap(4),
                  Text(
                    'Screen stays awake',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.fresh,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Ingredients',
              icon: const Icon(Icons.list_alt_rounded),
              onPressed: openIngredientsSheet,
            ),
            gap(4),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    // Segmented step progress bar
                    Row(
                      children: [
                        for (int i = 0; i < d.steps.length; i++) ...[
                          Expanded(
                            child: GestureDetector(
                              onTap: () => goToStep(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i <= step ? p.accent : p.raised,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                          if (i < d.steps.length - 1) gap(6),
                        ],
                      ],
                    ),
                    gap(18),
                    // Swipeable step pages
                    Expanded(
                      child: PageView.builder(
                        controller: pages,
                        itemCount: d.steps.length,
                        onPageChanged: (index) {
                          setState(() {
                            step = index;
                            if (end == null) {
                              seconds = _defaultSecondsFor(index);
                            }
                          });
                        },
                        itemBuilder: (_, i) {
                          final cue = stepMinutes(d.steps[i]);
                          return ListView(
                            padding: const EdgeInsets.only(bottom: 12),
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.accentSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Step ${i + 1} of ${d.steps.length}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: p.accent,
                                      ),
                                    ),
                                  ),
                                  if (cue != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.freshSoft,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.timer_outlined,
                                            size: 14,
                                            color: p.fresh,
                                          ),
                                          gap(4),
                                          Text(
                                            '${timeOf(cue)} in this step',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: p.fresh,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              gap(18),
                              Text(
                                d.steps[i],
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 23,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    gap(10),
                    // Docked smart kitchen timer card (always visible)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: running ? p.accentSoft : p.soft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: running ? p.accent : p.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Kitchen timer · Keep this screen open',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                              if (detected != null && !running) ...[
                                gap(8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.card,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'Auto ${detected}m',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          gap(8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: p.card,
                                  foregroundColor: p.text,
                                  minimumSize: const Size(38, 38),
                                ),
                                tooltip: 'Subtract a minute',
                                onPressed: !running && seconds > 60
                                    ? () => setState(() => seconds -= 60)
                                    : null,
                                icon: const Icon(Icons.remove, size: 18),
                              ),
                              gap(14),
                              Text(
                                timeDisplay,
                                style: title(32).copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              gap(14),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: p.card,
                                  foregroundColor: p.text,
                                  minimumSize: const Size(38, 38),
                                ),
                                tooltip: 'Add a minute',
                                onPressed: !running
                                    ? () => setState(() => seconds += 60)
                                    : null,
                                icon: const Icon(Icons.add, size: 18),
                              ),
                            ],
                          ),
                          gap(8),
                          Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.accent,
                                  foregroundColor: p.onAccent,
                                  minimumSize: const Size(124, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                onPressed: toggle,
                                icon: Icon(
                                  running
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 19,
                                ),
                                label: Text(running ? 'Pause' : 'Start timer'),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  pause();
                                  seconds = _defaultSecondsFor(step);
                                }),
                                child: const Text('Reset'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    gap(14),
                    // Bottom step navigation
                    Row(
                      children: [
                        if (step > 0) ...[
                          IconButton.outlined(
                            style: IconButton.styleFrom(
                              minimumSize: const Size(52, 52),
                              side: BorderSide(color: p.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            tooltip: 'Previous step',
                            onPressed: () => goToStep(step - 1),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          gap(10),
                        ],
                        Expanded(
                          child: FilledButton(
                            style: last
                                ? FilledButton.styleFrom(
                                    backgroundColor: p.fresh,
                                    foregroundColor: Colors.white,
                                  )
                                : null,
                            onPressed: () {
                              if (last) {
                                Navigator.pop(c, checked);
                              } else {
                                goToStep(step + 1);
                              }
                            },
                            child: Text(
                              last ? 'Finish · Kain na!' : 'Next step',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
