import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lumenpass_core/lumenpass_core.dart';

import '../../../core/repository/providers.dart';
import '../application/vault_entries_providers.dart';
import '../application/vault_items_list_providers.dart';
import 'vault_create_item.dart';
import 'vault_entry_context_menu.dart';
import 'vault_entry_list_tile.dart';
import 'vault_item_details_modal.dart';

const _screenBackground = Color(0xFFFDFDFE);
const _sectionText = Color(0xFF56717A);
const _titleText = Color(0xFF163640);
const _subtitleText = Color(0xFF6B7A83);
const _sortAccent = Color(0xFF2F67E3);
const _headerInk = Color(0xFF0A3B48);
const _pageInset = 20.0;
const _searchBorderColor = Color(0xFFE3EAF0);
const _searchRadius = BorderRadius.all(Radius.circular(12));
const _floatingContentBottomPadding = 84.0;

/// Shared month-header formatter. Constructed once instead of per build so
/// the (relatively expensive) intl pattern compilation doesn't run on every
/// keystroke-driven rebuild.
final DateFormat _monthHeaderFormat = DateFormat('MMMM yyyy');

Future<void> openVaultAllItemsScreen(
  BuildContext context, {
  String title = 'All items',
  String? categoryUuid,
  bool uncategorizedOnly = false,
  String? itemTypeId,
  String? tag,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => VaultAllItemsScreen(
        title: title,
        categoryUuid: categoryUuid,
        uncategorizedOnly: uncategorizedOnly,
        itemTypeId: itemTypeId,
        tag: tag,
      ),
    ),
  );
}

class VaultAllItemsScreen extends ConsumerStatefulWidget {
  const VaultAllItemsScreen({
    super.key,
    this.title = 'All items',
    this.categoryUuid,
    this.uncategorizedOnly = false,
    this.itemTypeId,
    this.tag,
  });

  final String title;
  final String? categoryUuid;
  final bool uncategorizedOnly;
  final String? itemTypeId;
  final String? tag;

  @override
  ConsumerState<VaultAllItemsScreen> createState() =>
      _VaultAllItemsScreenState();
}

enum _VaultAllItemsSort { newestFirst, oldestFirst }

class _VaultAllItemsScreenState extends ConsumerState<VaultAllItemsScreen> {
  /// Debounce window for search input. Matches the desktop vault search so
  /// fast typing coalesces into one filter/sort pass instead of one per
  /// keystroke (which re-scanned the whole vault on every character).
  static const Duration _searchDebounce = Duration(milliseconds: 150);

  late final TextEditingController _searchController;
  String _query = '';
  _VaultAllItemsSort _sort = _VaultAllItemsSort.newestFirst;
  Timer? _searchDebounceTimer;
  int _searchSequence = 0;

