part of 'main.dart';

Future<Dish?> edit(BuildContext c, Book b, [Dish? dish]) =>
    Navigator.push<Dish>(c, MaterialPageRoute(builder: (_) => Editor(b, dish)));

class Editor extends StatefulWidget {
  final Book book;
  final Dish? dish;
  const Editor(this.book, this.dish, {super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  final key = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  String image = '';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.dish;
    image = d?.photo ?? '';
    final data = {
      'Recipe name': d?.name ?? '',
      'Cuisine': d?.cuisine ?? 'Filipino',
      'Category': d?.group ?? 'Main dish',
      'Region': d?.region ?? '',
      'Prep (min)': '${d?.prep ?? 10}',
      'Cook (min)': '${d?.cook ?? 20}',
      'Servings': '${d?.serves ?? 4}',
      'Ingredients': d?.ingredients.join('\n') ?? '',
      'Steps': d?.steps.join('\n') ?? '',
    };
    data.forEach((k, v) => fields[k] = TextEditingController(text: v));
  }

  @override
  void dispose() {
    for (final f in fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  String value(String k) => fields[k]!.text.trim();
  List<String> lines(String k) => value(
    k,
  ).split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  Future<void> save() async {
    if (saving || !key.currentState!.validate()) return;
    final b = widget.book;
    final prep = int.parse(value('Prep (min)'));
    final cook = int.parse(value('Cook (min)'));
    if (prep + cook == 0) {
      message(context, 'Enter preparation or cooking time.');
      return;
    }
    setState(() => saving = true);
    final name = value('Cuisine');
    final dish = Dish({
      'id': widget.dish?.id ?? 'user-${DateTime.now().microsecondsSinceEpoch}',
      'name': value('Recipe name'),
      'cuisine': b.cuisines.firstWhere(
        (e) => e.toLowerCase() == name.toLowerCase(),
        orElse: () => name,
      ),
      'group': value('Category'),
      'region': value('Region'),
      'photo': image,
      'prep': prep,
      'cook': cook,
      'serves': int.parse(value('Servings')),
      'ingredients': lines('Ingredients'),
      'steps': lines('Steps'),
    }, mine: true);
    final ok = await protect(
      context,
      () => b.change(() {
        b.own.removeWhere((item) => item.id == dish.id);
        b.own.insert(0, dish);
      }),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, dish);
      message(context, 'Recipe saved on this device.');
    } else {
      setState(() => saving = false);
    }
  }

  Widget sectionCard(
    BuildContext c, {
    required String heading,
    Widget? badge,
    required List<Widget> children,
  }) {
    final p = Palette.of(c);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                heading.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: p.muted,
                ),
              ),
              const Spacer(),
              if (badge != null) badge,
            ],
          ),
          gap(14),
          ...children,
        ],
      ),
    );
  }

  Widget suggestionChips(
    BuildContext c,
    String fieldKey,
    Iterable<String> items,
  ) {
    final p = Palette.of(c);
    final current = value(fieldKey).toLowerCase();
    final unique = items.toSet().toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in unique) ...[
            Material(
              color: current == item.toLowerCase() ? p.accentSoft : p.soft,
              shape: StadiumBorder(
                side: BorderSide(
                  color: current == item.toLowerCase() ? p.accent : p.border,
                ),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => setState(() => fields[fieldKey]!.text = item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: current == item.toLowerCase() ? p.accent : p.muted,
                    ),
                  ),
                ),
              ),
            ),
            gap(6),
          ],
        ],
      ),
    );
  }

  Widget field(
    String k, {
    bool multi = false,
    bool numeric = false,
    String? hint,
    bool listen = false,
  }) => TextFormField(
    controller: fields[k],
    minLines: multi ? 4 : 1,
    maxLines: multi ? null : 1,
    onChanged: listen ? (_) => setState(() {}) : null,
    keyboardType: numeric
        ? TextInputType.number
        : multi
        ? TextInputType.multiline
        : TextInputType.text,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: numeric
        ? [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(k == 'Servings' ? 3 : 5),
          ]
        : null,
    validator: (v) =>
        k != 'Region' &&
            (v!.trim().isEmpty || (k == 'Servings' && int.tryParse(v) == 0))
        ? 'Required'
        : null,
    decoration: InputDecoration(
      labelText: k,
      hintText: hint,
      alignLabelWithHint: true,
    ),
  );

  @override
  Widget build(BuildContext c) {
    final p = Palette.of(c);
    final ingCount = lines('Ingredients').length;
    final stepCount = lines('Steps').length;
    final categorySuggestions = <String>{'Main dish', ...widget.book.groups};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.dish == null ? 'Add recipe' : 'Edit recipe',
          style: title(24),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : save,
            child: Text(
              saving ? 'Saving…' : 'Save',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          gap(6),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              child: Form(
                key: key,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sectionCard(
                      c,
                      heading: 'Photo & basics',
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            await protect(context, () async {
                              final pic = await local.invokeMethod<String>(
                                'photo',
                              );
                              if (pic != null && mounted) {
                                setState(() => image = pic);
                              }
                            });
                          },
                          child: Container(
                            height: 164,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: p.accentSoft.withValues(alpha: 0.55),
                              border: Border.all(
                                color: p.accent.withValues(alpha: 0.55),
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: image.isNotEmpty
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.memory(
                                        base64Decode(image),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, e, s) => const Center(
                                          child: Text('Replace photo'),
                                        ),
                                      ),
                                      Positioned(
                                        right: 10,
                                        bottom: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xcc1a0e08),
                                            borderRadius: BorderRadius.circular(
                                              99,
                                            ),
                                          ),
                                          child: const Text(
                                            'Tap to change',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        color: p.accent,
                                        size: 36,
                                      ),
                                      gap(8),
                                      Text(
                                        'Add photo',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: p.accent,
                                        ),
                                      ),
                                      gap(2),
                                      Text(
                                        'Compressed and stored locally on device',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        if (image.isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => setState(() => image = ''),
                              icon: const Icon(Icons.delete_outline, size: 17),
                              label: const Text('Remove photo'),
                            ),
                          ),
                        gap(16),
                        field('Recipe name'),
                        gap(14),
                        field('Cuisine', listen: true),
                        gap(8),
                        suggestionChips(c, 'Cuisine', widget.book.cuisines),
                        gap(4),
                        Text(
                          'Tap a suggestion or type a new cuisine name.',
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                        gap(14),
                        field('Category', listen: true),
                        gap(8),
                        suggestionChips(c, 'Category', categorySuggestions),
                        gap(14),
                        field('Region', hint: 'Optional (e.g. Cavite, Bicol)'),
                      ],
                    ),
                    gap(14),
                    sectionCard(
                      c,
                      heading: 'Timing & yield',
                      children: [
                        Row(
                          children: [
                            Expanded(child: field('Prep (min)', numeric: true)),
                            gap(10),
                            Expanded(child: field('Cook (min)', numeric: true)),
                            gap(10),
                            Expanded(child: field('Servings', numeric: true)),
                          ],
                        ),
                      ],
                    ),
                    gap(14),
                    sectionCard(
                      c,
                      heading: 'Ingredients',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.freshSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$ingCount ${ingCount == 1 ? "item" : "items"}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: p.fresh,
                          ),
                        ),
                      ),
                      children: [
                        field(
                          'Ingredients',
                          multi: true,
                          listen: true,
                          hint: '1 kg chicken\n3 cloves garlic',
                        ),
                        gap(6),
                        Text(
                          'One per line. Start with a number for serving adjustments.',
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                      ],
                    ),
                    gap(14),
                    sectionCard(
                      c,
                      heading: 'Cooking steps',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$stepCount ${stepCount == 1 ? "step" : "steps"}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                          ),
                        ),
                      ),
                      children: [
                        field(
                          'Steps',
                          multi: true,
                          listen: true,
                          hint: 'Add each step on a new line',
                        ),
                        gap(6),
                        Text(
                          'Each line becomes a swipeable step in cooking mode.',
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                      ],
                    ),
                    gap(22),
                    FilledButton(
                      onPressed: saving ? null : save,
                      child: Text(saving ? 'Saving…' : 'Save recipe'),
                    ),
                    gap(24),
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
