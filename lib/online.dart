part of 'main.dart';

class OnlineRecipes extends StatefulWidget {
  final Book book;
  final RecipeApi api;
  final bool showDownloads;
  const OnlineRecipes(
    this.book, {
    super.key,
    this.api = const RecipeApi(),
    this.showDownloads = false,
  });

  @override
  State<OnlineRecipes> createState() => _OnlineRecipesState();
}

class _OnlineRecipesState extends State<OnlineRecipes> {
  final input = TextEditingController();
  final hits = <String, SearchHit>{};
  bool loading = false, searched = false, illustrated = false;
  String query = '';
  String? cursor, error, opening;
  Book get book => widget.book;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  String explain(Object e) => e is RateLimited
      ? 'Too many searches. Wait a few seconds and retry.'
      : e is FormatException || e is TypeError
      ? 'This recipe data is incomplete. Try another search.'
      : 'Online recipes are unavailable. Check your connection or open Downloads.';

  Future<void> search({bool more = false, bool photos = false}) async {
    if (loading || opening != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      if (!more) {
        hits.clear();
        query = input.text.trim();
        cursor = null;
        illustrated = photos;
      }
      loading = searched = true;
      error = null;
    });
    try {
      final page = await widget.api.search(
        query,
        cursor: cursor,
        illustrated: illustrated,
      );
      if (!mounted) return;
      for (final hit in page.results) {
        hits[hit.id] = hit;
      }
      cursor = page.cursor == cursor ? null : page.cursor;
    } catch (e) {
      error = explain(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> open(SearchHit hit) async {
    if (opening != null || loading) return;
    setState(() => opening = hit.id);
    try {
      final dish =
          book.downloaded('orc-${hit.id}') ?? await widget.api.fetch(hit.id);
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => Detail(book, dish)),
        );
      }
    } catch (e) {
      if (mounted) message(context, explain(e));
    } finally {
      if (mounted) setState(() => opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final busy = loading || opening != null;
    final items = hits.values.toList();
    return DefaultTabController(
      length: 2,
      initialIndex: widget.showDownloads ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Find recipes', style: title(23)),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Online'),
              Tab(text: 'Downloads'),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: TabBarView(
                children: [
                  ListView(
                    key: const PageStorageKey('online'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        controller: input,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => search(),
                        maxLength: 100,
                        decoration: InputDecoration(
                          hintText: 'Dish or ingredient',
                          counterText: '',
                          suffixIcon: IconButton.filled(
                            tooltip: 'Search online',
                            onPressed: busy ? null : () => search(),
                            icon: const Icon(Icons.search),
                          ),
                        ),
                      ),
                      gap(12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final word in [
                            'Chicken',
                            'Rice',
                            'Pasta',
                            'Illustrated',
                          ])
                            ActionChip(
                              label: Text(word),
                              avatar: word == 'Illustrated'
                                  ? const Icon(Icons.image_outlined, size: 17)
                                  : null,
                              onPressed: busy
                                  ? null
                                  : () {
                                      input.text = word == 'Illustrated'
                                          ? ''
                                          : word;
                                      search(photos: word == 'Illustrated');
                                    },
                            ),
                        ],
                      ),
                      gap(16),
                      if (!searched) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.public_rounded,
                                  color: p.accent,
                                  size: 32,
                                ),
                                gap(10),
                                Text('Beyond the cookbook', style: title(23)),
                                gap(8),
                                const Text(
                                  'Search for a dish, open it and tap Download to cook offline. Only online searches and recipe requests go to recipes.airon.app.',
                                ),
                                gap(14),
                                FilledButton.tonal(
                                  onPressed: () => search(),
                                  child: const Text('Browse all recipes'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else ...[
                        if (loading && hits.isEmpty)
                          const LinearProgressIndicator(),
                        if (error == null && !loading && hits.isEmpty)
                          const Text(
                            'No recipes found. Try a different dish or ingredient.',
                          ),
                        if (items.isNotEmpty)
                          Text(
                            illustrated
                                ? 'Illustrated recipes'
                                : query.isEmpty
                                ? 'All recipes'
                                : 'Results for “$query”',
                            style: title(21),
                          ),
                        for (final hit in items)
                          Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              title: Text(
                                hit.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                [
                                  [
                                    hit.cuisine,
                                    if (hit.minutes != null)
                                      timeOf(hit.minutes!),
                                  ].join(' · '),
                                  if (hit.summary.isNotEmpty) hit.summary,
                                ].join('\n'),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: opening == hit.id
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : book.downloaded('orc-${hit.id}') != null
                                  ? Icon(
                                      Icons.offline_pin,
                                      color: p.fresh,
                                      semanticLabel: 'Downloaded',
                                    )
                                  : const Icon(Icons.chevron_right),
                              onTap: busy ? null : () => open(hit),
                            ),
                          ),
                        if (error != null) ...[
                          Text(error!),
                          TextButton(
                            onPressed: () => search(more: true),
                            child: const Text('Retry'),
                          ),
                        ] else if (cursor != null)
                          TextButton(
                            onPressed: busy ? null : () => search(more: true),
                            child: Text(loading ? 'Loading…' : 'Load more'),
                          ),
                      ],
                      gap(14),
                      Text(
                        'Open Recipe Corpus · CC BY-SA 4.0\nEnglish translations may contain errors. Check amounts and directions before cooking. Source credits appear in each recipe.',
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                  ListenableBuilder(
                    listenable: book,
                    builder: (c, _) {
                      if (book.downloads.isEmpty) {
                        return ListView(
                          padding: const EdgeInsets.all(28),
                          children: [
                            gap(24),
                            Icon(
                              Icons.download_for_offline_outlined,
                              size: 46,
                              color: p.fresh,
                            ),
                            gap(12),
                            Text(
                              'No downloads yet',
                              textAlign: TextAlign.center,
                              style: title(23),
                            ),
                            gap(8),
                            const Text(
                              'Open a recipe in Online and tap Download. Your copies will appear here even without a connection.',
                              textAlign: TextAlign.center,
                            ),
                            gap(18),
                            TextButton(
                              onPressed: () =>
                                  DefaultTabController.of(c).animateTo(0),
                              child: const Text('Explore online'),
                            ),
                          ],
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: book.downloads.length,
                        itemBuilder: (c, i) {
                          final d = book.downloads[i];
                          return Card(
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox.square(
                                  dimension: 52,
                                  child: Photo(d),
                                ),
                              ),
                              title: Text(d.name),
                              subtitle: Text(
                                '${d.cuisine} · Available offline',
                              ),
                              onTap: () => Navigator.push(
                                c,
                                MaterialPageRoute(
                                  builder: (_) => Detail(book, d),
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: 'Remove download',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (await confirm(
                                        c,
                                        'Remove download?',
                                        'This removes ${d.name} and its favorite from this device.',
                                        'Remove',
                                      ) &&
                                      c.mounted) {
                                    await protect(
                                      c,
                                      () => book.removeDownload(d.id),
                                    );
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DownloadAction extends StatefulWidget {
  final Book book;
  final Dish dish;
  const DownloadAction(this.book, this.dish, {super.key});
  @override
  State<DownloadAction> createState() => _DownloadActionState();
}

class _DownloadActionState extends State<DownloadAction> {
  bool saving = false;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.book,
    builder: (c, _) {
      if (widget.book.downloaded(widget.dish.id) != null)
        return Heart(widget.book, widget.dish);
      return FilledButton.icon(
        icon: const Icon(Icons.download_outlined, size: 18),
        label: Text(saving ? 'Saving…' : 'Download'),
        onPressed: saving
            ? null
            : () async {
                setState(() => saving = true);
                final ok = await protect(
                  c,
                  () => widget.book.download(widget.dish),
                );
                if (!mounted) return;
                setState(() => saving = false);
                if (ok)
                  message(
                    context,
                    'Downloaded. Open Saved → Downloads to cook offline.',
                  );
              },
      );
    },
  );
}
