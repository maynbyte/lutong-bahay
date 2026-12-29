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
    final prep = int.parse(value('Prep (min)')),
        cook = int.parse(value('Cook (min)'));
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

  Widget field(
    String k, {
    bool multi = false,
    bool numeric = false,
    Set<String>? choices,
    String? hint,
  }) => TextFormField(
    controller: fields[k],
    minLines: multi ? 3 : 1,
    maxLines: multi ? null : 1,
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
      suffixIcon: choices == null
          ? null
          : PopupMenuButton<String>(
              icon: const Icon(Icons.expand_more),
              onSelected: (v) => fields[k]!.text = v,
              itemBuilder: (_) => [
                for (final x in choices)
                  PopupMenuItem(value: x, child: Text(x)),
              ],
            ),
    ),
  );
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.dish == null ? 'Add recipe' : 'Edit recipe',
        style: title(25),
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () async {
                  await protect(context, () async {
                    final pic = await local.invokeMethod<String>('photo');
                    if (pic != null && mounted) setState(() => image = pic);
                  });
                },
                child: Container(
                  height: 160,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: accent(c).withValues(alpha: .06),
                    border: Border.all(color: accent(c)),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: image.isNotEmpty
                      ? Image.memory(
                          base64Decode(image),
                          fit: BoxFit.cover,
                          errorBuilder: (_, e, s) =>
                              const Center(child: Text('Replace photo')),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: accent(c),
                              size: 40,
                            ),
                            gap(6),
                            const Text('Add photo'),
                          ],
                        ),
                ),
              ),
              if (image.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => image = ''),
                  child: const Text('Remove photo'),
                ),
              gap(20),
              field('Recipe name'),
              gap(),
              field('Cuisine', choices: widget.book.cuisines),
              gap(5),
              const Text('Choose a cuisine or type a new one.'),
              gap(),
              field('Category', choices: widget.book.groups),
              gap(),
              field('Region', hint: 'Optional'),
              gap(18),
              Row(
                children: [
                  Expanded(child: field('Prep (min)', numeric: true)),
                  gap(10),
                  Expanded(child: field('Cook (min)', numeric: true)),
                  gap(10),
                  Expanded(child: field('Servings', numeric: true)),
                ],
              ),
              gap(22),
              field(
                'Ingredients',
                multi: true,
                hint: '1 kg chicken\n3 cloves garlic',
              ),
              gap(6),
              const Text(
                'One per line. Start with a number for serving adjustments.',
              ),
              gap(20),
              field('Steps', multi: true, hint: 'Add each step on a new line'),
              gap(6),
              const Text('Each line becomes a step in cooking mode.'),
              gap(24),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(saving ? 'Saving…' : 'Save recipe'),
              ),
              gap(36),
            ],
          ),
        ),
      ),
    ),
  );
}