  /// Memoized lowercase search haystacks, keyed by entry uuid. Rebuilt only
  /// when the underlying entry list changes (snapshot publish), so typing in
  /// the search field reuses the cached strings instead of re-joining every
  /// entry's fields on each keystroke.
  Map<String, String> _haystackCache = const {};
  List<KdbxEntry>? _haystackCacheSource;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final next = _searchController.text;
    if (next == _query) {
      return;
    }
    final sequence = ++_searchSequence;
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounce, () {
      if (!mounted || sequence != _searchSequence) return;
      setState(() {
        _query = next;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final database = ref.watch(activeDatabaseProvider);
    final allEntries = ref.watch(vaultVisibleEntriesProvider);
    final scopedEntries = _applyScreenScope(
      entries: allEntries,
      database: database,
    );
    final entries = _filterAndSortEntries(
      entries: scopedEntries,
      query: _query,
      sort: _sort,
    );
    final items = _buildListItems(entries);

    return Scaffold(
      backgroundColor: _screenBackground,
      appBar: VaultBrowseAppBar(
        title: widget.title,
        sortAction: PopupMenuButton<_VaultAllItemsSort>(
          tooltip: 'Sort items',
          offset: const Offset(0, 44),
          color: Colors.white,
          elevation: 12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.sort_rounded, size: 18),
          onSelected: (next) {
            if (next == _sort) return;
            setState(() {
              _sort = next;
            });
          },
          itemBuilder: (context) => [
            _buildSortMenuItem(
              value: _VaultAllItemsSort.newestFirst,
              icon: Icons.schedule_rounded,
              label: 'Newest first',
            ),
            _buildSortMenuItem(
              value: _VaultAllItemsSort.oldestFirst,
              icon: Icons.history_rounded,
              label: 'Oldest first',
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(_pageInset, 10, _pageInset, 6),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _searchController,
                builder: (context, value, _) {
                  return TextField(
                    controller: _searchController,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: _titleText, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: widget.title == 'All items'
                          ? 'Find in All items'
                          : 'Search in ${widget.title}',
                      hintStyle: const TextStyle(
                        color: _subtitleText,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _subtitleText,
                        size: 20,
                      ),
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _searchDebounceTimer?.cancel();
                                if (_query.isNotEmpty) {
                                  setState(() => _query = '');
                                }
                              },
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: const OutlineInputBorder(
                        borderRadius: _searchRadius,
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderRadius: _searchRadius,
                        borderSide: BorderSide(color: _searchBorderColor),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: _searchRadius,
                        borderSide: BorderSide(color: _headerInk),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: _sortAccent,
                onRefresh: () => refreshVaultSnapshot(ref),
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(query: _query.trim()),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          _pageInset,
                          6,
                          _pageInset,
                          _floatingContentBottomPadding,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final item = items[index];
                            return switch (item) {
                              _VaultSectionHeaderItem() => Padding(
                                padding: EdgeInsets.only(
                                  top: index == 0 ? 0 : 12,
                                  bottom: 6,
                                ),
                                child: Text(
                                  item.label,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _sectionText,
                                    letterSpacing: 0.35,
                                  ),
                                ),
                              ),
                              _VaultEntryRowItem() => CompactVaultEntryListTile(
                                entry: item.entry,
                                showDivider: item.showDivider,
                                onTap: () => _openEntryDetails(item.entry),
                                onLongPress: () => _showContextMenu(item.entry),
                              ),
                            };
                          }, childCount: items.length),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add item',
        onPressed: () => showAddNewItemOverlay(context),
        backgroundColor: _headerInk,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
    );
  }

  List<KdbxEntry> _applyScreenScope({
    required List<KdbxEntry> entries,
    required KdbxDatabase? database,
  }) {
    Iterable<KdbxEntry> scoped = entries;

    if (widget.uncategorizedOnly && database != null) {
      final rootUuid = database.rootGroup.uuid;
      scoped = scoped.where((entry) => entry.groupUuid == rootUuid);
    } else if (widget.categoryUuid != null && database != null) {
      final group = _findGroupByUuid(database.rootGroup, widget.categoryUuid!);
      if (group != null) {
        final allowedGroupUuids = group
            .flattenedGroups()
            .map((entry) => entry.uuid)
            .toSet();
        scoped = scoped.where(
          (entry) => allowedGroupUuids.contains(entry.groupUuid),
        );
      }
    }

    final normalizedTag = widget.tag?.trim().toLowerCase();
    if (normalizedTag != null && normalizedTag.isNotEmpty) {
      scoped = scoped.where(
        (entry) =>
            entry.tags.any((tag) => tag.trim().toLowerCase() == normalizedTag),
      );
    }

    if (widget.itemTypeId != null && widget.itemTypeId!.trim().isNotEmpty) {
      scoped = scoped.where(
        (entry) => _entryMatchesItemType(entry, widget.itemTypeId!),
      );
    }

    return scoped.toList(growable: false);
  }

  List<KdbxEntry> _filterAndSortEntries({
    required List<KdbxEntry> entries,
    required String query,
    required _VaultAllItemsSort sort,
  }) {
    final normalizedTerms = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList(growable: false);

    List<KdbxEntry> filtered;
    if (normalizedTerms.isEmpty) {
      filtered = List<KdbxEntry>.from(entries);
    } else {
      _ensureHaystackCache(entries);
      filtered = entries
          .where((entry) {
            final haystack = _haystackCache[entry.uuid] ?? '';
            return normalizedTerms.every(haystack.contains);
          })
          .toList(growable: false);
    }

    filtered.sort((a, b) {
      final aTimestamp =
          latestEntryTimestamp(a.updatedAt, a.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bTimestamp =
          latestEntryTimestamp(b.updatedAt, b.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final timestampResult = aTimestamp.compareTo(bTimestamp);
      final titleResult = a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      );

      return switch (sort) {
        _VaultAllItemsSort.newestFirst =>
          timestampResult == 0 ? titleResult : -timestampResult,
        _VaultAllItemsSort.oldestFirst =>
          timestampResult == 0 ? titleResult : timestampResult,
      };
    });

    return filtered;
  }

  /// Rebuilds [_haystackCache] only when the entry list identity changes.
  /// The list comes from a Riverpod provider, so a new snapshot publish
  /// yields a new list instance; typing in the search field keeps the same
  /// list and therefore reuses the cache.
  void _ensureHaystackCache(List<KdbxEntry> entries) {
    if (identical(entries, _haystackCacheSource)) return;
    _haystackCacheSource = entries;
    _haystackCache = {
      for (final entry in entries) entry.uuid: _searchableTextForEntry(entry),
    };
  }

  List<_VaultListItem> _buildListItems(List<KdbxEntry> entries) {
    final items = <_VaultListItem>[];
    DateTime? currentMonth;

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final timestamp =
          latestEntryTimestamp(entry.updatedAt, entry.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final monthKey = DateTime(timestamp.year, timestamp.month);

      if (currentMonth != monthKey) {
        currentMonth = monthKey;
        items.add(
          _VaultSectionHeaderItem(
            _monthHeaderFormat.format(monthKey).toUpperCase(),
          ),
        );
      }

      final nextEntry = i + 1 < entries.length ? entries[i + 1] : null;
      final nextTimestamp = nextEntry == null
          ? null
          : latestEntryTimestamp(nextEntry.updatedAt, nextEntry.createdAt) ??
                DateTime.fromMillisecondsSinceEpoch(0);
      final showDivider =
          nextTimestamp != null &&
          (nextTimestamp.year == timestamp.year &&
              nextTimestamp.month == timestamp.month);

      items.add(_VaultEntryRowItem(entry: entry, showDivider: showDivider));
    }

    return items;
  }

  String _searchableTextForEntry(KdbxEntry entry) {
    final values = <String>[
      entry.title,
      entry.username ?? '',
      entry.url ?? '',
      entry.notes ?? '',
      entry.otpAuthUrl ?? '',
      ...entry.tags,
      ...entry.fields
          .where(
            (field) =>
                !field.isProtected &&
                !AppKdbxFieldKeys.isProtectedKey(field.key),
          )
          .map((field) => field.value),
    ];

    return values
        .where((value) => value.trim().isNotEmpty)
        .join(' ')
        .toLowerCase();
  }

  Future<void> _openEntryDetails(KdbxEntry entry) async {
    final categories = ref.read(vaultSidebarCategoriesProvider);
    String? categoryName;
    for (final category in categories) {
      if (category.uuid == entry.groupUuid) {
        categoryName = category.name;
        break;
      }
    }

    ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = entry.uuid;
    await showItemDetailsModal(
      context,
      entry: entry,
      categoryName: categoryName,
    );
  }

  void _showContextMenu(KdbxEntry entry) {
    ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = entry.uuid;
    showVaultEntryContextMenuDialog(
      context,
      entry: entry,
      onItemSaved: (uuid) {
        ref.read(vaultItemsSelectedEntryUuidProvider.notifier).state = uuid;
      },
    );
  }

  PopupMenuItem<_VaultAllItemsSort> _buildSortMenuItem({
    required _VaultAllItemsSort value,
    required IconData icon,
    required String label,
  }) {
    final selected = _sort == value;
    return PopupMenuItem<_VaultAllItemsSort>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: _titleText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _titleText,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (selected)
            const Icon(Icons.check_rounded, color: _sortAccent, size: 18)
          else
            const SizedBox(width: 18),
        ],
      ),
    );
  }
}

bool _entryMatchesItemType(KdbxEntry entry, String itemTypeId) {
  final itemType = classifyVaultItemType(entry);
  return switch (itemTypeId) {
    'login' => itemType == VaultItemType.login,
    'secure-note' => itemType == VaultItemType.secureNote,
    'credit-card' => itemType == VaultItemType.creditCard,
    'identity' => itemType == VaultItemType.identity,
    'ssh-key' => itemType == VaultItemType.sshKey,
    'bank-account' => itemType == VaultItemType.bankAccount,
    _ => true,
  };
}

KdbxGroup? _findGroupByUuid(KdbxGroup group, String uuid) {
  if (group.uuid == uuid) {
    return group;
  }
  for (final child in group.groups) {
    final match = _findGroupByUuid(child, uuid);
    if (match != null) {
      return match;
    }
  }
  return null;
}

/// Shared compact page header for vault browse and search.
class VaultBrowseAppBar extends StatelessWidget implements PreferredSizeWidget {
  const VaultBrowseAppBar({super.key, required this.title, this.sortAction});

  final String title;
  final Widget? sortAction;

  @override
  Size get preferredSize => const Size.fromHeight(kMinInteractiveDimension);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      leadingWidth: 56,
      titleSpacing: 4,
      centerTitle: true,
      backgroundColor: _headerInk,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const BackButtonIcon(),
          iconSize: 18,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      actionsPadding: const EdgeInsetsDirectional.only(end: 8),
      actions: [
        if (sortAction != null)
          sortAction!
        else
          const SizedBox(width: kMinInteractiveDimension),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final title = query.isEmpty ? 'No items yet' : 'Nothing matched';
    final body = query.isEmpty
        ? 'Add your first item to see it here.'
        : 'Try a different search term.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 30,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: _sortAccent,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _titleText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: _subtitleText,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

sealed class _VaultListItem {
  const _VaultListItem();
}

class _VaultSectionHeaderItem extends _VaultListItem {
  const _VaultSectionHeaderItem(this.label);

  final String label;
}

class _VaultEntryRowItem extends _VaultListItem {
  const _VaultEntryRowItem({required this.entry, required this.showDivider});

  final KdbxEntry entry;
  final bool showDivider;
}
