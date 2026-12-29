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
  @override
  Widget build(BuildContext c) {
    final book = widget.book;
    final source = d.source;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              SizedBox(height: 285, width: double.infinity, child: Photo(d)),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: cream,
                        child: BackButton(color: ink),
                      ),
                      const Spacer(),
                      if (d.mine) ...[
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: cream,
                            foregroundColor: ink,
                          ),
                          tooltip: 'Edit recipe',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final updated = await edit(context, book, d);
                            if (updated != null && mounted)
                              setState(() {
                                d = updated;
                                servings = d.serves;
                                checked.clear();
                              });
                          },
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: cream,
                            foregroundColor: ink,
                          ),
                          tooltip: 'Delete recipe',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (!await confirm(
                                  c,
                                  'Delete recipe?',
                                  d.name,
                                  'Delete',
                                ) ||
                                !c.mounted)
                              return;
                            if (await protect(
                                  c,
                                  () => book.change(() {
                                    book.own.removeWhere(
                                      (item) => item.id == d.id,
                                    );
                                    book.saved.remove(d.id);
                                  }),
                                ) &&
                                c.mounted)
                              Navigator.pop(c);
                          },
                        ),
                      ],
                      Heart(book, d),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    d.cuisine,
                    d.group,
                    if (d.region != '') d.region,
                  ].join('  /  ').toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: accent(c),
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
                gap(8),
                Text(d.name, style: title(32)),
                gap(10),
                Wrap(
                  spacing: 14,
                  runSpacing: 5,
                  children: [
                    Text('Prep ${timeOf(d.prep)}'),
                    Text('Cook ${timeOf(d.cook)}'),
                    Text(d.level),
                  ],
                ),
                gap(10),
                Row(
                  children: [
                    const Icon(Icons.people_outline),
                    gap(7),
                    Text(
                      '$servings ${d.unit}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Fewer servings',
                      onPressed: servings > 1
                          ? () => setState(() => servings--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      tooltip: 'More servings',
                      onPressed: servings < 999
                          ? () => setState(() => servings++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                if (servings != d.serves)
                  TextButton(
                    onPressed: () => setState(() => servings = d.serves),
                    child: Text('Approximate amounts · Reset to ${d.serves}'),
                  ),
                Row(
                  children: [
                    for (final v in [false, true])
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => steps = v),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  width: steps == v ? 3 : 1,
                                  color: steps == v
                                      ? accent(c)
                                      : Theme.of(c).dividerColor,
                                ),
                              ),
                            ),
                            child: Text(
                              v ? 'Steps' : 'Ingredients',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: steps == v ? accent(c) : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                gap(8),
                if (steps)
                  for (final (i, item) in d.steps.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(radius: 14, child: Text('${i + 1}')),
                          gap(12),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 17,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                else
                  for (final (i, line) in d.ingredients.indexed)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      checkboxShape: const CircleBorder(),
                      title: Text(
                        amount(line, servings / d.serves),
                        style: TextStyle(
                          decoration: checked.contains(i)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      value: checked.contains(i),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          checked.add(i);
                        } else {
                          checked.remove(i);
                        }
                      }),
                    ),
                const Divider(),
                if (source.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    leading: Icon(Icons.verified_outlined, color: accent(c)),
                    title: const Text('Source verified'),
                    subtitle: Text(
                      Uri.parse(source).host.replaceFirst('www.', ''),
                    ),
                    children: [
                      const Text(
                        'The published reference documents this dish. This is a home adaptation with estimated times and an illustrative image.',
                      ),
                      gap(10),
                      SelectableText(source),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: source));
                          if (c.mounted) message(c, 'Source copied');
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy source link'),
                      ),
                    ],
                  )
                else
                  Text(
                    d.mine
                        ? 'My recipe · Stored on this device'
                        : 'Lutong Bahay · Home version',
                  ),
                if (!d.mine)
                  const ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text('Cooking notes'),
                    children: [
                      Text(
                        'Allow extra time for resting, chilling and marinating. Refrigerate marinades and discard any that touched raw meat. Use a food thermometer. Cook poultry to 74°C, ground beef or pork to 71°C and fish to 63°C. Whole beef and pork cuts need 63°C plus a 3-minute rest.\n\nReference • FoodSafety.gov, Safe Minimum Internal Temperatures',
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: FilledButton.icon(
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start cooking'),
            onPressed: () => Navigator.push(
              c,
              MaterialPageRoute(builder: (_) => Cooking(d, servings)),
            ),
          ),
        ),
      ),
    );
  }
}

class Cooking extends StatefulWidget {
  final Dish d;
  final int servings;
  const Cooking(this.d, this.servings, {super.key});
  @override
  State<Cooking> createState() => _Cooking();
}

class _Cooking extends State<Cooking> {
  Timer? ticker;
  DateTime? end;
  int step = 0, seconds = 300;
  @override
  void initState() {
    super.initState();
    local.invokeMethod('awake', true);
  }

  @override
  void dispose() {
    ticker?.cancel();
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
    if (seconds == 0) seconds = 300;
    end = DateTime.now().add(Duration(seconds: seconds));
    setState(() {});
    ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = (end!.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      if (left <= 0) {
        pause();
        SystemSound.play(SystemSoundType.alert);
        message(context, 'Time’s up!');
      }
      if (left != seconds) setState(() => seconds = left < 0 ? 0 : left);
    });
  }

  @override
  Widget build(BuildContext c) {
    final d = widget.d;
    final last = step == d.steps.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.name),
        actions: [
          IconButton(
            tooltip: 'Ingredients',
            icon: const Icon(Icons.list_alt),
            onPressed: () => showModalBottomSheet(
              context: c,
              showDragHandle: true,
              builder: (_) => SafeArea(
                child: ListView(
                  children: [
                    for (final line in d.ingredients)
                      ListTile(
                        title: Text(amount(line, widget.servings / d.serves)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              LinearProgressIndicator(value: (step + 1) / d.steps.length),
              gap(20),
              Expanded(
                child: ListView(
                  key: ValueKey(step),
                  children: [
                    Text(
                      'Step ${step + 1} of ${d.steps.length}',
                      style: title(28),
                    ),
                    gap(),
                    Text(
                      d.steps[step],
                      style: const TextStyle(fontSize: 24, height: 1.45),
                    ),
                    gap(35),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            const Text('Kitchen timer · Keep this screen open'),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  tooltip: 'Subtract a minute',
                                  onPressed: end == null && seconds > 60
                                      ? () => setState(() => seconds -= 60)
                                      : null,
                                  icon: const Icon(Icons.remove),
                                ),
                                Text(
                                  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}',
                                  style: title(32),
                                ),
                                IconButton(
                                  tooltip: 'Add a minute',
                                  onPressed: end == null
                                      ? () => setState(() => seconds += 60)
                                      : null,
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: toggle,
                                  child: Text(
                                    end == null ? 'Start timer' : 'Pause',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(() {
                                    pause();
                                    seconds = 300;
                                  }),
                                  child: const Text('Reset'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              gap(),
              Row(
                children: [
                  if (step > 0)
                    IconButton(
                      tooltip: 'Previous step',
                      onPressed: () => setState(() => step--),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (last) {
                          Navigator.pop(c);
                        } else {
                          setState(() => step++);
                        }
                      },
                      child: Text(last ? 'Finish · Kain na!' : 'Next step'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
